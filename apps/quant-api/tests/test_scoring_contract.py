from __future__ import annotations

from decimal import Decimal
from types import MappingProxyType

import pytest
from fastapi.testclient import TestClient

from app.scoring.base import ScoreModuleKey
from app.scoring.weights import COMPOSITE_WEIGHTS, validate_weights


def test_weights_match_specification() -> None:
    assert dict(COMPOSITE_WEIGHTS) == {
        ScoreModuleKey.TREND: Decimal("0.25"),
        ScoreModuleKey.MOMENTUM: Decimal("0.25"),
        ScoreModuleKey.RELATIVE_STRENGTH: Decimal("0.20"),
        ScoreModuleKey.FUNDAMENTAL_QUALITY: Decimal("0.15"),
        ScoreModuleKey.VOLUME: Decimal("0.10"),
        ScoreModuleKey.RISK_QUALITY: Decimal("0.05"),
    }
    assert sum(COMPOSITE_WEIGHTS.values()) == Decimal("1")


def test_validate_rejects_bad_weights() -> None:
    bad = dict(COMPOSITE_WEIGHTS)
    bad[ScoreModuleKey.TREND] = Decimal("0.30")
    with pytest.raises(ValueError, match="sum"):
        validate_weights(MappingProxyType(bad))
    missing = dict(COMPOSITE_WEIGHTS)
    del missing[ScoreModuleKey.VOLUME]
    with pytest.raises(ValueError, match="cover"):
        validate_weights(MappingProxyType(missing))


def test_scoring_endpoint_reports_not_implemented(client: TestClient) -> None:
    body = client.get("/v1/models/scoring").json()
    assert body["model_version"] == "composite-v0-spec"
    assert len(body["modules"]) == 6
    assert all(m["status"] == "not_implemented" for m in body["modules"])
