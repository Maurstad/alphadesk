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

## Data sources (free only; none connected)

Data budget **0 NOK, permanently** (D-030): all market data from free sources, no paid APIs,
subscriptions, licences or paid trials, and no dependency that assumes a later purchase. Markets:
the US and all of Europe; coverage is reported honestly per market. Candidates: SEC EDGAR (US
fundamentals), ESEF/UKSEF annual reports and official announcement services (European
fundamentals), Norges Bank and ECB (FX) and official exchange notices (calendars). **Daily prices
are unresolved:** no free source was found whose terms permit automated retrieval, permanent
storage, private-application use and derived datasets for the US and Europe (see
`DATA_PROVIDER_RECOMMENDATION.md`). Yahoo Finance and Stooq are potential sources with licence
permission unresolved, not approved. Requirements: adapter interfaces, normalized formats, source
identification, fetch timestamps, availability precision, validation, error handling and
missing-data detection. No fabricated prices. Fewer reliable candidates are preferred over many
candidates based on weak data.

## Non-goals

Automated or broker-connected trading; short selling; intraday analysis; investment advice for
third parties; displaying provider data to other users (licensing).

## Open product questions

1. ~~Fundamental quality as a separate gate?~~ Decided: no gate; the owner can set its weight
   (0–50 %, default 15 %), see DECISION_LOG D-017.
2. ~~Data provider budget~~ Decided: 0 NOK, free sources only (D-030). Open: a free and permitted
   source for daily prices, Europe in particular (before price-based modules).
3. Risk policy values (risk per trade, max position weight, sector caps, drawdown rules).
4. Hosting and accounts.
