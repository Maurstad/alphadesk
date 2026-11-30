from __future__ import annotations

from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, ConfigDict

from app.scoring.base import ScoreModuleKey


class ScoringModuleDefinition(BaseModel):
    model_config = ConfigDict(frozen=True)

    key: ScoreModuleKey
    label: str
    weight: Decimal
    status: Literal["not_implemented", "implemented"]


class ScoringModelResponse(BaseModel):
    model_config = ConfigDict(frozen=True)

    model_version: str
    fundamental_weight: Decimal
    fundamental_weight_default: Decimal
    fundamental_weight_min: Decimal
    fundamental_weight_max: Decimal
    modules: list[ScoringModuleDefinition]
