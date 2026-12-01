# Data source recommendation (Phase 3A, free sources only)

Status: **proposal for the owner's approval.** Nothing has been connected, downloaded or
implemented. The data budget is **0 NOK, permanently** (D-030): every source below is free, and
no paid source is recommended as a fallback or a future upgrade. Evidence:
[`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md). Tests:
[`DATA_PROVIDER_TEST_PLAN.md`](DATA_PROVIDER_TEST_PLAN.md).

## Summary

| Data type | Primary (free) | Secondary / control (free) | Status |
| --- | --- | --- | --- |
| Daily prices, US | **None approved.** Candidate: Massive Stocks Basic (free, personal use; no permanent storage after the licence ends) | EODHD Free (20 calls/day) as a permitted control sample; official exchange pages (manual) | **Conditional – not implementation-ready**: needs an owner-approved deletion mechanism first |
| Daily prices, Europe | **None found that is free and permitted** | Official exchange pages (manual sample) | **Unresolved (blocking)** |
| Potential price source | Yahoo Finance via yfinance | Stooq | **Technically evaluated – licence permission unresolved.** Not approved; no automated downloads, backfills or ingestion |
| Splits, dividends | Same as prices (unresolved) | Exchange notices, OAMs, company reports (manual) | Unresolved |
| US fundamentals | **SEC EDGAR** (companyfacts, submissions) | Company reports | Clean: official, free, documented limits, filing dates |
| European fundamentals | **ESEF/UKSEF annual reports** via filings.xbrl.org and the FCA NSM; announcement time from OAMs and exchange news | Company IR reports (manual) | Partial: annual only, incomplete coverage, no Swiss data, availability often reconstructed |
| FX to NOK | **Norges Bank** | ECB (after its terms are read) | Clean: NLOD 2.0, no authentication |
| Exchange calendars | Official exchange holiday and early-close notices | Open-source calendar library (after licence check) | Manual entry, small and yearly |
| Technical indicators | Computed internally from stored prices | — | No external source |
| Analyst estimates | not used | — | No free source with history |

## What is realistic with 0 NOK

1. **US fundamentals and FX are solid.** SEC EDGAR gives point-in-time US fundamentals with filing
   dates; Norges Bank gives official NOK rates with an open licence.
2. **European fundamentals are partial.** Structured data exists only for annual reports
   (ESEF/UKSEF), with gaps (Germany and Ireland missing from the free index, Switzerland outside
   ESEF). Quarterly and half-year reports are mostly PDF and are not used in Phase 3. True point in
   time is impossible for European history; AlphaDesk builds it forward from its first ingestion
   day.
3. **Daily prices are unresolved.** Each candidate was checked for four separate permissions
   (automated retrieval, permanent storage, private application, derived datasets). No free source
   grants all four for US **and** European daily OHLCV. Yahoo is technically the strongest
   candidate but its terms forbid automated collection without permission. Stooq's terms could not
   be read and it blocks automated access. Euronext's website terms prohibit robots (read as a summary only), and automated use of its delayed-data files is not approved for implementation (permission unresolved). Free API plans
   are either US-only (Massive, Tiingo), forbid permanent storage (Tiingo), leave storage unclear
   (Alpha Vantage, Twelve Data) or are far too small (EODHD Free: 20 calls/day, 1 year).
   Massive Stocks Basic is a candidate for **US** prices only: **Conditional – not
   implementation-ready**. Permanent storage after the free licence ends is not permitted, and the
   append-only Phase 2 tables need an owner-approved deletion mechanism before any integration.
   **For Europe, the price-data requirement remains unresolved.**
4. **Survivorship-free history before AlphaDesk's first snapshot is not available for free.**
   Backtests over earlier periods are labelled survivorship-biased.

## Price data: status and compliant paths

A market-by-market feasibility analysis (what a working daily universe needs, and which free,
permitted building blocks exist per market) is in
[`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md). Its result (revised
2026-12-01, final quality check): at 0 NOK only the **US** can be supported, and only as
**Conditional – not implementation-ready** (Massive Stocks Basic + SEC EDGAR; deletion mechanism
needed first). **No European market** has documented legal access for automated use. Conclusions for
the two EU-wide or multi-country sources (identical to the feasibility analysis):

- **EuroCTP: Blocked at 0 NOK until written clarification (not Permitted).** Display is free for retail investors (Market Data Policy of
  12 June 2026, section 3.1). Non-Display Use requires a paid EuroCTP Data Licence (section 3.2),
  with no waiver for retail investors, so automated use is **Prohibited at 0 NOK as written**.
  Whether MiFIR Article 27h gives retail investors a wider free right is an open question of
  interpretation (request R1).
