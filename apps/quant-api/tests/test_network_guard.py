from __future__ import annotations

import asyncio
import socket
import ssl
from pathlib import Path

import httpx2
import pytest

from tests.network_guard import GUARDED_METHODS, LOCAL_ONLY_METHODS, NetworkAccessError

UNROUTED = ("192.0.2.1", 80)  # TEST-NET-1 (RFC 5737), never routed


def _ipv6_available() -> bool:
    try:
        socket.socket(socket.AF_INET6, socket.SOCK_DGRAM).close()
    except OSError:
        return False
    return True


def test_tcp_connect_and_connect_ex_are_blocked() -> None:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        with pytest.raises(NetworkAccessError):
            sock.connect(UNROUTED)
        with pytest.raises(NetworkAccessError):
            sock.connect_ex(UNROUTED)


def test_tcp_send_methods_are_blocked(tmp_path: Path) -> None:
    payload = tmp_path / "payload.bin"
    payload.write_bytes(b"x")
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        with pytest.raises(NetworkAccessError):
            sock.send(b"x")
        with pytest.raises(NetworkAccessError):
            sock.sendall(b"x")
        with payload.open("rb") as handle, pytest.raises(NetworkAccessError):
            sock.sendfile(handle)


def test_tls_socket_connect_is_blocked() -> None:
    context = ssl.create_default_context()
    raw = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    with context.wrap_socket(raw, server_hostname="example.invalid") as tls:
        with pytest.raises(NetworkAccessError):
            tls.connect(UNROUTED)


def test_asyncio_open_connection_is_blocked() -> None:
    async def attempt() -> None:
        await asyncio.open_connection("192.0.2.1", 80)

    with pytest.raises(NetworkAccessError):
        asyncio.run(attempt())


def test_every_outbound_socket_method_is_guarded() -> None:
    outbound = {
        name
        for name in dir(socket.socket)
        if name.startswith(("send", "connect")) and not name.startswith("_")
    }
    assert outbound == set(GUARDED_METHODS) | set(LOCAL_ONLY_METHODS)


def test_udp_egress_is_blocked() -> None:
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        with pytest.raises(NetworkAccessError):
            sock.sendto(b"x", UNROUTED)
        with pytest.raises(NetworkAccessError):
            sock.sendmsg([b"x"], [], 0, UNROUTED)
        with pytest.raises(NetworkAccessError):
            sock.send(b"x")
        with pytest.raises(NetworkAccessError):
            sock.connect(UNROUTED)


@pytest.mark.skipif(not _ipv6_available(), reason="IPv6 sockets unavailable on this host")
def test_ipv6_is_blocked() -> None:
    target = ("2001:db8::1", 80)  # documentation range (RFC 3849)
    with socket.socket(socket.AF_INET6, socket.SOCK_DGRAM) as sock:
        with pytest.raises(NetworkAccessError):
            sock.sendto(b"x", target)
    with socket.socket(socket.AF_INET6, socket.SOCK_STREAM) as sock:
        with pytest.raises(NetworkAccessError):
            sock.connect(target)


def test_every_name_lookup_is_blocked() -> None:
    lookups = [
        lambda: socket.getaddrinfo("example.invalid", 443),
        lambda: socket.gethostbyname("example.invalid"),
        lambda: socket.gethostbyname_ex("example.invalid"),
        lambda: socket.gethostbyaddr("192.0.2.1"),
        lambda: socket.getnameinfo(UNROUTED, 0),
        lambda: socket.getfqdn("example.invalid"),
        lambda: socket.create_connection(UNROUTED),
    ]
    for lookup in lookups:
        with pytest.raises(NetworkAccessError):
            lookup()


def test_unix_domain_sockets_still_work(tmp_path: Path) -> None:
    left, right = socket.socketpair(socket.AF_UNIX)
    with left, right:
        left.sendall(b"ping")
        left.send(b"!")
        assert right.recv(5) == b"ping!"
    path = str(tmp_path / "local.sock")
    with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as server:
        server.bind(path)
        with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as client:
            client.sendto(b"local", path)
        assert server.recv(5) == b"local"


def test_real_http_client_cannot_reach_the_network() -> None:
    with httpx2.Client() as client, pytest.raises(NetworkAccessError):
        client.get("http://192.0.2.1/")
    with httpx2.Client() as client, pytest.raises(NetworkAccessError):
        client.get("http://example.invalid/")
