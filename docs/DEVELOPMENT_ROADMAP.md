# Development roadmap

Each phase starts only after the owner approves it. Scope changes go in DECISION_LOG.md.

## Phase 1 — Foundation (current)

Monorepo, web shell with nine routes and empty states, dashboard A–E, screener, stock analysis,
portfolio and risk layouts, FastAPI skeleton (config, logging, errors, health, provider and
scoring interfaces, data-quality checks), shared contracts, Supabase schema with RLS, CI,
documentation and tests. **No market data, scores or signals.**

## Phase 2 — Data foundation (proposed)

1. Owner chooses data provider(s) and budget; review licence terms.
2. Implement the chosen price/fundamentals adapter and an FX adapter with recorded fixtures for tests.
3. Ingestion jobs writing to Supabase (service role), with `data_quality_events`.
4. Exchange calendars; corporate-action handling and adjusted series.
5. Universe filter (market cap and liquidity in USD) with `universe_snapshots`.
6. Connect a local or cloud Supabase project (with approval) and sign-in for the owner.
7. Save the owner's settings (e.g. Fundamental Quality weight) in a `user_settings` table with RLS.

## Phase 3 — Scoring modules

Specify and implement Trend, Momentum, Relative Strength, Fundamental Quality, Volume and Risk
Quality one at a time, each with documentation, tests and a model version. Composite score and
screener ranking.

## Phase 4 — Market regimes, entry timing and risk

Regional regime model; entry conditions; risk policy (owner decides values); position sizing,
exposure and correlation checks; `trade_signals`.

## Phase 5 — Portfolio and journal

Manual trade journal, positions, NOK valuation with historical FX, drawdown, risk snapshots,
watchlist.

## Phase 6 — Backtesting

Point-in-time backtester with next-day execution, costs, in/out-of-sample separation and
`backtest_runs`; hit-rate reporting per model version.

## Phase 7 — Operations

Hosting (with approval), scheduled daily after-close run, monitoring and alerts.
