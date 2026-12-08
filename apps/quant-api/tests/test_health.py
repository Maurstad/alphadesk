from __future__ import annotations

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.core.config import Settings, get_settings
from app.main import create_app


def test_health_ok(client: TestClient) -> None:
    response = client.get("/health")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert body["service"] == "alphadesk-quant-api"
    assert body["environment"] == "test"
    assert body["base_currency"] == "NOK"
    assert body["database_configured"] is False
    assert response.headers["x-request-id"]


def test_health_reports_no_provider_as_implemented(client: TestClient) -> None:
    providers = client.get("/health").json()["providers"]
    assert {p["source"] for p in providers} == {"fmp", "eodhd", "sec_edgar", "fx_provider"}
    assert all(p["implemented"] is False for p in providers)
    configured = {p["source"] for p in providers if p["configured"]}
    # Norges Bank (stored as fx_provider) needs no credentials; the others need keys or a
    # User-Agent that is not set in tests.
    assert configured == {"fx_provider"}


def test_health_never_leaks_secrets() -> None:
    secret = "super-secret-key-value-123"
    settings = Settings(  # type: ignore[call-arg]
        _env_file=None,
        environment="test",
        log_json=False,
        fmp_api_key=SecretStr(secret),
        supabase_url="http://localhost:54321",
        supabase_service_role_key=SecretStr(secret),
    )
    app = create_app(settings)
    app.dependency_overrides[get_settings] = lambda: settings
    from fastapi.testclient import TestClient

    with TestClient(app) as client:
        response = client.get("/health")
    assert secret not in response.text
    body = response.json()
    assert body["database_configured"] is True
    fmp = next(p for p in body["providers"] if p["source"] == "fmp")
    assert fmp["configured"] is True
    assert fmp["implemented"] is False


def test_request_id_is_propagated(client: TestClient) -> None:
    response = client.get("/health", headers={"x-request-id": "abc-123"})
    assert response.headers["x-request-id"] == "abc-123"