- **Euronext: Not approved for implementation – permission unresolved.** Delayed data is free to view and to download manually (delayed-data
  terms 2019; no Display Data Fees for delayed display data in the fee schedule effective
  1 October 2026). Euronext says internal, non-commercial use of delayed data does "not usually"
  need a licensing agreement. Under the EMDA effective 1 October 2026, non-display use needs a
  licence and Non-Display Data Fees, and the delayed-data carve-out covers display only.
  Automated retrieval, permanent storage and automated non-display analysis are **Unknown**: no
  document read expressly permits or prohibits them for a private person. Free internal use is not
  treated as permission to automate (request R2).

The feasibility analysis keeps "free to
view", "free to download" and "free to use in automated analysis" apart. Draft permission requests:
[`DATA_PERMISSION_REQUESTS.md`](DATA_PERMISSION_REQUESTS.md).

No licence or legal risk has been accepted, by the owner or on the owner's behalf. Until a source
is permitted, the price adapter is designed but not built, nothing depends on it, and no automated
price download, backfill or ingestion runs.

Paths that stay within the rules (none chosen yet):

| Path | What it means | Limits |
| --- | --- | --- |
| Ask for written permission | Ask Yahoo, Stooq and the exchanges (Euronext/Oslo Børs, Nasdaq Nordic, LSE, Deutsche Börse, SIX) for permission for private, non-commercial, low-volume automated retrieval and storage; ask exchanges about their MiFIR free-of-charge delayed data | Answers may take time or be no; written permission must be on file before any automated use |
| Test Massive Stocks Basic for the US | Free account; verify history depth, delisted coverage, raw prices and corporate actions | US only; stored data (and price-recreating derived values) must be deleted within 30 days if the licence ends, which needs an owner-approved deletion mechanism (a new migration, not designed or built in Phase 3A) because Phase 2 raw tables block DELETE; no ML training on the data |
| EODHD Free as a control sample | 20 calls per day for spot checks under explicit private-storage terms | Far too small for production; must not lead to a paid upgrade |
| Manual browser downloads by the owner | Only where a site's terms allow it | Not daily at scale |

If none of these produces a permitted source for Europe, AlphaDesk cannot rank European
instruments on price-based modules, and that is reported rather than worked around.

## Provider-independent adapter architecture

Unchanged in principle from the first version, and respects the Phase 2 schema: everything ends up
in the existing tables (`daily_prices`, `corporate_actions`, `fundamentals`, `fx_rates`,
`exchange_trading_days`, `instrument_listings`, `instrument_identifiers`, `data_quality_events`).
The quant engine reads only those tables and the normalized models and never imports a provider
module (CLAUDE.md §7). AlphaDesk is **not** bound to Yahoo: a price source is one adapter among
several and can be replaced without touching the quant engine.

```
             ┌─────────────── source-specific ─────────────────┐   ┌──────── source-independent ──────────┐
 Source   ─▶ │ Client          RawStore          Mapper        │ ─▶│ Ingestion service  ─▶  Supabase       │ ─▶ Quant engine
 (free)      │ (limits,        (append-only      (pure: raw ──▶│   │ (calendar first,       (Phase 2       │    (reads normalized
             │  User-Agent)     raw payloads)     normalized)  │   │  revisions, DQ checks)  tables)       │     data only)
             └─────────────────────────────────────────────────┘   └───────────────────────────────────────┘
```

1. **Client** (`providers/<name>/client.py`): the only code that knows URLs and limits. Respects
   each source's published rate limit (SEC: ≤ 10 requests/s with an identifying User-Agent from
   server-side settings). Never retries around a block, a CAPTCHA or a robots rule; a block is
   reported as `DataUnavailableError` and a data-quality event. Returns a `RawPayload`: source,
   endpoint, parameters, HTTP status, body bytes, SHA-256, `fetched_at`.
