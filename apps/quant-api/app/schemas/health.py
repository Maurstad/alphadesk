from __future__ import annotations

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict

from app.providers.base import ProviderStatus


class HealthResponse(BaseModel):
    model_config = ConfigDict(frozen=True)

    status: Literal["ok"]
    service: Literal["alphadesk-quant-api"]
    version: str
    environment: str
    server_time: datetime
    base_currency: str
    database_configured: bool
    providers: list[ProviderStatus]
