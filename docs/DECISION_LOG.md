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
