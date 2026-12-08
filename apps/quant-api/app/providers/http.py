"""Shared HTTP client for data-source adapters.

One client per source, with a client-side rate limit, timeouts and bounded retries.
It sends requests only when an adapter calls `get`; constructing it opens nothing.
Tests inject `httpx2.MockTransport`, so no test reaches the network.

Retries (the approved Stage 1 policy): transport errors, 429 and every 5xx are retried
with exponential backoff. A `Retry-After` header, either seconds or an HTTP date, is
honoured when it asks for a longer wait (capped at five minutes). Any other 4xx fails at
once: 403 from SEC usually means a missing or rejected User-Agent and must not be
hammered. After `max_attempts` failures the request raises `ProviderRequestError`.

Rate limit and threads: the limit is enforced in the transport layer, at the moment a
request is handed to the network. One lock is held while waiting for the slot and for the
whole transport call, and the next slot starts `1 / rate` after that call has returned.
So at most one request of a client is in flight, and the gap between two request starts
is never shorter than `1 / rate`, however threads are scheduled (a thread paused inside the
call only delays the next request). A client may be shared between threads. The limit is
per client and per process; use one client per source.

Proxies: environment proxy settings are ignored (`trust_env=False`), so every request goes
through the rate-limited transport. A proxy, if one is ever needed, must be configured
explicitly in a later change.
"""

from __future__ import annotations

import threading
import time
from collections.abc import Callable, Mapping
from dataclasses import dataclass
from datetime import UTC, datetime
from email.utils import parsedate_to_datetime
from typing import TypeVar

import httpx2

from app.models.market import DataSource

TOO_MANY_REQUESTS = 429
_T = TypeVar("_T")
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
    """Serializes actions so that consecutive starts are at least `1 / max_per_second` apart.

    `run(action)` holds one lock while it waits for the next slot and while `action` runs.
    The next slot opens `1 / max_per_second` after `action` has returned (or raised), so
    the start of one action and the start of the next are always at least that far apart.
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

    def run(self, action: Callable[[], _T]) -> _T:
        """Wait for the next slot, then run `action` while still holding the lock."""
        with self._lock:
            now = self._clock()
            while self._next_allowed is not None and now < self._next_allowed:
                self._sleep(self._next_allowed - now)
                now = self._clock()
            try:
                return action()
            finally:
                self._next_allowed = self._clock() + self._interval


class RateLimitedTransport(httpx2.BaseTransport):
    """Hands each request to `inner` only through the rate limiter."""

    def __init__(self, inner: httpx2.BaseTransport, limiter: RateLimiter) -> None:
        self._inner = inner
        self._limiter = limiter

    def handle_request(self, request: httpx2.Request) -> httpx2.Response:
        return self._limiter.run(lambda: self._inner.handle_request(request))

    def close(self) -> None:
        self._inner.close()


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
            transport=RateLimitedTransport(transport or httpx2.HTTPTransport(), self._limiter),
            follow_redirects=False,
            trust_env=False,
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
