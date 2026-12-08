"""Shared HTTP client for data-source adapters.

One client per source, with a client-side rate limit, timeouts and bounded retries.
It sends requests only when an adapter calls `get`; constructing it opens nothing.
Tests inject `httpx2.MockTransport`, so no test reaches the network.

Retries: transport errors, 429 and 5xx are retried with exponential backoff (a
`Retry-After` header in seconds is honoured when it is longer). Any other 4xx fails at
once: 403 from SEC usually means a missing or rejected User-Agent and must not be
hammered. After `max_attempts` failures the request raises `ProviderRequestError`.
"""

from __future__ import annotations

import time
from collections.abc import Callable, Mapping
from dataclasses import dataclass

import httpx2

from app.models.market import DataSource

RETRYABLE_STATUS = frozenset({429, 500, 502, 503, 504})
MAX_RETRY_AFTER_SECONDS = 300.0


class ProviderRequestError(Exception):
    """A request to a data source failed after all allowed attempts, or cannot be retried."""

    def __init__(self, source: DataSource, message: str, status_code: int | None = None) -> None:
        super().__init__(f"{source.value}: {message}")
        self.source = source
        self.status_code = status_code


class RateLimiter:
    """Spaces calls so that at most `max_per_second` start in any one-second interval.

    `clock` and `sleep` are injectable so tests run without waiting.
    """

    def __init__(
        self,
        max_per_second: float,
        *,
        clock: Callable[[], float] = time.monotonic,
        sleep: Callable[[float], None] = time.sleep,
    ) -> None:
        if max_per_second <= 0:
            raise ValueError("max_per_second must be positive")
        self._interval = 1.0 / max_per_second
        self._clock = clock
        self._sleep = sleep
        self._next_allowed: float | None = None

    def acquire(self) -> None:
        now = self._clock()
        if self._next_allowed is not None and now < self._next_allowed:
            self._sleep(self._next_allowed - now)
            now = self._next_allowed
        self._next_allowed = now + self._interval


@dataclass(frozen=True)
class RetryPolicy:
    max_attempts: int = 5
    backoff_base_seconds: float = 1.0
    backoff_max_seconds: float = 60.0

    def __post_init__(self) -> None:
        if self.max_attempts < 1:
            raise ValueError("max_attempts must be at least 1")
        if self.backoff_base_seconds < 0 or self.backoff_max_seconds < 0:
            raise ValueError("backoff must not be negative")

    def delay(self, attempt: int, retry_after: float | None) -> float:
        """Seconds to wait after failed attempt number `attempt` (1-based)."""
        backoff = min(
            self.backoff_base_seconds * float(2 ** (attempt - 1)), self.backoff_max_seconds
        )
        if retry_after is not None:
            return max(backoff, min(retry_after, MAX_RETRY_AFTER_SECONDS))
        return backoff


def _retry_after_seconds(response: httpx2.Response) -> float | None:
    value = response.headers.get("retry-after")
    if value is None:
        return None
    try:
        seconds = float(value)
    except ValueError:
        return None
    return seconds if seconds >= 0 else None


class SourceHttpClient:
    """HTTP access for one data source. Use as a context manager to release connections."""

    def __init__(
        self,
        *,
        source: DataSource,
        user_agent: str,
        max_requests_per_second: float,
        timeout_seconds: float = 30.0,
        retry: RetryPolicy | None = None,
        transport: httpx2.BaseTransport | None = None,
        clock: Callable[[], float] = time.monotonic,
        sleep: Callable[[float], None] = time.sleep,
    ) -> None:
        if not user_agent.strip():
            raise ValueError("user_agent is required")
        self.source = source
        self._retry = retry or RetryPolicy()
        self._sleep = sleep
        self._limiter = RateLimiter(max_requests_per_second, clock=clock, sleep=sleep)
        self._client = httpx2.Client(
            headers={"User-Agent": user_agent.strip(), "Accept-Encoding": "gzip, deflate"},
            timeout=timeout_seconds,
            transport=transport,
            follow_redirects=False,
        )

    def __enter__(self) -> SourceHttpClient:
        return self

    def __exit__(self, *exc_info: object) -> None:
        self.close()

    def close(self) -> None:
        self._client.close()

    def get(self, url: str, *, params: Mapping[str, str] | None = None) -> httpx2.Response:
        """GET `url`; returns the first 2xx response or raises `ProviderRequestError`."""
        for attempt in range(1, self._retry.max_attempts + 1):
            self._limiter.acquire()
            retry_after: float | None = None
            try:
                response = self._client.get(url, params=params)
            except httpx2.TransportError as exc:
                failure = f"transport error ({type(exc).__name__})"
                status: int | None = None
            else:
                if response.is_success:
                    return response
                status = response.status_code
                if status not in RETRYABLE_STATUS:
                    raise ProviderRequestError(self.source, f"HTTP {status}", status)
                failure = f"HTTP {status}"
                retry_after = _retry_after_seconds(response)
            if attempt == self._retry.max_attempts:
                raise ProviderRequestError(
                    self.source, f"{failure} after {attempt} attempts", status
                )
            self._sleep(self._retry.delay(attempt, retry_after))
        raise AssertionError("unreachable")  # pragma: no cover
