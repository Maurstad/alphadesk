# CLAUDE.md — AlphaDesk engineering rules

These instructions apply to every development session in this repository. Read them before
changing anything. When a rule here conflicts with a request, stop and ask the owner.

## 1. Product purpose

AlphaDesk is a private **quantitative equity decision-support platform** (Quantitative Equity
Intelligence). It identifies, ranks, evaluates and monitors long-only equity opportunities in
**US and European mid- and large-caps** for a **1–6 month horizon**, for one private investor
with a portfolio below NOK 250,000. Base currency is **NOK**. Analysis runs **daily after market
close**. Execution is **always manual**: AlphaDesk never places, routes or simulates live orders.

The system keeps four concepts strictly separate, in code, data and UI:

1. **Stock quality** – composite score (`stock_scores`).
2. **Entry timing** – whether price action offers a defined entry now.
3. **Portfolio risk** – sizing, stop distance, exposure, correlation (`risk_snapshots`).
4. **Trading decision** – only when 1–3 all qualify (`trade_signals`), executed by the human.

A high score must never by itself be presented or stored as a buy recommendation.

Full specification: `docs/PRODUCT_SPEC.md`. Current phase and scope: `docs/DEVELOPMENT_ROADMAP.md`.
Do not start work belonging to a later phase without the owner's explicit approval.

## 2. Architecture

Monorepo (pnpm workspaces for TypeScript, uv for Python). Details: `docs/ARCHITECTURE.md`.

| Path | What | Stack |
| --- | --- | --- |
| `apps/web` | User interface | Next.js (App Router), React, TypeScript, Tailwind v4, shadcn/ui, Lightweight Charts v5 |
| `apps/quant-api` | Quantitative engine + API | Python 3.12+, FastAPI, Pydantic, pandas, NumPy |
| `packages/contracts` | TS types generated from the API's OpenAPI schema | openapi-typescript |
| `supabase` | Database schema, RLS, seed, DB tests | Supabase / PostgreSQL |
| `docs` | Architecture, product, data model, models, roadmap, decision log | Markdown |
| `scripts` | Repo-level tooling (`check-all`, contract generation, migration tests) | Node, Bash |

Data flow: providers → quant-api (normalize, validate, compute) → Supabase (service role) →
web (reads via user session + RLS; reads API status via server-side fetch).

## 3. Folder conventions

**apps/web/src**
- `app/` routes only: thin pages that compose features. Route group `(app)` holds the shell.
- `features/<area>/` UI for one product area (dashboard, screener, stock-analysis, portfolio, risk, settings).
- `components/ui/` shadcn-style primitives. `components/common/` shared building blocks
  (`Panel`, `EmptyState`, `Metric`, `EmptyTable`, `PageHeader`). `components/layout/` the shell.
- `lib/` pure helpers (formatting, validation, env, API clients). `lib/supabase/` clients.
- `hooks/`, `types/` as named.
- Tests: `apps/web/tests/*.test.ts(x)` (Vitest), `apps/web/e2e/*.spec.ts` (Playwright).

**apps/quant-api/app**
- `api/routes/` HTTP layer only. `schemas/` Pydantic request/response models (the API contract).
- `core/` config, logging, errors. `models/` normalized domain models.
- `providers/` external data adapters behind interfaces in `providers/base.py`.
- `services/` orchestration and deterministic checks. `scoring/` scoring module interfaces and weights.
- Tests in `apps/quant-api/tests/`, one file per concern.

**supabase**: `migrations/<UTC timestamp>_<name>.sql`, `seed.sql` (local only), `tests/`.

## 4. Coding standards

- TypeScript `strict` with `noUncheckedIndexedAccess`. No `any`. No `@ts-ignore` without a comment.
- Python: type hints everywhere; `mypy --strict`, `ruff` (lint + format) must pass.
- Small modules, explicit names, no dead code, no commented-out code.
- Server Components by default; add `"use client"` only for interactivity.
- Validate every external input (URL params, forms, env, provider payloads) with zod (web) or
  Pydantic (API). Fail closed.
- Add a dependency only when it removes real complexity; record why in `docs/DECISION_LOG.md`.
- Pin exact versions in `package.json`; keep `pnpm-lock.yaml` and `uv.lock` committed.
- Charts: use the `lightweight-charts` skill in `.claude/skills/` (v5 API, client-only in Next.js).
- UI language is English. Design: dark, dense, restrained (see `docs/ARCHITECTURE.md#design-system`).
  No gradients, decorative animation, oversized headings or large rounded cards.

## 5. Testing requirements

Every change ships with tests. Before declaring work done, run `pnpm check` (or the relevant
subset) and report real results. Never skip, disable or weaken a test to get green.

- Python: `cd apps/quant-api && uv run pytest` (+ `ruff`, `mypy`).
- Web: `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm build`, `pnpm test:e2e` (after build).
- Database: `bash scripts/test-migrations.sh` (throwaway local PostgreSQL, never remote). SQL
  tests live in `supabase/tests/sql/`, one file per area; CI also runs them on a real local
  Supabase stack plus `supabase/tests/integration/` (Auth + PostgREST).
