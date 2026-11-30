# Data provider recommendation (Phase 3A)

Status: **proposal for the owner's approval.** No provider has been selected or paid for. The
recommendation is conditional: it becomes a selection only after the blocking checks in
[`DATA_PROVIDER_TEST_PLAN.md`](DATA_PROVIDER_TEST_PLAN.md) pass. Evidence and sources:
[`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md).

## Summary

| Data type | Recommended source | Fallback | Why |
| --- | --- | --- | --- |
| Daily prices (raw), US + Europe | **EODHD** | FMP Ultimate | One plan covers all ~70 exchanges; raw OHLC documented; GBX documented |
| Splits, dividends | **EODHD** | FMP | Raw amounts and declaration dates (where available) |
| Delisted securities | **EODHD** (per exchange) | Sharadar for US cross-check | FMP's delisted endpoint is US-only |
| Exchange calendars and session close | **EODHD** trading hours API (All-in-One) | exchange holiday notices | Required before prices (D-028) |
| US fundamentals (point in time) | **SEC EDGAR** (free, official) | EODHD `filing_date` | Only source checked with real filing times and per-filing values |
| European fundamentals | **EODHD** with reconstructed availability (see below) | FMP Ultimate | No affordable source offers true PIT for Europe |
| FX to NOK | **Norges Bank** (free, official) | ECB reference rates; EODHD FOREX for cross-check | Official mid-rates with a known publication time |
| Analyst estimates | not now | EODHD `Earnings.Trend` snapshots later | No model uses them; no provider has historical snapshots |

Recommended plan: **EODHD All-in-One**, USD 99.99 per month (USD 999.90 per year) after a
one-month paid test. All-in-One rather than EOD + Fundamentals (USD 79.98) because only All-in-One
(or EOD+Intraday) includes the trading hours and holidays API that the database now requires.

## Why EODHD over FMP (evidence)

| Point | EODHD | FMP | Source |
| --- | --- | --- | --- |
| Nordic and continental Europe | all paid plans | only Ultimate (USD 139), markets not listed | FMP pricing-md; EODHD pricing |
| Delisted outside the US | yes, per exchange (EOD; other data after 2018) | delisted endpoint "only available for US-based companies" | FMP delisted docs; EODHD delisted docs |
| International filing dates | `filing_date` per period (plausibility to test) | "filing dates are mapped to the report date" (not a publication time) | FMP FAQ; EODHD fundamentals docs |
| Storing data privately | allowed: "store, manipulate, and analyze the data for private, non-commercial purposes" | data-use policy as read prohibits storing/caching data to accumulate it (needs written clarification) | EODHD terms; FMP terms |
| GBX | documented (prices pence, fundamentals GBX, dividends GBP) | only mentioned for peer market caps | EODHD splits/dividends docs; FMP changelog |
| Cost for full coverage | USD 99.99 / month | USD 139 / month | pricing pages |

## Known weaknesses of the recommendation (not hidden)

1. **EODHD keeps only the current version of data.** Corrections overwrite records and change
   timestamps are not stored, and `adjusted_close` is recomputed when new actions arrive.
   Mitigation: AlphaDesk stores every raw response and detects differences on re-fetch, creating
   Phase 2 revisions (`supersedes_id`, `correction_reason`, `available_at = fetched_at`). From the
   first ingestion day AlphaDesk therefore builds its own point-in-time history.
2. **No true PIT fundamentals for Europe** from any affordable provider. Historical European
   fundamentals before ingestion starts are *reconstructed*, not point in time. Mitigation: a strict,
   documented availability rule (below) and a flag on every such row, so backtests can exclude or
   stress-test them. The truly PIT alternative (LSEG) is institutional and unpriced.
3. **Data is aggregated (VWAP from 100+ sources), not exchange feeds.** Mitigation: check B6
   compares closes with official exchange closes.
4. **Thin corporate-action dates outside the US/Canada.** Declaration dates may be missing; then
   `corporate_actions.available_at` uses a conservative rule (below).
5. **No SLA on personal plans**, payments non-refundable. Mitigation: monthly billing during the
   test; an annual plan only after the test passes.
6. **Licence**: personal use only. AlphaDesk may not show data, rankings or signals to anyone else.
   This matches the existing non-goal, but must stay true.

## Provider-independent adapter architecture

Respects the Phase 2 schema: everything ends up in the existing tables (`daily_prices`,
`corporate_actions`, `fundamentals`, `fx_rates`, `exchange_trading_days`, `instrument_listings`,
`instrument_identifiers`, `data_quality_events`). The quant engine reads only those tables and the
normalized models; it never imports a provider module (already a rule in CLAUDE.md §7).

```
             ┌─────────────── provider-specific ───────────────┐   ┌──────── provider-independent ────────┐
 Provider ─▶ │ Client          RawStore          Mapper        │ ─▶│ Ingestion service  ─▶  Supabase       │ ─▶ Quant engine
 HTTP API    │ (auth, rate     (append-only      (pure: raw ──▶│   │ (calendar first,       (Phase 2       │    (reads normalized
             │  limit, retry)   raw payloads)     normalized)  │   │  revisions, DQ checks)  tables)       │     data only)
             └─────────────────────────────────────────────────┘   └───────────────────────────────────────┘
```

### Layers

1. **Client** (`providers/<name>/client.py`): the only code that knows URLs, keys and limits.
   Keys from server-side settings (`QUANT_API_EODHD_API_KEY`, never in the web app). Handles 429 and
   retries with backoff. Returns a `RawPayload`: provider, endpoint, parameters (key removed), HTTP
   status, body bytes, SHA-256, `fetched_at`.
2. **RawStore**: keeps every `RawPayload` unchanged and append-only, so any normalized row can be
   traced to the exact response and re-parsed if a mapper bug is found. Proposed for Phase 3B: a
   private storage location (Supabase Storage bucket without public access, or a server-side
   directory) for bodies plus a metadata table `raw_payloads` (requires a new migration and the
   owner's approval). Raw data never reaches the browser.
3. **Mapper** (`providers/<name>/mapper.py`): pure, deterministic function `RawPayload → list of
   normalized models`, unit-tested with recorded synthetic fixtures. All provider quirks live here:
   symbol formats (`VOD.LSE`), GBX vs GBP, which columns are adjusted, field names, date formats.
4. **Normalized models** (`app/models/market.py`, extended in Phase 3B): every record carries
   - `source` and `fetched_at` (already present in `Provenance`), plus `raw_payload_id`;
   - `available_at` and how it was determined (`availability_basis`, see below);
   - the listing: MIC + provider symbol, resolved to `instrument_listings.id`;
   - `currency` and `quote_unit` (GBX ≠ GBP);
   - `price_basis` = `raw` for stored prices (provider-adjusted values only for reconciliation);
   - for corporate actions: ex-date, ratio/amount unadjusted, declaration date if any.
5. **Ingestion services** (provider-independent): load the exchange calendar first (prices are
   rejected without it), then prices and actions; compare with the current DB row; unchanged → skip;
   changed → insert a new revision with `correction_reason = 'provider correction detected'` and
   `available_at = fetched_at`; run data-quality checks and write `data_quality_events`. Never update
   or delete (the database enforces this).
6. **Provider symbols**: stored as `instrument_identifiers` with `id_type = 'provider'` and
   `provider = 'eodhd'` (already supported by Phase 2), so switching provider means adding a second
   mapping, not changing instrument identity.
7. **Provider selection**: configuration per data type (prices, corporate actions, fundamentals, FX,
   calendars). Swapping a provider = new client + mapper + symbol mappings; the ingestion services,
   database and quant engine stay unchanged. Two providers can run side by side for reconciliation.

### Availability rules (`available_at`)

| Data | Live ingestion | Historical backfill |
| --- | --- | --- |
| Daily price | `fetched_at` (≥ session close, enforced by DB) | `session_close_at` + measured provider delay (test B8), documented as `availability_basis = 'backfill_rule'` |
| Price correction found on re-fetch | `fetched_at` | — |
| Corporate action | declaration date at session close if present, else `fetched_at` | declaration date if present; otherwise the open of the ex-date session (the latest moment the action was certainly public), flagged `reconstructed` |
| US fundamental | EDGAR acceptance time | EDGAR acceptance time |
| European fundamental | `fetched_at` of first sighting | provider `filing_date` if plausible (after period end, before first sighting); else the statutory deadline (annual: period end + 4 months; half-year: + 3 months), flagged `reconstructed` |
| FX rate | Norges Bank publication (~16:00 CET) of that day | same rule from the series history |

Rows using a reconstructed rule are flagged so backtests can report their share and run with or
without them. Storing that flag on `fundamentals`/`corporate_actions` needs a small additive
migration in Phase 3B (owner approval required).

### What stays unchanged

No change to Phase 2 tables is needed to start. Additive Phase 3B migrations proposed (each needs
approval): `raw_payloads` metadata table, and an `availability_basis` column where backfill rules
apply. The quant engine, scoring interfaces and web app are unaffected.

## Decision requested

1. **Approve Phase 3B: provider test execution** as described in the test plan: free sources
   (SEC EDGAR, Norges Bank, ECB) and the EODHD free key first, then **one paid month of EODHD
   All-in-One (USD 99.99, non-refundable)**.
2. **Optional**: ask FMP in writing whether private permanent storage is allowed under personal
   plans. Without a clear yes, FMP stays excluded.
3. After the test results: final provider selection (DECISION_LOG entry), then the ingestion
   implementation.

Nothing will be purchased, connected or implemented before the owner approves.