2. **RawStore**: keeps every `RawPayload` unchanged and append-only, so any normalized row can be
   traced to the exact response and re-parsed after a mapper fix. Location: a private server-side
   store (proposed for Phase 3B, needs a migration for a `raw_payloads` metadata table and the
   owner's approval). Raw data never reaches the browser and is never redistributed.
3. **Mapper** (`providers/<name>/mapper.py`): pure, deterministic `RawPayload → normalized models`,
   unit-tested with synthetic fixtures. All source quirks live here: symbol suffixes (`.OL`, `.ST`,
   `.CO`, `.HE`, `.L`), GBX vs GBP, Yahoo's split-adjusted OHLC, XBRL concept names, SDMX unit
   multipliers.
4. **Normalized models** (`app/models/market.py`, extended in Phase 3B): every record carries
   `source`, `fetched_at`, `raw_payload_id`, `available_at` and its **availability precision**
   (below), the listing (MIC + source symbol → `instrument_listings.id`), `currency` and
   `quote_unit`, and the price basis (`raw` or `reconstructed_raw`).
5. **Ingestion services**: load the exchange calendar first (prices are rejected without it),
   then prices and actions; compare with the current row; unchanged → skip; changed → new revision
   with `correction_reason = 'source correction detected'` and `available_at = fetched_at`; run
   data-quality checks and write `data_quality_events`. Never update or delete.
6. **Source symbols**: `instrument_identifiers` with `id_type = 'provider'` and `provider = 'yahoo'`
   (or `'stooq'`, `'sec_cik'`). Changing source means adding a mapping, not changing identity.
7. **Source selection**: configuration per data type. Two sources can run side by side for
   reconciliation. Swapping a source = new client + mapper + symbol mappings.

### Handling split-adjusted history (only if a permitted source delivers it)

Some sources, Yahoo among them, do not deliver unadjusted historical OHLC. If such a source
becomes permitted, AlphaDesk would:
- store **forward** daily bars as fetched shortly after each close (no later split applied yet:
  raw by construction), `price_basis = raw`;
- for **history**, multiply the split-adjusted OHLC back by the cumulative split factor after each
  date, using the split list, and flag those rows `reconstructed_raw` (availability
  `reconstructed`). Test B7 must pass first;
- never store a source's adjusted close as a fact; AlphaDesk derives its own adjusted series from
  `corporate_actions` (Phase 2 design).

## Availability metadata

Every time-series row gets an availability precision. It records how `available_at` (or
`published_at`) was determined, so no date is ever presented as an exact time.

| Precision | Meaning | How `available_at` is set | Used as verified PIT? |
| --- | --- | --- | --- |
| `exact_timestamp` | Source states date and time (SEC acceptance time, OAM announcement time) | That time (SEC: next business day if after 17:30 ET) | Yes |
| `date_only` | Source states only a date | Not an invented time: the row becomes usable from the close of the first trading session **after** that date on the primary exchange (conservative, because a same-day release may have come after the close) | Yes, with a one-session delay |
| `first_observed` | No publication time; AlphaDesk saw it first at `fetched_at` | `fetched_at` | Yes (it was certainly known then) |
| `reconstructed` | Derived by a documented rule (statutory deadline, reverse split adjustment, backfill rule) | The rule's result | **No**: flagged, excluded from verified PIT backtests, reported separately |
| `unknown` | No reliable basis | Not usable for any point-in-time analysis | **No** |

Rules per data type:

| Data | Live ingestion | Historical backfill |
| --- | --- | --- |
| Daily price | `first_observed` (`fetched_at` ≥ session close, enforced by DB) | `reconstructed`: session close + measured delay (B9) |
| Price correction found on re-fetch | `first_observed` | — |
| Corporate action | announcement time if known (`exact_timestamp`/`date_only`), else `first_observed` | announcement date if known; otherwise the open of the ex-date session, `reconstructed` |
| US fundamental | SEC acceptance time, `exact_timestamp` | same |
| European fundamental | OAM announcement time if found; else `first_observed` | OAM time if found; else filing date (`date_only`) if the source gives one; else the statutory deadline (annual: period end + 4 months; half-year: + 3 months), `reconstructed` |
| FX rate (Norges Bank) | `first_observed` | `reconstructed`: published ~16:00 CET; rule time and margin set from test E2 |

**Storage:** the Phase 2 schema has no column for availability precision. Storing it needs a small
additive migration in Phase 3B (owner approval). Until then, no `date_only`, `reconstructed` or
`unknown` row is ingested, so nothing unflagged can look like verified PIT data.

## Data-quality flags for the Quant Engine and Screener

Flags are computed per instrument and date from stored data, never repaired silently. Detected
issues are written as `data_quality_events`; per-score flags need a Phase 3B/4 migration.

| Flag | Raised when |
| --- | --- |
| `price_storage_conditional` | Price rows come from a source whose storage permission ends with the account (e.g. Massive Basic) |
| `price_reconstructed_raw` | Raw history was derived from split-adjusted data |
| `price_gaps` | Missing sessions vs the calendar above a threshold |
| `price_stale` | No new bar for an open session |
| `corporate_actions_unverified` | Splits/dividends from one source only, or announcement date missing |
| `fundamentals_missing` | No usable fundamental data (e.g. Swiss companies, missing ESEF) |
| `fundamentals_annual_only` | Only annual data; age of the latest report shown |
| `fundamentals_availability_reconstructed` | Latest fundamentals use a reconstructed availability |
| `universe_survivorship_risk` | Date before AlphaDesk's first universe snapshot |
| `fx_missing` | No Norges Bank rate for the needed date and currency |
| `identity_unconfirmed` | Symbol-to-company mapping not confirmed (A3) |

Each instrument gets a data-quality tier from its flags: **A** (no material flags), **B** (usable,
flagged) or **C** (insufficient; not ranked). The screener shows the tier and flags next to every
candidate and by default ranks only tiers A and B. A tier-C instrument is never shown as a
candidate.

## Consequences for the scoring modules (Phase 4)

| Module | Data used | Consequence of free data |
| --- | --- | --- |
| Trend | Raw prices + AlphaDesk's own split-adjusted series | Blocked until a permitted price source exists for the market. Reconstructed history flagged |
| Momentum | Total-return series (prices + dividends) | Needs permitted dividend data; dividends must be checked against official sources (C2) |
| Relative Strength | Instrument vs benchmark | Benchmark computed internally from the stored universe (e.g. equal-weight per region), so no separate index source is needed. Third-party index levels would need the same four permissions |
| Fundamental Quality | US: EDGAR. Europe: annual ESEF/UKSEF | Missing data gives **no score** (`NULL` + reason), never a neutral or high value. Companies with full data are not compared with companies without data unflagged: the score carries its coverage (which metrics were available) and the screener shows it. European scores use annual data only and show the report's age |
| Volume | Daily volume | European volumes may be primary-exchange only (B8). Use volume relative to the same listing's own history, never absolute volumes across markets |
| Risk Quality | Prices (volatility, drawdown) | Same dependency on prices as Trend |
| Technical indicators | Computed internally | No external indicator source; inputs are stored prices only |

With the owner's fundamental weight (default 15 %, D-017), a missing Fundamental Quality score must
not be silently re-weighted away: the composite is either marked "without fundamentals" or not
computed. The exact rule is decided when the modules are specified (Phase 4).

## Cost and licence requirements (absolute)

- 0 NOK. No paid sources, paid APIs, subscriptions, data licences or trials that require payment.
- No hidden costs and no mandatory subscription for normal operation.
- No dependence on a paid provider for normal operation.
- Free access ≠ permission. Automated retrieval, permanent storage, use in a private application
  and derived datasets must each be allowed by the source's terms or by written permission.
  Otherwise the source is "licence permission unresolved" and is not used automatically.
- No legal or licence risk is accepted on the owner's behalf.
- Personal, non-commercial use only. AlphaDesk never shows source data, rankings or signals to
  anyone else.

## What stays unchanged

No change to the Phase 2 schema in this phase. Proposed additive Phase 3B migrations (each needs
approval): `raw_payloads` metadata table; an availability-precision column where it applies; new
values in the `data_source` domain (today only `fmp`, `eodhd`, `sec_edgar`, `fx_provider`,
`manual`, `derived`), for example `yahoo`, `norges_bank`, `ecb`, `esef`; per-score data-quality
flags. The `.env.example` entry for the FMP key and any other unused provider keys are reviewed in
Phase 3B (code/config change, not part of this documents-only phase).

## Decision requested

1. **Approve D-030** (0 NOK permanent, US + all Europe) as recorded in the decision log.
2. **Note that daily prices remain unresolved**, for Europe in particular, and choose which
   compliant paths to pursue (permission requests; Massive Basic test for the US; EODHD Free
   control sample; manual downloads).
3. **Approve Phase 3B part 1**: test execution for the clean free sources (SEC EDGAR, Norges Bank,
   filings.xbrl.org, manual calendar entry) per the test plan, and reading the remaining terms
   (ECB, FCA Acceptable Use Policy, OAMs, Twelve Data storage timeframes).
4. After the results: final source selection per data type (DECISION_LOG entry), then the
   ingestion implementation.

Nothing will be connected, downloaded or implemented before the owner approves.
