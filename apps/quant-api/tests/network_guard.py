"""Blocks real network access in tests.

Covered: TCP and UDP over IPv4/IPv6 (`connect`, `connect_ex`, `sendto`, `sendmsg`),
`socket.create_connection`, and every name-service lookup in the `socket` module
(`getaddrinfo`, `gethostbyname`, `gethostbyname_ex`, `gethostbyaddr`, `getnameinfo`,
`getfqdn`). Each raises `NetworkAccessError`.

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
    for name in ("connect", "connect_ex", "sendto", "sendmsg"):
        monkeypatch.setattr(socket.socket, name, _guarded(getattr(socket.socket, name)))
    monkeypatch.setattr(socket, "create_connection", _refuse)
    for name in _LOOKUPS:
        monkeypatch.setattr(socket, name, _refuse)
