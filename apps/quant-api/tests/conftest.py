from __future__ import annotations

from collections.abc import Iterator

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.config import Settings, get_settings
from app.main import create_app
from tests import network_guard


@pytest.fixture(autouse=True, scope="session")
def _no_network() -> Iterator[None]:
    """Every test runs with real network access blocked (see tests/network_guard.py)."""
    patch = pytest.MonkeyPatch()
    network_guard.install(patch)
    yield
    patch.undo()


@pytest.fixture
def settings() -> Settings:
    return Settings(_env_file=None, environment="test", log_json=False)  # type: ignore[call-arg]


@pytest.fixture
def app(settings: Settings) -> FastAPI:
    application = create_app(settings)
    application.dependency_overrides[get_settings] = lambda: settings
    return application


@pytest.fixture
def client(app: FastAPI) -> Iterator[TestClient]:
    with TestClient(app, raise_server_exceptions=False) as test_client:
        yield test_client
