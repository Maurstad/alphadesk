"""One shared HTTP client and rate limiter per data source (SourceClientRegistry)."""

from __future__ import annotations

import itertools
import math
import random
import threading
import time
from datetime import UTC, datetime

import httpx2
import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError

import app.providers.http as http_module
from app.core.config import Settings
from app.main import create_app
from app.models.market import DataSource
from app.providers.http import (
    GENERIC_USER_AGENT,
    RateLimiter,
    RetryPolicy,
    SourceClientConfig,
    SourceClientRegistry,
    SourceHttpClient,
    SourceNotConfiguredError,
    close_client_registry,
    get_client_registry,
)

NOW = datetime(2000, 1, 3, 12, 0, 0, tzinfo=UTC)
URL = "https://data.example.invalid/series"
USER_AGENT = "AlphaDesk-Test test@example.invalid"


def ok(_request: httpx2.Request) -> httpx2.Response:
    return httpx2.Response(200)


class DemoAdapter:
    """Stands in for a Stage 1 adapter: it only ever asks the registry for its client."""

    def __init__(self, registry: SourceClientRegistry, source: DataSource) -> None:
        self._client = registry.client(source)

    def fetch(self) -> int:
        return self._client.get(URL).status_code


def test_same_source_gets_the_same_client_and_other_sources_their_own() -> None:
    registry = SourceClientRegistry(
        {
            DataSource.SEC_EDGAR: SourceClientConfig(USER_AGENT, 5.0),
            DataSource.FX_PROVIDER: SourceClientConfig(GENERIC_USER_AGENT, 1.0),
        },
        transport_factory=lambda _source: httpx2.MockTransport(ok),
    )
    with registry:
        sec = registry.client(DataSource.SEC_EDGAR)
        assert registry.client(DataSource.SEC_EDGAR) is sec
        assert registry.client(DataSource.FX_PROVIDER) is not sec


def test_concurrent_first_use_creates_exactly_one_client() -> None:
    created: list[DataSource] = []

    def factory(source: DataSource) -> httpx2.BaseTransport:
        created.append(source)
        time.sleep(0.01)  # widen the window for a second creator
        return httpx2.MockTransport(ok)

    registry = SourceClientRegistry(
        {DataSource.SEC_EDGAR: SourceClientConfig(USER_AGENT, 5.0)}, transport_factory=factory
    )
    barrier = threading.Barrier(16)
    results: list[SourceHttpClient] = []
    results_lock = threading.Lock()

    def worker() -> None:
        barrier.wait()
        client = registry.client(DataSource.SEC_EDGAR)
        with results_lock:
            results.append(client)

    threads = [threading.Thread(target=worker) for _ in range(16)]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()
    registry.close()
    assert created == [DataSource.SEC_EDGAR]
    assert len({id(client) for client in results}) == 1


def test_adapters_cannot_construct_their_own_client() -> None:
    with pytest.raises(TypeError, match="SourceClientRegistry"):
        SourceHttpClient(
            registry_key=object(),
            source=DataSource.SEC_EDGAR,
            user_agent=USER_AGENT,
            max_requests_per_second=5.0,
            timeout_seconds=30.0,
            retry=RetryPolicy(),
            transport=httpx2.MockTransport(ok),
            clock=time.monotonic,
            sleep=time.sleep,
            wall_clock=lambda: NOW,
        )


def test_multiple_adapters_on_one_source_share_the_aggregate_rate() -> None:
    """Real threads through three adapters on one source: aggregate starts stay <= rate."""
    rate = 40.0
    entries: list[float] = []
    lock = threading.Lock()
    rng = random.Random(20001208)  # noqa: S311 - fixed seed: reproducible test delays
    delays = [rng.uniform(0, 0.004) for _ in range(400)]

    def next_delay() -> float:
        with lock:
            return delays.pop() if delays else 0.0

    def handler(_request: httpx2.Request) -> httpx2.Response:
        now = time.monotonic()
        with lock:
            entries.append(now)
        time.sleep(next_delay())
        return httpx2.Response(200)

    registry = SourceClientRegistry(
        {DataSource.SEC_EDGAR: SourceClientConfig(USER_AGENT, rate)},
        transport_factory=lambda _source: httpx2.MockTransport(handler),
        wall_clock=lambda: NOW,
    )
    adapters = [DemoAdapter(registry, DataSource.SEC_EDGAR) for _ in range(3)]
    barrier = threading.Barrier(30)

    def worker(adapter: DemoAdapter) -> None:
        barrier.wait()
        time.sleep(next_delay())
        assert adapter.fetch() == 200

    with registry:
        threads = [threading.Thread(target=worker, args=(adapters[i % 3],)) for i in range(30)]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join()

    ordered = sorted(entries)
    assert len(ordered) == 30
    assert min(b - a for a, b in itertools.pairwise(ordered)) >= 1.0 / rate
    limit = int(rate)
    assert all(ordered[i + limit] - ordered[i] >= 1.0 for i in range(len(ordered) - limit))


