# Development roadmap

Each phase starts only after the owner approves it. Scope changes go in DECISION_LOG.md.

## Phase 1 — Foundation (done)

Monorepo, web shell with nine routes and empty states, dashboard A–E, screener, stock analysis,
portfolio and risk layouts, FastAPI skeleton (config, logging, errors, health, provider and
scoring interfaces, data-quality checks), shared contracts, Supabase schema with RLS, CI,
documentation and tests. **No market data, scores or signals.**

## Phase 2 — Database & data model (done)

Migrations 0008–0018: instrument identity history, append-only prices with corrections,
point-in-time adjusted series, trading calendar, FX traceability, point-in-time fundamentals and
estimates, technical indicator storage, model history and reproducible outputs, private
backtest records, data-quality taxonomy and revision trail, user settings, RLS hardening.
Tests on plain PostgreSQL and on a real local Supabase stack in CI. No market data.

## Phase 3 — Market data (recommended next)

Binding constraint (D-030): **data budget 0 NOK, permanently**; all market data from free
sources; markets are the US and all of Europe. Free access is not permission: a source becomes a
production dependency only if its terms allow automated retrieval and private storage.

Phase 3A (source evaluation, documents only, revised to free sources):
`DATA_PROVIDER_EVALUATION.md`, `DATA_PROVIDER_TEST_PLAN.md`, `DATA_PROVIDER_RECOMMENDATION.md`.
Price source decided: Yahoo via yfinance with the licence risk accepted by the owner (D-031).
Awaiting approval of Phase 3B.

Phase 3B (after approval):

1. Test the clean free sources (SEC EDGAR, Norges Bank, filings.xbrl.org) and read the remaining
   terms (ECB, FCA, national OAMs, Stooq). Test Yahoo prices under the D-031 conditions (low
   volume, stop on any block, private storage only).
2. Additive migrations (with approval): `raw_payloads`, availability precision
   (`exact_timestamp`, `date_only`, `first_observed`, `reconstructed`, `unknown`), new
   `data_source` values, data-quality flags.
3. Exchange calendars from official notices, with actual session close times (incl. early
   closes), loaded **before** prices: the database rejects a price without an open session or
   available before its close (D-028).
4. Adapters (client, raw store, mapper) with recorded synthetic fixtures; ingestion jobs writing
   to Supabase (service role), with `data_quality_events`. Corporate-action handling and adjusted
   series.
5. Universe filter (market cap and liquidity in USD) with `universe_snapshots` from the first
   ingestion day; coverage reported per market (usable / limited / insufficient).
6. Connect a local or cloud Supabase project (with approval) and sign-in for the owner; save the
   fundamental weight in `user_settings` from the Settings page.

## Phase 4 — Scoring modules

Specify and implement Trend, Momentum, Relative Strength, Fundamental Quality, Volume and Risk
Quality one at a time, each with documentation, tests and a model version. Composite score and
screener ranking.

## Phase 5 — Market regimes, entry timing and risk

Regional regime model; entry conditions; risk policy (owner decides values); position sizing,
exposure and correlation checks; `trade_signals`.

## Phase 6 — Portfolio and journal

Manual trade journal, positions, NOK valuation with historical FX, drawdown, risk snapshots,
watchlist.

## Phase 7 — Backtesting

Point-in-time backtester with execution on the next trading session(s) resolved from the
exchange calendar (`execution_lag_days` = trading sessions, D-029; never weekends or holidays), costs, in/out-of-sample separation and
`backtest_runs`; hit-rate reporting per model version.

## Phase 8 — Operations

Hosting (with approval), scheduled daily after-close run, monitoring and alerts.
