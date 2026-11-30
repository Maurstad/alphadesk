from __future__ import annotations

from decimal import Decimal
from types import MappingProxyType

import pytest
from fastapi.testclient import TestClient

from app.scoring.base import ScoreModuleKey
from app.scoring.weights import (
    COMPOSITE_WEIGHTS,
    FUNDAMENTAL_WEIGHT_DEFAULT,
    composite_weights,
    validate_weights,
)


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


# --- Adjustable Fundamental Quality weight (hand-checked values) ---------------------------

K = ScoreModuleKey


def test_default_fundamental_weight_is_15_percent() -> None:
    assert FUNDAMENTAL_WEIGHT_DEFAULT == Decimal("0.15")
    assert composite_weights() is COMPOSITE_WEIGHTS
    assert composite_weights(Decimal("0.15")) is COMPOSITE_WEIGHTS


def test_twenty_percent_scales_others_proportionally() -> None:
    # Others scale by 0.80 / 0.85 = 0.941176...; hand-checked, rounded to 6 decimals.
    w = composite_weights(Decimal("0.20"))
    assert dict(w) == {
        K.TREND: Decimal("0.235294"),
        K.MOMENTUM: Decimal("0.235294"),
        K.RELATIVE_STRENGTH: Decimal("0.188235"),
        K.FUNDAMENTAL_QUALITY: Decimal("0.20"),
        K.VOLUME: Decimal("0.094118"),
        K.RISK_QUALITY: Decimal("0.047059"),
    }
    assert sum(w.values()) == Decimal("1")


def test_zero_switches_fundamentals_off_and_residual_goes_to_trend() -> None:
    # Others scale by 1 / 0.85; rounded sum is 1.000001, so Trend absorbs -0.000001.
    w = composite_weights(Decimal("0"))
    assert w[K.FUNDAMENTAL_QUALITY] == Decimal("0")
    assert w[K.TREND] == Decimal("0.294117")
    assert w[K.MOMENTUM] == Decimal("0.294118")
    assert w[K.RISK_QUALITY] == Decimal("0.058824")
    assert sum(w.values()) == Decimal("1")


@pytest.mark.parametrize("pct", range(0, 51))
def test_every_allowed_value_sums_to_one_and_keeps_order(pct: int) -> None:
    w = composite_weights(Decimal(pct) / 100)
    assert sum(w.values()) == Decimal("1")
    assert w[K.TREND] >= w[K.RELATIVE_STRENGTH] > w[K.VOLUME] > w[K.RISK_QUALITY] > 0
    assert composite_weights(Decimal(pct) / 100) == w  # deterministic


@pytest.mark.parametrize("value", ["-0.01", "0.51", "1", "0.155"])
def test_rejects_out_of_range_or_fractional_percent(value: str) -> None:
    with pytest.raises(ValueError):
        composite_weights(Decimal(value))


def test_endpoint_accepts_fundamental_weight(client: TestClient) -> None:
    body = client.get("/v1/models/scoring", params={"fundamental_weight": "0.20"}).json()
    assert Decimal(body["fundamental_weight"]) == Decimal("0.20")
    assert Decimal(body["fundamental_weight_default"]) == Decimal("0.15")
    weights = {m["key"]: Decimal(m["weight"]) for m in body["modules"]}
    assert weights["trend"] == Decimal("0.235294")
    assert sum(weights.values()) == Decimal("1")


@pytest.mark.parametrize("value", ["0.6", "-1", "abc", "0.155"])
def test_endpoint_rejects_invalid_weight(client: TestClient, value: str) -> None:
    response = client.get("/v1/models/scoring", params={"fundamental_weight": value})
    assert response.status_code == 422
    assert response.json()["error"]["code"] in {"validation_error", "invalid_weight"}
