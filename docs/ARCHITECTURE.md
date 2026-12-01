# Architecture

Status: Phase 1 foundation. Last updated 2026-11-30.

## Overview

```
                ┌───────────────────────────── server side only ─────────────────────────────┐
 Data providers │  apps/quant-api (FastAPI)                                                  │
 (free only:    │   providers/  →  models/ (normalized)  →  services/ (validate, compute)    │
  SEC EDGAR,  ──┼─▶ scoring/ (interfaces)                     │                              │
  Norges Bank)  │                                              ▼ service_role (bypasses RLS) │
                │                                       Supabase PostgreSQL                  │
                └──────────────────────────────────────────────┬────────────────────────────┘
                                                               │ anon key + user JWT (RLS)
 Browser ◀── apps/web (Next.js) ◀── server components ─────────┘
                      └── server-side fetch ──▶ quant-api /health, /v1/models/scoring
```

Principles:

1. **Separation of computation and presentation.** All financial calculations happen in
   `apps/quant-api`. The web app displays stored results; it formats but never computes them.
2. **Provider independence.** Analysis code consumes normalized models only
   (`app/models/market.py`). Providers implement interfaces in `app/providers/base.py`.
   Sources are free only (D-030), and a source is connected only when its terms (or written
   permission) allow automated retrieval, permanent storage, private-application use and derived
   datasets. No daily price source meets this yet (see `docs/DATA_PROVIDER_RECOMMENDATION.md`).
3. **Point-in-time correctness.** Every analysis takes an explicit `as_of_date`; data carries
   `fetched_at` and, for fundamentals, `published_at`. See `CLAUDE.md` §8.
4. **Reproducibility.** Outputs reference an immutable `model_versions` row.
5. **Two data zones.** Shared market/analysis data (read-only for signed-in users, written only by
   the server) and private user data (owner-only via RLS).
6. **Honest emptiness.** Missing data is shown as missing. No demo data in application code.

## Components

### apps/web
- Next.js App Router, React Server Components by default. Route group `(app)` wraps all pages in
  `AppShell` (sidebar on ≥1024 px, slide-in sheet below).
- Routes: `/dashboard`, `/screener`, `/market`, `/stocks`, `/stocks/[symbol]`, `/watchlist`,
  `/portfolio`, `/risk`, `/backtesting`, `/settings`. `/` redirects to `/dashboard`.
- `lib/quant-api.ts` (server-only) calls the API with a timeout and returns a typed result; the
  UI degrades to an explicit "unavailable" state.
- `lib/supabase/{client,server}.ts` create Supabase clients with the anon key and the user
  session. They return `null` until configured. The service-role key is never used here.
- Security headers are set in `next.config.ts`; robots are disallowed (private app).

### apps/quant-api
- `create_app(settings)` factory: JSON logging, CORS (GET only, explicit origins), request id
  middleware (`x-request-id`), unified error format `{"error": {code, message, request_id}}`.
- Endpoints (Phase 1): `GET /health` (status, version, provider and DB configuration flags, no
  secrets), `GET /v1/models/scoring` (module definitions and weights; all `not_implemented`).
- Settings via `pydantic-settings`, prefix `QUANT_API_`, validated at startup, secrets as `SecretStr`.

### packages/contracts
Single source of truth for API types: Pydantic → OpenAPI (`openapi.json`, committed) →
TypeScript (`src/generated/quant-api.ts`) via `pnpm contracts:generate`. A pytest test fails if
the committed schema is stale.

### supabase
Migrations (`supabase/migrations`) define all tables, constraints and RLS; the data model is
described in `docs/DATA_MODEL.md`. `seed.sql` holds reference data only and runs only locally.

Phase 2 principles enforced in the database itself (not only in application code):
- **Identity**: `instruments` is the permanent id; tickers and exchanges live in
  `instrument_listings` with validity periods; identifiers in `instrument_identifiers`.
- **Append-only raw data**: prices, corporate actions, FX rates, index levels and fundamentals
  cannot be updated or deleted. Corrections are new revisions with a reason; the view
  `raw_data_revisions` is the audit trail.
- **Point in time**: `available_at`/`published_at` on raw data, as-of functions, adjusted price
  series with a knowledge cutoff, and `data_cutoff_at` on every analysis output.
- **Reproducibility**: immutable model versions with a config hash; scores store their weights
  and the user's fundamental weight.

Tests: `scripts/test-migrations.sh` applies everything to a throwaway PostgreSQL with a
test-only stand-in for Supabase's `auth` schema, then runs `scripts/run-db-tests.sh`
(`supabase/tests/sql/*.sql`, each file in its own rolled-back transaction) and an upgrade test.
The CI job `supabase` repeats the SQL tests on a real local Supabase stack and runs
`supabase/tests/integration/rls.test.mjs` (two real Auth users, PostgREST).

## Design system

Dark-first institutional workstation. Tokens in `apps/web/src/app/globals.css`:

| Token | Use |
| --- | --- |
| `--background #0d0e10`, `--surface #131518`, `--surface-raised` | Page, panels, hover |
| `--border`, `--border-strong` | 1 px hairlines; panels are bordered, not shadowed |
| `--foreground`, `--muted`, `--faint` | Text hierarchy |
| `--accent` (muted blue) | Active navigation, focus, primary action |
| `--positive`, `--negative`, `--warning` | Restrained status colors, never decorative |

Rules: 13 px base text, 11 px uppercase section labels, tabular monospaced numbers (`num`
utility), 2–4 px radii, no gradients, no decorative animation, dense grids with 8 px gaps.
Building blocks: `Panel` (titled bordered section), `Metric`/`MetricGrid`, `EmptyTable`,
`EmptyState`, `Badge`. System font stacks (no web-font download at build time).

## Deviations from the proposed structure

| Change | Reason |
| --- | --- |
| `apps/quant-api/app/providers/` and `app/scoring/` added | Keep provider adapters and scoring contracts out of generic `services/` |
| `apps/web/tests/` and `apps/web/e2e/` | Separate Vitest unit tests and Playwright browser tests |
| `supabase/tests/` | Database tests next to the schema they verify |
| `supabase/config.jsonc` (not `.toml`) | Format generated by the current Supabase CLI (v3) |
| Tables `analysis_runs`, `market_index_levels`, `watchlist_items` added | Needed by Daily Analysis, Major indices and Watchlist; see DATA_MODEL.md |
| `.github/workflows/ci.yml` added | Runs the same checks on every pull request (no deployment) |

## Hosting (not deployed; decision pending)

Candidate setup for a later phase: web on Vercel, quant API on a container host (Render or
Fly.io), Supabase Cloud for database/auth, and a scheduled job (e.g. GitHub Actions) for the daily
after-close run. Requires accounts owned by the product owner and explicit approval.
