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

## Phase 3 — Market data (in progress)

Binding constraint (D-030): **data budget 0 NOK, permanently**; all market data from free
sources; markets are the US and all of Europe. Free access is not permission: a source becomes a
production dependency only if its terms allow automated retrieval, permanent storage,
private-application use and derived datasets.

Phase 3A — source evaluation (done, documents only; merged in PR #3 on 2026-12-01, D-032):
`DATA_PROVIDER_EVALUATION.md`, `DATA_PROVIDER_TEST_PLAN.md`, `DATA_PROVIDER_RECOMMENDATION.md`,
`FREE_MARKET_DATA_FEASIBILITY.md`, `DATA_PERMISSION_REQUESTS.md` (drafts, not sent). Result: no
price source is approved for production. US: Massive Stocks Basic, Conditional – not
implementation-ready. Europe: permission unresolved for every venue; EuroCTP and Nasdaq Nordic
blocked at 0 NOK under their current terms.

Phase 3B — implementation planning (documents only; planning merged in PR #4):
`MARKET_DATA_IMPLEMENTATION_PLAN.md`, `MARKET_DATA_COVERAGE_MATRIX.md`,
`MARKET_DATA_PHASE_3B_DECISIONS.md`. Separates historical backfill from daily collection, adds a
history status per instrument, and proposes stages that each need the owner's approval:

0. Permissions and owner decisions (requests sent only by the owner).
1. Approved non-price sources: exchange calendars (loaded before prices, D-028), Norges Bank FX,
   SEC EDGAR, filings.xbrl.org.
2. Additive migrations: `raw_payloads`, availability precision, new `data_source` values,
   data-quality kinds, history status.
3. US prices via Massive, the prioritised US source (D-038), in this order: purge design (D-039,
   `LICENSED_DATA_PURGE_DESIGN.md`), purge implementation and testing (new migrations, separate
   approval), free-plan licence clarification (R7), Massive integration with synthetic fixtures,
   and the first real retrieval only after a separate owner approval. Backfill and daily
   collection are approved separately.
4. European prices venue by venue, only after written permission.
5. Universe, liquidity and per-market coverage reporting; sign-in and settings when a Supabase
   project is connected (with approval).

No implementation starts without the owner's approval of the stage.

Owner decisions 2026-12-01 (D-033 to D-037): priority requests R2, R1, R7 and R8, sent only by the
owner; backfill question in R2–R6, R10 and R11; history status adopted; Stage 1 may start with the
approved non-price sources; remaining European venues researched as documentation
(`EUROPEAN_VENUES_RESEARCH.md`, no venue Approved). Stage 1 plan:
`STAGE_1_IMPLEMENTATION_PLAN.md`. Stage 1 code starts in a separate PR only after the owner approves
the plan; the first real retrieval from SEC EDGAR or Norges Bank needs a further approval. B-1 and
B-2 were decided later the same day (D-038, D-039; see stage 3 above); C-2 and D-2 remain open.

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
