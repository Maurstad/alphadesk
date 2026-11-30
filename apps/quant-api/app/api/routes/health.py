from __future__ import annotations

from fastapi import APIRouter

from app import __version__
from app.api.deps import SettingsDep
from app.models.market import utc_now
from app.providers.registry import provider_statuses
from app.schemas.health import HealthResponse

router = APIRouter(tags=["system"])


@router.get("/health", response_model=HealthResponse)
def health(settings: SettingsDep) -> HealthResponse:
    """Liveness and configuration status. Never returns secrets."""
    return HealthResponse(
        status="ok",
        service="alphadesk-quant-api",
        version=__version__,
        environment=settings.environment,
        server_time=utc_now(),
        base_currency=settings.base_currency,
        database_configured=bool(settings.supabase_url and settings.supabase_service_role_key),
        providers=provider_statuses(settings),
    )
