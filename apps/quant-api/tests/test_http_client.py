from __future__ import annotations

import threading
from datetime import UTC, datetime

import httpx2
import pytest

from app.models.market import DataSource
from app.providers.http import (
    ProviderRequestError,
    RateLimiter,
    RetryPolicy,
    SourceHttpClient,
    retry_after_seconds,
)

NOW = datetime(2000, 1, 3, 12, 0, 0, tzinfo=UTC)

URL = "https://data.example.invalid/series"
USER_AGENT = "AlphaDesk-Test test@example.invalid"


class FakeClock:
    """Deterministic time: `sleep` advances `now` instead of waiting."""

    def __init__(self) -> None:
        self.now = 0.0
        self.sleeps: list[float] = []

    def __call__(self) -> float:
        return self.now

    def sleep(self, seconds: float) -> None:
        self.sleeps.append(seconds)
        self.now += seconds


def make_client(
    handler: httpx2.MockTransport, clock: FakeClock, *, rps: float = 10.0, attempts: int = 3
) -> SourceHttpClient:
    return SourceHttpClient(
        source=DataSource.SEC_EDGAR,
        user_agent=USER_AGENT,
        max_requests_per_second=rps,
        retry=RetryPolicy(max_attempts=attempts, backoff_base_seconds=1.0),
        transport=handler,
        clock=clock,
        sleep=clock.sleep,
        wall_clock=lambda: NOW,
    )


def test_returns_success_and_sends_user_agent() -> None:
    seen: list[httpx2.Request] = []

    def handler(request: httpx2.Request) -> httpx2.Response:
        seen.append(request)
        return httpx2.Response(200, content=b"{}")

    clock = FakeClock()
    with make_client(httpx2.MockTransport(handler), clock) as client:
        response = client.get(URL, params={"q": "1"})
    assert response.status_code == 200
    assert seen[0].headers["User-Agent"] == USER_AGENT
    assert seen[0].url.params["q"] == "1"


def test_rate_limit_never_exceeds_ten_per_second() -> None:
    starts: list[float] = []
    clock = FakeClock()

    def handler(request: httpx2.Request) -> httpx2.Response:
        starts.append(clock.now)
        return httpx2.Response(200)

    with make_client(httpx2.MockTransport(handler), clock, rps=10.0) as client:
        for _ in range(25):
            client.get(URL)
    assert len(starts) == 25
    # Any 11 consecutive requests span at least one second.
    assert all(starts[i + 10] - starts[i] >= 1.0 - 1e-9 for i in range(len(starts) - 10))
    assert starts[1] - starts[0] == pytest.approx(0.1)


def test_rate_limiter_does_not_wait_when_calls_are_spaced() -> None:
    clock = FakeClock()
    limiter = RateLimiter(2.0, clock=clock, sleep=clock.sleep)
    limiter.acquire()
    clock.now += 5
    limiter.acquire()
    assert clock.sleeps == []


def test_retries_429_and_5xx_with_backoff_then_succeeds() -> None:
    statuses = iter([429, 503, 200])

    def handler(request: httpx2.Request) -> httpx2.Response:
        return httpx2.Response(next(statuses))

    clock = FakeClock()
    with make_client(httpx2.MockTransport(handler), clock, rps=1000.0) as client:
        assert client.get(URL).status_code == 200
    backoffs = [s for s in clock.sleeps if s >= 1.0]
    assert backoffs == [1.0, 2.0]


def test_honours_longer_retry_after() -> None:
    statuses = iter([httpx2.Response(429, headers={"Retry-After": "7"}), httpx2.Response(200)])

    def handler(request: httpx2.Request) -> httpx2.Response:
        return next(statuses)

    clock = FakeClock()
    with make_client(httpx2.MockTransport(handler), clock, rps=1000.0) as client:
        client.get(URL)
    assert 7.0 in clock.sleeps


def test_gives_up_after_max_attempts() -> None:
    calls = 0

    def handler(request: httpx2.Request) -> httpx2.Response:
        nonlocal calls
        calls += 1
        return httpx2.Response(500)

    clock = FakeClock()
    with make_client(httpx2.MockTransport(handler), clock, attempts=3) as client:
        with pytest.raises(ProviderRequestError) as excinfo:
            client.get(URL)
    assert calls == 3
    assert excinfo.value.status_code == 500
    assert excinfo.value.source is DataSource.SEC_EDGAR


@pytest.mark.parametrize("status", [400, 403, 404])
def test_client_errors_are_not_retried(status: int) -> None:
    calls = 0

    def handler(request: httpx2.Request) -> httpx2.Response:
        nonlocal calls
        calls += 1
        return httpx2.Response(status)

    with make_client(httpx2.MockTransport(handler), FakeClock()) as client:
        with pytest.raises(ProviderRequestError) as excinfo:
            client.get(URL)
    assert calls == 1
    assert excinfo.value.status_code == status


def test_transport_errors_are_retried() -> None:
    attempts = 0

    def handler(request: httpx2.Request) -> httpx2.Response:
        nonlocal attempts
        attempts += 1
        if attempts == 1:
            raise httpx2.ConnectError("simulated", request=request)
        return httpx2.Response(200)

    with make_client(httpx2.MockTransport(handler), FakeClock()) as client:
        assert client.get(URL).status_code == 200
    assert attempts == 2


