from __future__ import annotations

import socket

import httpx2
import pytest

from tests.network_guard import NetworkAccessError


def test_connecting_an_inet_socket_is_blocked() -> None:
    with (
        socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock,
        pytest.raises(NetworkAccessError),
    ):
        sock.connect(("192.0.2.1", 80))  # TEST-NET-1, never routed


def test_connect_ex_is_blocked() -> None:
    with (
        socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock,
        pytest.raises(NetworkAccessError),
    ):
        sock.connect_ex(("192.0.2.1", 443))


def test_name_resolution_and_create_connection_are_blocked() -> None:
    with pytest.raises(NetworkAccessError):
        socket.getaddrinfo("example.invalid", 443)
    with pytest.raises(NetworkAccessError):
        socket.create_connection(("192.0.2.1", 80))


def test_real_http_client_cannot_reach_the_network() -> None:
    with httpx2.Client() as client, pytest.raises(NetworkAccessError):
        client.get("http://192.0.2.1/")
