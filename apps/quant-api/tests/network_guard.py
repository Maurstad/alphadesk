"""Blocks real network access in tests.

Any attempt to resolve a host name or connect an IPv4/IPv6 socket raises
`NetworkAccessError`. Unix-domain sockets stay allowed (local IPC only). HTTP
tests use `httpx2.MockTransport`, which never opens a socket.
"""

from __future__ import annotations

import socket
from typing import Any

import pytest


class NetworkAccessError(RuntimeError):
    """Raised when a test tries to use the network."""


_INET_FAMILIES = (socket.AF_INET, socket.AF_INET6)


def _refuse(*_args: Any, **_kwargs: Any) -> Any:
    raise NetworkAccessError("tests must not use the network")


def _guarded(original: Any) -> Any:
    def connect(self: socket.socket, address: Any) -> Any:
        if self.family in _INET_FAMILIES:
            raise NetworkAccessError("tests must not open network connections")
        return original(self, address)

    return connect


def install(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(socket.socket, "connect", _guarded(socket.socket.connect))
    monkeypatch.setattr(socket.socket, "connect_ex", _guarded(socket.socket.connect_ex))
    monkeypatch.setattr(socket, "create_connection", _refuse)
    monkeypatch.setattr(socket, "getaddrinfo", _refuse)
