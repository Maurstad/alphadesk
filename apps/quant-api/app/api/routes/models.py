from __future__ import annotations

from fastapi import APIRouter

from app.schemas.scoring import ScoringModelResponse, ScoringModuleDefinition
from app.scoring.weights import COMPOSITE_MODEL_VERSION, COMPOSITE_WEIGHTS, MODULE_LABELS

router = APIRouter(prefix="/v1/models", tags=["models"])


@router.get("/scoring", response_model=ScoringModelResponse)
def scoring_model() -> ScoringModelResponse:
    """Describe the composite scoring model. No scores are computed in Phase 1."""
    return ScoringModelResponse(
        model_version=COMPOSITE_MODEL_VERSION,
        modules=[
            ScoringModuleDefinition(
                key=key, label=MODULE_LABELS[key], weight=weight, status="not_implemented"
            )
            for key, weight in COMPOSITE_WEIGHTS.items()
        ],
    )