def test_different_sources_have_independent_limits() -> None:
    clock_now = [0.0]
    sleeps: list[float] = []

    def sleep(seconds: float) -> None:
        sleeps.append(seconds)
        clock_now[0] += seconds

    registry = SourceClientRegistry(
        {
            DataSource.SEC_EDGAR: SourceClientConfig(USER_AGENT, 1.0),
            DataSource.FX_PROVIDER: SourceClientConfig(GENERIC_USER_AGENT, 1.0),
        },
        transport_factory=lambda _source: httpx2.MockTransport(ok),
        clock=lambda: clock_now[0],
        sleep=sleep,
    )
    with registry:
        DemoAdapter(registry, DataSource.SEC_EDGAR).fetch()
        DemoAdapter(registry, DataSource.FX_PROVIDER).fetch()
        assert sleeps == []
        DemoAdapter(registry, DataSource.SEC_EDGAR).fetch()
        assert sleeps == [pytest.approx(1.0)]


def test_unconfigured_source_fails_closed() -> None:
    registry = SourceClientRegistry({})
    with pytest.raises(SourceNotConfiguredError):
        registry.client(DataSource.SEC_EDGAR)


def test_from_settings_needs_the_sec_user_agent() -> None:
    without = SourceClientRegistry.from_settings(Settings(sec_edgar_user_agent=None))
    with pytest.raises(SourceNotConfiguredError):
        without.client(DataSource.SEC_EDGAR)
    for source in (DataSource.MANUAL, DataSource.DERIVED, DataSource.DEMO_FIXTURE):
        with pytest.raises(SourceNotConfiguredError):
            without.client(source)
    with without:
        assert without.client(DataSource.FX_PROVIDER).source is DataSource.FX_PROVIDER
    with SourceClientRegistry.from_settings(
        Settings(sec_edgar_user_agent=USER_AGENT),
        transport_factory=lambda _source: httpx2.MockTransport(ok),
    ) as registry:
        assert registry.client(DataSource.SEC_EDGAR).get(URL).status_code == 200


def test_generic_user_agent_names_software_only() -> None:
    assert GENERIC_USER_AGENT.startswith("AlphaDesk/")
    assert "@" not in GENERIC_USER_AGENT


def test_closed_registry_closes_clients_and_refuses_new_ones() -> None:
    closed: list[DataSource] = []

    class TrackingTransport(httpx2.MockTransport):
        def __init__(self, source: DataSource) -> None:
            super().__init__(ok)
            self._source = source

        def close(self) -> None:
            closed.append(self._source)

    registry = SourceClientRegistry(
        {DataSource.SEC_EDGAR: SourceClientConfig(USER_AGENT, 5.0)},
        transport_factory=TrackingTransport,
    )
    registry.client(DataSource.SEC_EDGAR)
    registry.close()
    registry.close()  # idempotent
    assert closed == [DataSource.SEC_EDGAR]
    assert registry.closed
    with pytest.raises(RuntimeError, match="closed"):
        registry.client(DataSource.SEC_EDGAR)


def test_process_registry_is_shared_and_rebuilt_after_close(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(http_module, "get_settings", lambda: Settings())
    close_client_registry()
    first = get_client_registry()
    assert get_client_registry() is first
    close_client_registry()
    assert first.closed
    second = get_client_registry()
    assert second is not first
    close_client_registry()
    close_client_registry()  # safe when nothing is open


def test_application_shutdown_closes_the_process_registry(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(http_module, "get_settings", lambda: Settings())
    with TestClient(create_app(Settings())):
        registry = get_client_registry()
        assert not registry.closed
    assert registry.closed


@pytest.mark.parametrize("value", [math.nan, math.inf, -math.inf, 0.0, -1.0])
def test_non_finite_or_non_positive_rates_are_rejected(value: float) -> None:
    with pytest.raises(ValueError):
        RateLimiter(value)
    with pytest.raises(ValueError):
        SourceClientConfig(USER_AGENT, value)
    with pytest.raises(ValueError):
        SourceClientConfig(USER_AGENT, 1.0, timeout_seconds=value)


@pytest.mark.parametrize("value", [math.nan, math.inf])
def test_non_finite_backoff_is_rejected(value: float) -> None:
    with pytest.raises(ValueError):
        RetryPolicy(backoff_base_seconds=value)
    with pytest.raises(ValueError):
        RetryPolicy(backoff_max_seconds=value)


@pytest.mark.parametrize("text", ["nan", "NaN", "inf", "-inf", "Infinity"])
@pytest.mark.parametrize(
    "field",
    [
        "sec_edgar_max_requests_per_second",
        "norges_bank_max_requests_per_second",
        "xbrl_filings_max_requests_per_second",
        "http_timeout_seconds",
    ],
)
def test_settings_reject_non_finite_limits(
    monkeypatch: pytest.MonkeyPatch, field: str, text: str
) -> None:
    monkeypatch.setenv(f"QUANT_API_{field.upper()}", text)
    with pytest.raises(ValidationError):
        Settings()
