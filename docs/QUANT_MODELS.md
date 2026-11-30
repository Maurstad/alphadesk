# Quantitative models

Status: **interfaces only.** No module is implemented. Model version `composite-v0-spec`
(status `draft`) records the specified weights. Nothing may be computed with it.

## Composite score

```
Composite = 0.25 × Trend
          + 0.25 × Momentum
          + 0.20 × Relative Strength
          + 0.15 × Fundamental Quality
          + 0.10 × Volume
          + 0.05 × Risk Quality
```

Defined in `apps/quant-api/app/scoring/weights.py`; tests enforce coverage of all six modules,
non-negative weights and an exact sum of 1.

**Owner-adjustable Fundamental Quality weight** (DECISION_LOG D-017): 0–50 % in whole percent,
default 15 %. Other weights w_i become w_i × (1 − f) / 0.85, rounded half-even to 6 decimals,
with the rounding residual added to Trend. Example f = 20 %: Trend 23.5294 %, Momentum
23.5294 %, Relative Strength 18.8235 %, Volume 9.4118 %, Risk Quality 4.7059 %. Every stored
composite score must record the weight it was computed with.

Open design decisions (to settle when implementing, each recorded in DECISION_LOG):
- Scale: each module returns 0–100; cross-sectional percentile vs absolute scoring.
- Missing modules: composite is `NULL` if any module is `NULL`, or re-weighted over available
  modules with a recorded flag. Default proposal: `NULL` (no silent re-weighting).
- Fundamental Quality is not a separate gate; the owner adjusts its weight instead (D-017).

## Module contract

Every module implements `ScoreModule` (`app/scoring/base.py`):

- `score(instrument_id, as_of_date) -> ModuleScore` with `value` 0–100 or `None` plus `missing_inputs`.
- Pure and deterministic for the same inputs and model version.
- Uses only data available at the close of `as_of_date` (see CLAUDE.md §8).
- Documented here with: purpose, inputs, formula, lookbacks, normalization, missing-data rule,
  edge cases, rationale, references, and tests with hand-checked values.

## Modules (to be specified)

| Module | Weight | Intent (to be specified precisely before implementation) |
| --- | --- | --- |
| Trend | 25 % | Direction and persistence of the medium-term price trend |
| Momentum | 25 % | Intermediate-horizon return strength, excluding the most recent weeks |
| Relative Strength | 20 % | Performance versus the relevant regional benchmark and universe |
| Fundamental Quality | 15 % | Profitability, balance-sheet strength and earnings quality, point-in-time |
| Volume | 10 % | Liquidity and volume confirmation |
| Risk Quality | 5 % | Volatility, drawdown behaviour and tail risk |

Candidate ideas carried over from the owner's earlier Oslo Børs app (trading-master), for
evaluation only: 12-1 month momentum, price vs 200-day average, Buffett-style quality criteria
(ROE, debt, margin stability), and weighting signals by historical hit rate.

## Universe filter (specified, not implemented)

Eligible on date D if: listed on a US or European exchange; market cap ≥ USD 2 bn; average daily
traded value over the last 60 trading days ≥ USD 2 m; both converted with the FX rate of each
day. Results stored in `universe_snapshots` including exclusion reasons.

## Separate layers (not scores)

- **Entry timing**: rules defining an actionable entry (to be specified).
- **Portfolio risk**: position sizing, stop distance, exposure and correlation limits (policy
  values not yet decided).
- **Trading decision**: only when quality, timing and risk all qualify. Execution manual.

## Data quality checks (implemented)

`app/services/data_quality.py` – deterministic detection (no repair) of: empty series, mixed
symbols, mixed currencies, unsorted bars, duplicate dates, zero volume and gaps > 7 calendar days
(warning; exchange calendars not modelled yet).
