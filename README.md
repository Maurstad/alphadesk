# AlphaDesk

**Quantitative Equity Intelligence** — a private, long-only decision-support platform for US and
European mid- and large-cap equities (1–6 month horizon, NOK base currency, manual execution only).

> Status: **Phase 2 – database & data model.** The application shell, API skeleton, the full
> point-in-time database schema (with RLS) and documentation exist. No market data provider is
> connected, no scores or signals are computed, and every screen shows honest empty states.
> Nothing is deployed.

## Repository layout

```
apps/web            Next.js UI (TypeScript, Tailwind v4, shadcn/ui, Lightweight Charts v5)
apps/quant-api      FastAPI quantitative engine (Python, Pydantic, pandas, NumPy)
packages/contracts  TypeScript types generated from the API's OpenAPI schema
supabase            Config, migrations (with RLS), local seed, database tests
docs                Architecture, product spec, data model, models, roadmap, decision log
scripts             check-all, contract generation, migration tests
```

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for how the parts fit together and
[`CLAUDE.md`](CLAUDE.md) for the engineering rules.

## Prerequisites

- Node.js 22+ and pnpm 10 (`corepack enable`)
- Python 3.12+ and [uv](https://docs.astral.sh/uv/)
- Optional: PostgreSQL 15+ binaries (database tests), Docker + Supabase CLI (full local Supabase)

## Getting started

```bash
pnpm install                                  # JavaScript dependencies
(cd apps/quant-api && uv sync)                # Python dependencies
cp .env.example apps/web/.env.local           # optional; everything works unconfigured
cp .env.example apps/quant-api/.env           # optional
```

Run the two services in separate terminals:

```bash
pnpm dev:api     # FastAPI on http://127.0.0.1:8000  (docs at /docs, health at /health)
pnpm dev:web     # Next.js on http://localhost:3000
```

The web app works without the API; pages that need it (Settings, Stock Analysis) show that it
is unreachable.

### Local Supabase (optional)

Requires Docker. Uses only your machine, never a remote project.

```bash
pnpm dlx supabase start      # starts local Postgres/Auth and applies migrations + seed.sql
pnpm dlx supabase status     # prints the local URL and anon key for apps/web/.env.local
```

With a local stack running, the same database tests run against it:

```bash
DATABASE_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres bash scripts/run-db-tests.sh
SUPABASE_URL=http://127.0.0.1:54321 SUPABASE_ANON_KEY=... SUPABASE_SERVICE_ROLE_KEY=... \
  node --test supabase/tests/integration/*.test.mjs   # two real users through Auth + PostgREST (local only)
```

## Quality checks

```bash
pnpm check            # everything below, in order
pnpm test:api         # pytest
pnpm typecheck        # TypeScript
pnpm lint             # ESLint
pnpm test             # Vitest
pnpm build            # production build
pnpm test:e2e         # Playwright, desktop + mobile (run after build;
                      # first time: pnpm --filter @alphadesk/web exec playwright install chromium)
bash scripts/test-migrations.sh   # migrations + SQL tests (RLS, point in time, revisions) on a
                                  # throwaway local PostgreSQL; never touches a remote database
pnpm contracts:generate           # after changing API schemas
```

## Environment variables

All variables are documented in [`.env.example`](.env.example). None are required for Phase 1.

| Variable | Where | Secret | Purpose |
| --- | --- | --- | --- |
| `NEXT_PUBLIC_SUPABASE_URL` | web | no | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | web | no (RLS-protected) | Browser access as the signed-in user |
| `QUANT_API_URL` | web server | no | Where Next.js reaches the quant API |
| `QUANT_API_ENVIRONMENT`, `QUANT_API_LOG_LEVEL`, `QUANT_API_LOG_JSON`, `QUANT_API_CORS_ORIGINS` | API | no | Runtime settings |
| `QUANT_API_BASE_CURRENCY`, `QUANT_API_MIN_MARKET_CAP_USD`, `QUANT_API_MIN_AVG_DAILY_VALUE_USD`, `QUANT_API_LIQUIDITY_LOOKBACK_DAYS` | API | no | Product constants |
| `QUANT_API_SUPABASE_URL`, `QUANT_API_SUPABASE_SERVICE_ROLE_KEY` | API | **yes** | Server-side database writes |
| `QUANT_API_FMP_API_KEY`, `QUANT_API_EODHD_API_KEY`, `QUANT_API_FX_PROVIDER_API_KEY` | API | **yes** | Data providers (not used yet) |
| `QUANT_API_SEC_EDGAR_USER_AGENT` | API | no | Identification required by SEC EDGAR |

## Safety

AlphaDesk is decision support. It never executes trades, and a high score is never by itself a
buy recommendation. No financial data in this repository is real or fabricated: screens stay
empty until a data provider is connected.