- Every financial calculation needs unit tests with hand-checked expected values, edge cases
  (missing data, zero/negative, single observation) and a determinism test.
- After changing API schemas: `pnpm contracts:generate` and commit the result (a test enforces this).

## 6. Financial calculation rules

- All financial calculations live in `apps/quant-api` (or pure, tested `lib/` functions for display
  formatting only). **Never compute financial values inside UI components.**
- Calculations must be **deterministic, pure and reproducible**: same inputs + same model
  version → identical output. No randomness without a fixed, recorded seed. No wall-clock
  dependence inside calculations (`as_of_date` is an explicit argument).
- Use `Decimal` (Python) / `numeric` (SQL) for money and prices at storage and API boundaries.
  Floating point is acceptable inside vectorized statistics; round only at presentation.
- Currency: convert to NOK (or USD for universe thresholds) only with the FX rate for the same
  date from `fx_rates`. Never use a "current" rate for a historical date. Record the rate used.
- Prices are stored raw; adjusted series are derived from `corporate_actions` and must be auditable.
- Missing data stays missing (`None`/`NULL`). Never fill with 0, the last value, an average or an
  interpolation unless the model documentation explicitly defines that treatment.
- Composite weights are configuration in `app/scoring/weights.py`; they must cover every module and
  sum to exactly 1 (enforced by tests).

## 7. Data integrity requirements

- Every external record carries `source` and `fetched_at` (and `published_at` for fundamentals).
- Provider payloads are converted to normalized models (`app/models/market.py`) and validated
  before use. Analysis code never imports a concrete provider.
- Run data-quality checks (`app/services/data_quality.py`) on every ingest; persist issues to
  `data_quality_events`. Checks detect and report; they never silently repair.
- Historical rows are append-only: restatements are new rows with a later `published_at`.
- Keep delisted instruments and per-date universe membership (`universe_snapshots`).

## 8. Rules against look-ahead bias

- An analysis for `as_of_date = D` may only use information **publicly available at the close of D**:
  prices with `trade_date <= D`; fundamentals with `published_at` before the close of D (never
  `period_end`); index membership and corporate actions known at D.
- Use the universe as it was on D, including companies that later delisted (no survivorship bias).
- Signals computed at the close of D can be acted on no earlier than the next **trading session**
  of the exchange (from `exchange_trading_days`, not D+1 calendar day; see D-029).
  Backtests must model that delay and realistic costs.
- Never tune parameters on a test period. Separate in-sample and out-of-sample periods and record
  both in `backtest_runs`.
- Any helper that takes a date range must refuse data beyond `as_of_date`. Write a test that
  proves it.

## 9. Rules against fabricated financial data

- **Never invent, estimate or hard-code prices, fundamentals, scores, index levels, FX rates or
  portfolio values** in code, seeds, docs or UI. Empty states show "—" and "No data".
- Test data must be synthetic, obviously fake (symbols like `DEMO-A`, `TESTONLY`, year 2000 dates,
  round prices), tagged `DataSource.DEMO_FIXTURE` or `source = 'manual'` in DB tests, and live only
  under `tests/` / `e2e/`. ESLint forbids importing fixtures from application code.
- `seed.sql` may contain reference data only (exchange MICs, model definitions). Never market data.
- If real data is unavailable, return an explicit error (`DataUnavailableError`) rather than a guess.

## 10. Security requirements

- Secrets live in environment variables only. Never commit `.env*` files (only `.env.example`).
- Only `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` may reach the browser.
  Service-role and provider keys are used only in `apps/quant-api` on the server.
- Server-only web modules import `server-only`.
- Every table has RLS enabled. Shared market data: read for `authenticated`, write only via
  `service_role`. User-owned data: owner-only policies (`auth.uid()`). Add an RLS test in
  `supabase/tests/sql/99_rls.sql` for every new table (a catalog test also fails if any table
  lacks RLS or anon has any privilege).
- API errors never leak internals; use the shared error format in `app/core/errors.py`.
- **No deployments, remote database changes, destructive migrations or paid subscriptions
  without the owner's explicit approval.** Never execute real trades or connect to a broker.
- Do not run destructive shell commands or overwrite existing files without approval.

## 11. Database migrations

- Schema changes only through new files in `supabase/migrations/`; never edit an applied migration.
- Prefer additive changes. Destructive changes (drop/rename/narrow) need explicit approval and a
  data migration plan in `docs/DECISION_LOG.md`.
- Update `docs/DATA_MODEL.md` in the same change.

## 12. Documenting model changes

Any change to a scoring module, weights, thresholds, universe rules, regime logic or risk rules:

1. Create a **new** `model_versions` entry (existing versions are immutable; a DB trigger enforces it).
2. Update `docs/QUANT_MODELS.md` (definition, inputs, formula, missing-data handling, rationale).
3. Add a dated entry to `docs/DECISION_LOG.md` (what, why, expected effect, evidence).
4. Add or update deterministic tests with hand-checked values.
5. Backtest results that motivated the change must be reproducible from a `backtest_runs` row.

## 13. Workflow

- Work incrementally on a feature branch; small commits with clear messages.
- Summarize changed files, decisions, test results and known limitations at the end of each task.
- Keep `README.md`, `docs/` and this file in sync with reality.