def test_redirects_are_not_followed() -> None:
    def handler(request: httpx2.Request) -> httpx2.Response:
        return httpx2.Response(302, headers={"Location": "https://elsewhere.example.invalid/"})

    with make_client(httpx2.MockTransport(handler), FakeClock()) as client:
        with pytest.raises(ProviderRequestError):
            client.get(URL)


def test_requires_user_agent_and_positive_rate() -> None:
    with pytest.raises(ValueError):
        SourceHttpClient(source=DataSource.SEC_EDGAR, user_agent=" ", max_requests_per_second=1)
    with pytest.raises(ValueError):
        RateLimiter(0)
    with pytest.raises(ValueError):
        RetryPolicy(max_attempts=0)


@pytest.mark.parametrize("status", [500, 501, 502, 503, 504, 505, 599])
def test_every_5xx_is_retried(status: int) -> None:
    responses = iter([httpx2.Response(status), httpx2.Response(200)])

    def handler(request: httpx2.Request) -> httpx2.Response:
        return next(responses)

    with make_client(httpx2.MockTransport(handler), FakeClock()) as client:
        assert client.get(URL).status_code == 200


def test_honours_retry_after_http_date() -> None:
    later = "Mon, 03 Jan 2000 12:00:42 GMT"  # 42 s after NOW
    responses = iter([httpx2.Response(503, headers={"Retry-After": later}), httpx2.Response(200)])

    def handler(request: httpx2.Request) -> httpx2.Response:
        return next(responses)

    clock = FakeClock()
    with make_client(httpx2.MockTransport(handler), clock, rps=1000.0) as client:
        client.get(URL)
    assert 42.0 in clock.sleeps


@pytest.mark.parametrize(
    ("value", "expected"),
    [
        ("7", 7.0),
        (" 120 ", 120.0),
        ("0", 0.0),
        ("Mon, 03 Jan 2000 12:00:42 GMT", 42.0),
        ("Monday, 03-Jan-00 12:01:00 GMT", 60.0),  # obsolete RFC 850 form
        ("Mon Jan  3 12:00:05 2000", None),  # asctime form has no zone: not trusted
        ("Mon, 03 Jan 2000 11:00:00 GMT", 0.0),  # date in the past: no extra wait
        ("-5", None),
        ("soon", None),
        ("", None),
        (None, None),
    ],
)
def test_retry_after_parsing(value: str | None, expected: float | None) -> None:
    assert retry_after_seconds(value, NOW) == expected


def test_retry_after_is_capped() -> None:
    policy = RetryPolicy(backoff_base_seconds=1.0)
    assert policy.delay(1, 10_000.0) == 300.0
    assert policy.delay(1, 0.0) == 1.0


def test_rate_limiter_is_thread_safe() -> None:
    """Many threads at the same instant still get distinct slots 1/rate apart."""
    rate = 10.0
    lock = threading.Lock()
    waits: list[float] = []

    def frozen_clock() -> float:
        return 0.0

    def record_sleep(seconds: float) -> None:
        with lock:
            waits.append(seconds)

    limiter = RateLimiter(rate, clock=frozen_clock, sleep=record_sleep)
    starts: list[float] = []
    barrier = threading.Barrier(40)

    def worker() -> None:
        barrier.wait()
        start = limiter.acquire()
        with lock:
            starts.append(start)

    threads = [threading.Thread(target=worker) for _ in range(40)]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()

    ordered = sorted(starts)
    assert len(ordered) == 40
    assert ordered == pytest.approx([i / rate for i in range(40)])
    # No one-second window holds more than `rate` starts.
    assert all(ordered[i + 10] - ordered[i] >= 1.0 - 1e-9 for i in range(len(ordered) - 10))
    assert len(waits) == 39


def test_shared_client_respects_rate_across_threads() -> None:
    clock = FakeClock()
    clock_lock = threading.Lock()
    starts: list[float] = []

    def handler(request: httpx2.Request) -> httpx2.Response:
        return httpx2.Response(200)

    def frozen() -> float:
        return 0.0

    def record(seconds: float) -> None:
        with clock_lock:
            clock.sleeps.append(seconds)

    client = SourceHttpClient(
        source=DataSource.SEC_EDGAR,
        user_agent=USER_AGENT,
        max_requests_per_second=10.0,
        transport=httpx2.MockTransport(handler),
        clock=frozen,
        sleep=record,
        wall_clock=lambda: NOW,
    )
    original_acquire = client._limiter.acquire

    def tracking_acquire() -> float:
        start = original_acquire()
        with clock_lock:
            starts.append(start)
        return start

    client._limiter.acquire = tracking_acquire  # type: ignore[method-assign]
    with client:
        threads = [threading.Thread(target=client.get, args=(URL,)) for _ in range(30)]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join()
    ordered = sorted(starts)
    assert len(ordered) == 30
    assert all(ordered[i + 10] - ordered[i] >= 1.0 - 1e-9 for i in range(len(ordered) - 10))
