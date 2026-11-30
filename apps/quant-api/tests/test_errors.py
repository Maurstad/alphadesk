from __future__ import annotations

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.errors import DataUnavailableError


def test_unknown_route_uses_error_format(client: TestClient) -> None:
    response = client.get("/does-not-exist")
    assert response.status_code == 404
    body = response.json()
    assert body["error"]["code"] == "not_found"
    assert body["error"]["request_id"]


def test_app_error_maps_to_status(app: FastAPI, client: TestClient) -> None:
    @app.get("/_test/unavailable")
    def _unavailable() -> None:
        raise DataUnavailableError("No market data connected")

    response = client.get("/_test/unavailable")
    assert response.status_code == 503
    assert response.json()["error"] == {
        "code": "data_unavailable",
        "message": "No market data connected",
        "request_id": response.headers["x-request-id"],
    }


def test_unhandled_error_hides_internals(app: FastAPI, client: TestClient) -> None:
    @app.get("/_test/crash")
    def _crash() -> None:
        raise RuntimeError("internal detail that must not leak")

    response = client.get("/_test/crash")
    assert response.status_code == 500
    assert "internal detail" not in response.text
    assert response.json()["error"]["code"] == "internal_error"


def test_validation_error_format(app: FastAPI, client: TestClient) -> None:
    @app.get("/_test/typed")
    def _typed(n: int) -> dict[str, int]:
        return {"n": n}

    response = client.get("/_test/typed", params={"n": "not-a-number"})
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"
