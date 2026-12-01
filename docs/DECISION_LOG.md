# Decision log

Newest first. Each entry: date, decision, reason, consequences. Model changes also need a new
`model_versions` row (see CLAUDE.md §12).

## 2026-11-30 — Phase 1 foundation decisions

**D-001 Separate private repository `alphadesk`.** Approved by the owner. Keeps the existing
Oslo Børs Streamlit app (`trading-master`) running unchanged.

**D-002 Oslo Børs included as a European exchange.** Approved with the plan. Oslo is formally in
Europe and NOK is the base currency; the USD 2 bn cap filter will exclude many Oslo listings.

**D-003 English UI; owner communication in Norwegian.** Approved with the plan.

**D-004 No data provider in Phase 1.** Adapters are interfaces with a "not configured / not
implemented" status. Provider choice (EOD Historical Data suggested; FMP alternative; SEC EDGAR
as a free supplement for US filings) is deferred to Phase 2. Nothing purchased.

**D-005 Fundamental Quality at 15 % per specification.** The owner's earlier app used
fundamentals as a first filter; whether to add a separate gate is an open question for the owner.

**D-006 Tooling.** pnpm workspaces for TypeScript, uv for Python. Fast, lockfile-based, minimal.

**D-007 Contracts generated from OpenAPI.** Pydantic schemas are the single source of truth;
`packages/contracts` is generated with `openapi-typescript`. A pytest test detects stale output.

**D-008 Pinned compatible versions rather than absolute latest.** TypeScript 5.9.3 instead of
7.0 and ESLint 9 instead of 10, because `typescript-eslint` (via `eslint-config-next`) and
`openapi-typescript` do not yet support TypeScript ≥ 6.1 / ESLint 10. Revisit when they do.

**D-009 `httpx2` as test dependency; `httpx` and `scipy` not added.** Starlette's TestClient now
expects `httpx2`. Runtime HTTP client and SciPy are added in the phase that first needs them, to
avoid unused dependencies.

**D-010 Text + CHECK constraints instead of Postgres enums.** Easier to evolve via additive
migrations.

**D-011 Long-format, append-only fundamentals with `published_at`.** Enables point-in-time
queries and keeps restatements auditable.

**D-012 Added tables `analysis_runs`, `market_index_levels`, `watchlist_items`.** Required by the
Daily Analysis panel, Major indices and Watchlist page. `fundamental_estimates`,
`technical_indicators` and `backtest_runs` are designed but deferred until their models are defined.

**D-013 Database tests on plain PostgreSQL.** Docker was unavailable in the build environment, so
migrations + RLS are verified with `scripts/test-migrations.sh` against PostgreSQL 16 and a
test-only `auth` stand-in. Must also be verified on a real local Supabase stack.

**D-014 System fonts.** No web-font download at build time (works offline and in restricted CI).

**D-015 CI on GitHub Actions** runs Python, web and database checks on pull requests. No deploy.

## 2026-11-30 — Lightweight Charts agent skills

**D-016 Added TradingView's official Lightweight Charts skills** (`lightweight-charts`,
`lightweight-charts-plugin-authoring`) at the owner's request via
`npx skills add tradingview/lightweight-charts`. Installed as copies in `.claude/skills/`, pinned
in `skills-lock.json` (upstream commit `cd3aba9`). Reviewed before commit: documentation and
v5 API guidance only. Update with `npx skills update`, and review the diff before committing.

## 2026-11-30 — Adjustable Fundamental Quality weight

**D-017 The owner chooses the Fundamental Quality weight (default 15 %).** Owner's answer to
open question D-005. Range 0–50 % in whole percent. The other five modules keep their relative
proportions and are scaled by (1 − f) / 0.85 so the total stays exactly 100 % (rounded to six
decimals, residual to Trend; see `composite_weights` in `app/scoring/weights.py`). 0 % switches
fundamentals off. No separate fundamental gate. Phase 1 offers a preview on the Settings page
and `GET /v1/models/scoring?fundamental_weight=`; saving the choice per user needs sign-in and a
settings table (Phase 2). When scores are stored, the weight used must be recorded with them.

## 2026-12-01 — Phase 2: database and data model

Approved by the owner on 2026-11-30 (plan: Phase 2 plan document; decisions 1–3 and
requirements A–E).

**D-018 Instrument identity separate from tickers.** `instruments` is the permanent id;
`instrument_listings` (exchange, symbol, currency, quote unit, validity period) and
`instrument_identifiers` (ISIN, FIGI, ... with validity) hold what can change. Migration 0008
moves `symbol`, `exchange_id`, `isin`, `currency` and `external_ids` out of `instruments`.
This is a **destructive change approved by the owner** on the condition that no data is lost.
Data migration plan: copy every row into the new tables first, verify in the same transaction
that every old value exists in the new tables, abort otherwise, then drop the columns. Verified
by the upgrade test in `scripts/test-migrations.sh`. No production database existed at the time.

**D-019 Real Supabase testing in GitHub Actions.** Docker is not available in the development
environment, so a CI job starts a local Supabase stack, runs the SQL tests on it, and tests RLS
with two real users through Supabase Auth and PostgREST (`supabase/tests/integration`). Uses
Node's built-in `fetch` and test runner: no new dependency (supabase-js was not needed).
Supersedes the open item in D-013.

**D-020 Backtest runs are private per user.** The creator owns the run; others cannot read or
change it. Users may create and edit drafts; status, results and timing are written only by the
server. Finished runs are frozen.

