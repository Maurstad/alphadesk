from __future__ import annotations

import httpx2
import pytest

from app.models.market import DataSource
from app.providers.http import ProviderRequestError, RateLimiter, RetryPolicy, SourceHttpClient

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
