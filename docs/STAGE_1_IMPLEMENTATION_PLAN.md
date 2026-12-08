# Stage 1 implementation plan: approved non-price sources

Status: **plan only**, 2026-12-01 (D-036). No code, migration, account, API key or real data
retrieval is part of this document. The code follows in a separate PR, which starts only after the
owner has reviewed and approved this plan. The **first real retrieval** from SEC EDGAR or Norges
Bank needs a further, separate owner approval.

Scope: SEC EDGAR (US fundamentals), Norges Bank (FX), filings.xbrl.org (EU/UK annual reports) and
official exchange calendars. **No price data from any source.** Context:
[`MARKET_DATA_IMPLEMENTATION_PLAN.md`](MARKET_DATA_IMPLEMENTATION_PLAN.md),
[`MARKET_DATA_COVERAGE_MATRIX.md`](MARKET_DATA_COVERAGE_MATRIX.md), [`DATA_MODEL.md`](DATA_MODEL.md).

## 1. Sources and their status

| Source | Data | Readiness (Phase 3A) | Target table | `data_source` value today |
| --- | --- | --- | --- | --- |
| Official exchange holiday and early-close notices | Trading days, session close times | Approved (manual entry of published facts) | `exchange_trading_days` | `manual` |
| Norges Bank exchange-rate API | Daily NOK rates | Approved (NLOD 2.0) | `fx_rates` | `fx_provider` |
| SEC EDGAR (`submissions`, `companyfacts`, `company_tickers`) | US filings, XBRL facts, filing dates, CIK identity | Approved (≤ 10 requests/s, declared User-Agent) | `instruments`, `instrument_listings`, `instrument_identifiers`, `fundamentals` | `sec_edgar` |
| filings.xbrl.org | ESEF/UKSEF annual reports (XBRL-JSON) | Approved ("no restrictions") | `fundamentals` | **none** (see §3) |

## 2. Architecture

Each source follows the provider-independent chain already described in Phase 3A:

```
Client (HTTP, rate limit, retries)  →  RawStore (unchanged payload + hash + fetched_at)
  →  Mapper (payload → normalized models in app/models/market.py, Pydantic-validated)
  →  Data-quality checks (app/services/data_quality.py; detect, never repair)
  →  Writer (service role; append-only inserts; corrections as revisions)
```

Planned modules in `apps/quant-api/app` (PR B; names provisional):

| Module | Purpose |
| --- | --- |
| `providers/http.py` | One HTTP client with per-source rate limiting, timeouts, retry with backoff on 429/5xx, User-Agent from settings |
| `providers/sec_edgar/` | Client, mapper (company facts → `FundamentalFact`, tickers → identity) |
| `providers/norges_bank/` | Client, mapper (SDMX-JSON → `FxRate`) |
| `providers/xbrl_filings/` | Client, mapper (XBRL-JSON → `FundamentalFact`) |
| `providers/calendars/` | Loader for versioned calendar files under `data/calendars/<MIC>/<year>.yaml`, each row with the URL of the official notice |
| `services/ingestion/` | Backfill and daily jobs; writes via the service role; records data-quality events |
| `models/market.py` | Extended normalized models: `TradingDay`, availability precision as a field on the model |

Analysis code never imports a provider (CLAUDE.md §7). Secrets: none needed. SEC requires only a
User-Agent with contact information, which comes from an environment variable and is never
committed.

### Backfill and daily collection are separate jobs

| | Backfill (one-time, per source) | Daily collection |
| --- | --- | --- |
| Calendars | Current and next year for every exchange in scope | Yearly update when exchanges publish next year's notices; ad-hoc changes as corrections |
| Norges Bank | Daily history from a chosen start date | One request per business day after Norges Bank's publication |
| SEC EDGAR | `companyfacts` per CIK in the US universe | `submissions` changes since the last run; new filings only |
| filings.xbrl.org | Filings index since ESEF start (about 2021) | New filings since the last run |
| Availability | `published_at` = filing acceptance time (SEC), publication time where stated; otherwise marked as reconstructed | Exact or first-observed time |

Each job is idempotent: running it twice adds no duplicate rows (unique keys and the revision
triggers already enforce this).

## 3. Constraints from the current schema (no migrations in Stage 1)

D-2 (additive migrations) is a separate PR after Stage 1, so Stage 1 works within the Phase 2
schema:

