"""Shared HTTP client for data-source adapters.

One client per source, with a client-side rate limit, timeouts and bounded retries.
It sends requests only when an adapter calls `get`; constructing it opens nothing.
Tests inject `httpx2.MockTransport`, so no test reaches the network.

Retries (the approved Stage 1 policy): transport errors, 429 and every 5xx are retried
with exponential backoff. A `Retry-After` header, either seconds or an HTTP date, is
honoured when it asks for a longer wait (capped at five minutes). Any other 4xx fails at
once: 403 from SEC usually means a missing or rejected User-Agent and must not be
hammered. After `max_attempts` failures the request raises `ProviderRequestError`.

Threads: a client may be shared between threads. The rate limiter reserves each
request's start time under a lock, so the configured rate holds across threads.
"""

from __future__ import annotations

import threading
import time
from collections.abc import Callable, Mapping
from dataclasses import dataclass
from datetime import UTC, datetime
from email.utils import parsedate_to_datetime

import httpx2

from app.models.market import DataSource

TOO_MANY_REQUESTS = 429
MAX_RETRY_AFTER_SECONDS = 300.0


class ProviderRequestError(Exception):
    """A request to a data source failed after all allowed attempts, or cannot be retried."""

    def __init__(self, source: DataSource, message: str, status_code: int | None = None) -> None:
        super().__init__(f"{source.value}: {message}")
        self.source = source
        self.status_code = status_code


def _is_retryable(status: int) -> bool:
    return status == TOO_MANY_REQUESTS or 500 <= status <= 599


class RateLimiter:
    """Spaces calls so that consecutive starts are at least `1 / max_per_second` apart.

    Thread-safe: each caller reserves the next free start time under a lock and then
    sleeps outside it, so concurrent callers queue up instead of sharing a slot.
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
        self._lock = threading.Lock()

    def acquire(self) -> float:
        """Wait for this caller's slot; returns the reserved start time (clock units)."""
        with self._lock:
            now = self._clock()
            start = now if self._next_allowed is None else max(now, self._next_allowed)
            self._next_allowed = start + self._interval
        if start > now:
            self._sleep(start - now)
        return start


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


def retry_after_seconds(value: str | None, now: datetime) -> float | None:
    """Parse a `Retry-After` value: delay-seconds or an HTTP date (RFC 9110 10.2.3).

    Returns None when absent or unparseable. A date in the past means no extra wait (0).
    """
    if value is None:
        return None
    text = value.strip()
    if text.isdigit():
        return float(text)
    try:
        when = parsedate_to_datetime(text)
    except (TypeError, ValueError, IndexError):
        return None
    if when.tzinfo is None:
        return None
    return max((when - now).total_seconds(), 0.0)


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
        wall_clock: Callable[[], datetime] = lambda: datetime.now(tz=UTC),
    ) -> None:
        if not user_agent.strip():
            raise ValueError("user_agent is required")
        self.source = source
        self._retry = retry or RetryPolicy()
        self._sleep = sleep
        self._wall_clock = wall_clock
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
                if not _is_retryable(status):
                    raise ProviderRequestError(self.source, f"HTTP {status}", status)
                failure = f"HTTP {status}"
                retry_after = retry_after_seconds(
                    response.headers.get("retry-after"), self._wall_clock()
                )
            if attempt == self._retry.max_attempts:
                raise ProviderRequestError(
                    self.source, f"{failure} after {attempt} attempts", status
                )
            self._sleep(self._retry.delay(attempt, retry_after))
        raise AssertionError("unreachable")  # pragma: no cover