**D-021 Append-only raw data with revisions.** Prices, corporate actions, FX rates and index
levels: UPDATE/DELETE blocked by triggers; a correction is a new row (`revision`,
`supersedes_id`, `correction_reason`), the old row is kept and marked not current. Fundamentals
keep their existing restatement model (new row, later `published_at`, now linked and with a
reason). `raw_data_revisions` shows previous value, new value, source, fetch time, availability
time and reason (requirement C).

**D-022 Adjusted prices as point-in-time series (requirement A).** Raw prices are never
adjusted in place. A split or total-return series records its `as_of_date`, knowledge cutoff,
method version and the exact corporate actions applied; triggers reject actions or price
revisions that were not yet available. Historical backtests must use the series built as of
their own date, not the latest adjusted history.

**D-023 GBX is a quote unit, not a currency (requirement E).** `currency_code` rejects GBX/ZAC/
ILA. Listings and prices carry `quote_unit` and a generated `quote_divisor`; prices are stored as
quoted. Every currency conversion is recorded in `fx_conversions` with the exact rate row, its
observation time and source.

**D-024 Reproducible outputs (requirement D).** Model versions get a parent link, a config hash
(duplicates rejected) and status rules (draft → active → retired, never deleted). Stored scores
record the full weight set, the user's fundamental weight and a data cutoff; universe snapshots,
regimes and signals record a data cutoff. All outputs are immutable.

**D-025 User settings table.** `user_settings.fundamental_weight` (0–0.50, default 0.15), owner
only. Completes the "save per user" part of D-017 at the database level; the web form is wired
up together with sign-in.

**D-026 Least-privilege functions.** No function in `public` is executable by anon. Only the
as-of/resolve helpers and `owns_portfolio` are granted to authenticated users.
`owns_portfolio` stays the only SECURITY DEFINER function. A catalog test enforces this.

## 2026-11-30 — Phase 2 review corrections (owner review of PR #2)

All three are in the new, additive migration 0018 (earlier migrations unchanged).

**D-027 Analyst estimates have an explicit `available_at`.** `estimate_as_of` (what the
consensus describes), `available_at` (when it became public) and `fetched_at` (when we retrieved
it) are separate, with `estimate_as_of <= available_at <= fetched_at`. Point-in-time queries
filter only on `available_at`, so an estimate published after a cutoff can never appear in a
historical query, even if its `estimate_as_of` is earlier. Why: filtering on `estimate_as_of`
would leak late-published snapshots backwards (look-ahead). The table held no data, so the
NOT NULL column is safe.

**D-028 Daily price availability is checked against the exchange session close.** The previous
check only required `available_at` after midnight UTC on the trade date, which allowed a US close
to be "available" hours before the session ended. Now a price needs an open
`exchange_trading_days` row for its listing's exchange and `available_at >= session_close_at`
(UTC, so timezone and early closes are handled). An open session must state its close time.
Ingestion contract: calendar first, prices after; missing calendar = rejected, not guessed.
Effect: Phase 3 must load exchange calendars before prices.

**D-029 `execution_lag_days` counts trading sessions, not calendar days.** A Friday-close signal
with lag 1 executes on the next open session (Monday or later), never on a weekend or holiday.
Documented on the column; `nth_trading_session_after(exchange, date, n)` resolves the execution
date from the calendar and returns NULL where the calendar has gaps. Phase 3 (calendars) and the
backtesting phase must use it or the same rule.

## 2026-11-30 — Data budget (owner decision, Phase 3A revision)

**D-030 Data budget 0 NOK, permanently; free sources only; US and all of Europe.** All market
data comes from free sources. No paid APIs, subscriptions, data licences or trials that require
payment; paid sources are not a fallback or future upgrade, and nothing may assume a later
purchase. The market universe stays the US and all of Europe (UK, Norway, Sweden, Denmark,
Finland, the rest of Europe); coverage is reported per market and no market is removed without
the owner's approval. Free access is not permission: a source becomes a production dependency
only if its terms allow automated retrieval and private storage; otherwise it is an unresolved
risk. Rate limits, blocks and access controls are never circumvented. Why: owner decision.
Expected effect: EODHD (the earlier recommendation) and all paid providers are dropped; US
fundamentals (SEC EDGAR) and FX (Norges Bank) are well covered; European fundamentals are partial
(annual ESEF reports, availability often reconstructed); daily prices depend on resolving Yahoo's
or Stooq's terms. Data-quality flags and an availability precision (`exact_timestamp`,
`date_only`, `first_observed`, `reconstructed`, `unknown`) make weak data visible instead of
hiding it. Evidence: `DATA_PROVIDER_EVALUATION.md`.

## 2026-12-01 — Daily price source (owner decision)

**D-031 Yahoo Finance via yfinance for daily prices, licence risk accepted by the owner.** Yahoo's
Terms of Service forbid automated data collection "without our express, prior permission", and
no permission was sought or given. The owner chose to accept that risk for private,
non-commercial use (options considered: ask for written permission first; accept the risk; manual
downloads). Conditions: low volume (one request at a time with a fixed pause, about one daily
refresh per instrument plus a one-off backfill); no circumvention of blocks or limits (no proxies,
rotating identities or CAPTCHA solving; a block stops the run and is logged); private storage only,
nothing shown to others; every Yahoo row flagged `price_licence_risk_accepted` with source `yahoo`;
the adapter stays replaceable by another free source. Expected effect: Phase 3B can test and later
ingest prices; access may stop at any time, in which case AlphaDesk shows stale-data warnings and no
new candidates rather than guessing. Evidence: `DATA_PROVIDER_EVALUATION.md` (Yahoo section).
