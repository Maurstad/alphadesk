# Product specification

Source: owner's Phase 1 brief (2026-11-30). Changes require a DECISION_LOG entry.

## Definition

| Item | Value |
| --- | --- |
| Product | AlphaDesk |
| Category | Quantitative Equity Intelligence |
| Direction | Long-only |
| Markets | United States and Europe (Euronext Oslo Børs included as a European exchange) |
| Horizon | 1–6 months |
| Size | Mid-cap and large-cap |
| Min. market cap | USD-equivalent 2 billion |
| Min. average daily traded value | USD-equivalent 2 million over 60 trading days |
| Portfolio capital | Below NOK 250,000 |
| Analysis frequency | Daily, after market close |
| Execution | Manual only |
| Primary currency | NOK |

Purpose: identify, rank, evaluate and monitor attractive equity opportunities using transparent
quantitative models.

## Core principle: four separate questions

| Layer | Question | Stored in |
| --- | --- | --- |
| Stock quality | Is this a strong stock? | `stock_scores` |
| Entry timing | Is now a defined entry point? | `trade_signals.conditions` (future) |
| Portfolio risk | Does it fit the portfolio's risk budget? | `risk_snapshots` (future logic) |
| Trading decision | Act or not, executed manually | `trade_signals` → user's `trades` journal |

**A high stock score must never automatically imply a buy recommendation.**

## Scoring model (target)

Composite = 0.25 Trend + 0.25 Momentum + 0.20 Relative Strength + 0.15 Fundamental Quality +
0.10 Volume + 0.05 Risk Quality. The Fundamental Quality weight is owner-adjustable (0–50 %,
default 15 %); the other weights scale proportionally. Module definitions: `QUANT_MODELS.md` (not implemented in Phase 1).

## Navigation

1 Dashboard · 2 Stock Screener · 3 Market Analysis · 4 Stock Analysis · 5 Watchlist ·
6 Portfolio · 7 Risk Management · 8 Backtesting · 9 Settings

## Dashboard sections

- **A. Market Overview**: US and European regime, major indices, breadth, market status and last update.
- **B. AlphaDesk Opportunities**: highest-ranked, new BUY candidates, watchlist candidates, approaching entry.
- **C. Portfolio Overview**: total value, cash, invested, open positions, drawdown, open risk.
- **D. Risk Overview**: risk per position, sector exposure, currency exposure, correlation warnings.
- **E. Daily Analysis**: analysis date, instruments analyzed, valid signals, data quality warnings.

All sections display honest empty states until real data is connected.

## Data providers (candidates; none purchased)

Financial Modeling Prep, EOD Historical Data, SEC EDGAR, and an FX rate provider. Requirements:
adapter interfaces, server-side credentials, normalized formats, source identification, fetch
timestamps, validation, error handling and missing-data detection. No fabricated prices.

## Non-goals

Automated or broker-connected trading; short selling; intraday analysis; investment advice for
third parties; displaying provider data to other users (licensing).

## Open product questions

1. ~~Fundamental quality as a separate gate?~~ Decided: no gate; the owner can set its weight
   (0–50 %, default 15 %), see DECISION_LOG D-017.
2. Data provider choice and budget (before Phase 3 – Market data).
3. Risk policy values (risk per trade, max position weight, sector caps, drawdown rules).
4. Hosting and accounts.
