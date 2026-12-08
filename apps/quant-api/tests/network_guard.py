"""Blocks real network access in tests.

Covered: every outbound method of `socket.socket` on IPv4/IPv6 sockets (`connect`,
`connect_ex`, `send`, `sendall`, `sendto`, `sendmsg`, `sendfile`), which also covers
`ssl.SSLSocket` and asyncio (both call these methods), `socket.create_connection`, and
every name-service lookup in the `socket` module (`getaddrinfo`, `gethostbyname`,
`gethostbyname_ex`, `gethostbyaddr`, `getnameinfo`, `getfqdn`). Each raises
`NetworkAccessError`. A test asserts that no other public `send*`/`connect*` method
exists, so a new one in a future Python version fails the suite until it is guarded.

Not covered (limitations): code that calls the C base class `_socket.socket` directly,
`ctypes`, or a subprocess (for example `curl`). The application code does none of these.

Unix-domain sockets stay allowed: they are local IPC (used by the test client's
event loop and by `socketpair`) and cannot leave the machine. HTTP tests use
`httpx2.MockTransport`, which never opens a socket.
"""

from __future__ import annotations

import socket
from collections.abc import Callable
from typing import Any

import pytest


class NetworkAccessError(RuntimeError):
    """Raised when a test tries to use the network."""


_INET_FAMILIES = frozenset({socket.AF_INET, socket.AF_INET6})
GUARDED_METHODS = ("connect", "connect_ex", "send", "sendall", "sendto", "sendmsg", "sendfile")
# Only for AF_ALG (Linux kernel crypto), which never leaves the machine.
LOCAL_ONLY_METHODS = ("sendmsg_afalg",)
_LOOKUPS = (
    "getaddrinfo",
    "gethostbyname",
    "gethostbyname_ex",
    "gethostbyaddr",
    "getnameinfo",
    "getfqdn",
)


def _refuse(*_args: Any, **_kwargs: Any) -> Any:
    raise NetworkAccessError("tests must not use the network")


def _guarded(original: Callable[..., Any]) -> Callable[..., Any]:
    def method(self: socket.socket, *args: Any, **kwargs: Any) -> Any:
        if self.family in _INET_FAMILIES:
            raise NetworkAccessError("tests must not use IPv4/IPv6 sockets")
        return original(self, *args, **kwargs)

    return method


def install(monkeypatch: pytest.MonkeyPatch) -> None:
    for name in GUARDED_METHODS:
        monkeypatch.setattr(socket.socket, name, _guarded(getattr(socket.socket, name)))
    monkeypatch.setattr(socket, "create_connection", _refuse)
    for name in _LOOKUPS:
        monkeypatch.setattr(socket, name, _refuse)