| Constraint | Consequence in Stage 1 |
| --- | --- |
| `data_source` allows only `fmp`, `eodhd`, `sec_edgar`, `fx_provider`, `manual`, `derived` | Norges Bank uses `fx_provider`, calendars use `manual`. **filings.xbrl.org has no valid value**: its adapter is built and tested, but writes nothing to the database until D-2 adds a value |
| No `raw_payloads` table | Raw payloads are kept as files outside the repository (path from settings), each with a SHA-256 hash and fetch time; referenced in `source_reference` |
| No availability-precision column | Precision is carried on the normalized model and in `source_reference`; persisted only after D-2 |
| `data_quality_events.kind` is a fixed list | Stage 1 uses existing kinds (`missing_date`, `gap`, `invalid_value`, `identity_conflict`, `correction`, `other`) |
| `exchanges` seed has 14 MICs | Calendars for other venues in scope (for example Lisbon, Dublin, Athens, Vienna, Warsaw) need new reference rows in `seed.sql`; reference data only, never market data |
| `fundamentals` needs an `instrument_id` | SEC identity (CIK, ticker, exchange) creates `instruments`, `instrument_listings` and `instrument_identifiers` rows first |

## 4. Dependencies

One new runtime dependency is expected: an HTTP client for the quant API (the project already uses
`httpx2` in tests). It will be pinned and recorded in `DECISION_LOG.md` with the reason. No other
new dependency is planned; a YAML parser is avoided if the calendar files can be JSON.

## 5. Tests (all with synthetic, recorded fixtures; no network)

| Area | Tests |
| --- | --- |
| Calendars | Early closes and DST: a 13:00 New York early close stored as 18:00Z; London and Oslo across the March and October clock changes; closed days have no close time; every loaded day for a year is present (no gaps) |
| Norges Bank | Mapper with hand-checked rates; `available_at >= observed_at`; weekends and holidays stay missing (never filled); a changed rate is stored as revision 2 |
| SEC EDGAR | Mapper for a synthetic `companyfacts` payload (`DEMO-A`, year 2000, round values); `published_at` from the filing acceptance time, never `period_end`; a restated value becomes a new row; rate limiter never exceeds 10 requests/s; User-Agent present on every request |
| filings.xbrl.org | Mapper with hand-checked values; no database write while no `data_source` value exists |
| Point in time | No row is returned by `fundamentals_as_of` or the FX lookup before its `published_at` / `available_at`; a helper refuses dates after `as_of_date` |
| Data quality | Every ingest writes `data_quality_events` for detected issues; nothing is repaired silently |
| Determinism | The same payload produces identical normalized output and identical row hashes |
| Safety | No test opens a network connection (enforced in `conftest.py`); fixtures are importable only from tests (ESLint/ruff rules unchanged) |
| Database | Writer tests on the local PostgreSQL and Supabase stacks in CI; UPDATE and DELETE on raw tables still blocked |

Commands: `uv run pytest`, `ruff`, `mypy --strict`, `pnpm check`, `bash scripts/test-migrations.sh`.

## 6. Risks

| Risk | Mitigation |
| --- | --- |
| XBRL tags differ between companies and years | Explicit tag map per metric; unmapped tags reported, not guessed |
| ESEF coverage gaps (Germany, Ireland, Switzerland) and annual-only data | Coverage reported per market; no interpolation of quarters |
| Calendar errors from manual entry | Each row cites the official notice URL; a second check against the exchange's published calendar before loading; corrections as revisions |
| Norges Bank publishes no weekend or holiday rates | Missing stays missing; conversions use only a rate for the same date (CLAUDE.md §6) and fail otherwise |
| SEC fair-access rules change | Limits in settings; the client backs off on 429 and stops on repeated errors |
| Filing acceptance time vs market availability | Treated as availability; after-close filings become usable the next session |
| Instrument identity (CIK ↔ listing) | `identity_conflict` events; no automatic merge |

## 7. Acceptance criteria for the Stage 1 code PR

1. Calendars for every exchange in scope for 2026 and 2027, with session close times including
   early closes, each row citing its official source.
2. Norges Bank, SEC EDGAR and filings.xbrl.org adapters implemented with recorded synthetic
   fixtures; filings.xbrl.org does not write to the database until D-2.
3. Backfill and daily jobs are separate, idempotent and configurable per source.
4. Every stored record has `source` and `fetched_at`; fundamentals have `published_at`; FX rates
   have `observed_at` and `available_at`.
5. Every ingest records `data_quality_events`; no value is filled, estimated or replaced with an
   artificial value (D-035).
6. No price data, no account, no API key, no migration, no provider contact.
7. No real retrieval runs in CI or in tests. The first real run against SEC EDGAR or Norges Bank
   happens only after a separate owner approval.
8. `pnpm check`, Python tests, `ruff`, `mypy --strict` and the database tests pass in CI.
