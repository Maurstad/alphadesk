# Market data implementation plan (Phase 3B)

Status: **plan only**, 2026-12-01. Approved as a planning approach by the owner on 2026-12-01.
Nothing in this document has been implemented. No code, migration, integration, account, API key,
download or provider contact is part of Phase 3B planning. Every stage below needs the owner's
explicit approval before it starts.

Related documents: [`MARKET_DATA_COVERAGE_MATRIX.md`](MARKET_DATA_COVERAGE_MATRIX.md) (readiness
per provider and market), [`MARKET_DATA_PHASE_3B_DECISIONS.md`](MARKET_DATA_PHASE_3B_DECISIONS.md)
(owner decisions needed), [`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md)
(licence evidence), [`DATA_MODEL.md`](DATA_MODEL.md) (schema).

## 1. Binding constraints

- **D-030:** data budget 0 NOK, permanently. No paid APIs, subscriptions, trials that need payment
  or paid fallbacks.
- **Scope:** the US and all of Europe. No market is removed or narrowed. Daily end-of-day data is a
  core product requirement.
- **Permission:** free access is not permission. Automated retrieval, permanent storage, private
  application use (including automated non-display analysis) and derived datasets are assessed
  separately for each source. No licence risk is accepted on the owner's behalf.
- **Access controls:** robots rules, authentication, CAPTCHA and rate limits are never bypassed.
- **Database:** the Phase 2 schema and its append-only rules stay as they are. Raw rows are never
  updated or deleted; corrections are new revisions. No deletion or retention change is
  introduced without the owner's explicit approval. The owner approved the design direction of a
  narrow, audited purge of licensed Massive data (D-039); its implementation needs a separate
  approval and new migrations.

## 2. What was inspected

- `main` after the merge of PR #3 (merge commit `ee49904`, 2026-12-01).
- Phase 3A documents: `FREE_MARKET_DATA_FEASIBILITY.md`, `DATA_PROVIDER_EVALUATION.md`,
  `DATA_PROVIDER_RECOMMENDATION.md`, `DATA_PROVIDER_TEST_PLAN.md`, `DATA_PERMISSION_REQUESTS.md`.
- `ARCHITECTURE.md`, `DATA_MODEL.md`, `QUANT_MODELS.md`, `DECISION_LOG.md` (D-026 to D-030),
  `DEVELOPMENT_ROADMAP.md`.
- Migrations 0008–0018: instrument identity, append-only `daily_prices` with revisions,
  `corporate_actions`, `exchange_trading_days` with `session_close_at` (D-028), adjusted series
  with knowledge cutoff, `fx_rates`, point-in-time fundamentals, `technical_indicators` with
  `missing_reason`, `stock_scores` (weights must cover all six modules), `data_quality_events`
  with a fixed list of kinds.

## 3. Two tracks: historical backfill and daily collection

Every price source and market is planned on two separate tracks.

| | Historical backfill | Daily collection |
| --- | --- | --- |
| What | One-time retrieval of past daily bars, stored permanently | One retrieval per trading day after the session close |
| Purpose | Gives indicators and scores their lookback from the start | Keeps history current |
| Rights needed | Automated retrieval (or a permitted manual bulk file), permanent storage, non-display analysis, derived data | The same four rights, plus a stable daily channel |
| Availability marking | Rows get availability precision `reconstructed` (or `date_only`), because the original publication moment is not known | `exact_timestamp` or `first_observed` |
| Look-ahead rule | Backfilled rows may be used for analysis dates after AlphaDesk stored them; for earlier analysis dates they are allowed only with the `reconstructed` flag and backtests label them | Normal point-in-time rules |

**No fixed 12-month wait.** A waiting period applies only to markets with no lawful backfill, and
only to the modules whose lookback is longer than the history collected so far. Wherever lawful
historical data exists, it is used from the start.

## 4. Lawful historical data at 0 NOK

| Market | Backfill source | Depth | Status | Note |
| --- | --- | --- | --- | --- |
| United States | Massive Stocks Basic | 2 years | **Conditional** | Covers lookbacks up to 252 sessions. Stored data must be deleted within 30 days if the licence ends (purge design D-039, not implemented) |
| United States | SEC EDGAR | Full filing history | **Approved** | Fundamentals only |
| All markets | EODHD Free | 1 year | **Conditional** (permission unresolved for the free plan) | 20 calls/day; at most a verification sample, and only after the free-plan terms are confirmed |
| Euronext markets | Delayed-data files | None (kept about 24 hours) | — | Historical end-of-day products are paid, so excluded |
| EU-wide | EuroCTP historical files | — | **Blocked** (paid) | €204 per day |
| UK, Germany, Nordics | Exchange delayed data | None free found | — | Written question added to R3–R5 |
| Switzerland | SIX closing-price files | Unknown | Insufficient information | R6 |
| US and Europe | Yahoo, Stooq | Long | **Blocked / Insufficient information** | Only a written yes (R10, R11) opens them, for backfill or daily |
| EU/UK fundamentals | filings.xbrl.org | Since about 2021 | **Approved** | Annual reports only |
| FX | Norges Bank | Long | **Approved** | |

Planned change to the request drafts: R2–R6, R10 and R11 get one extra question asking whether a
private person may retrieve and store historical daily data once, free of charge. The drafts are
still not sent; the owner decides whether to include the question (decision A-2) and whether to
send any request (decision A-1).

**Honest result:** at 0 NOK today, lawful price backfill exists only for the US, and only
conditionally. For Europe, backfill depends entirely on written answers. If none arrives, European
history starts on the first permitted collection day.

## 5. History status and shorter-history scoring

### Minimum history per indicator (provisional; models are defined in Phase 4)

| Lookback class | Trading sessions needed | Examples |
| --- | --- | --- |
| Short | about 20–60 | RSI(14), ATR(14), 20- and 50-day moving averages, volume vs 20-day average, 20/60-day volatility |
| Medium | about 63–126 | 3- and 6-month momentum, 3- and 6-month relative strength |
| Long | about 252 | 200-day moving average, 12-1 month momentum, 1-year maximum drawdown, 52-week high distance |
| Independent of price history | — | Fundamental quality (SEC EDGAR, ESEF annual reports), sector and size from reference data |

The exact lookbacks are set per module in `QUANT_MODELS.md` in Phase 4, each with a model version.

### History status per instrument and date

| Status | Meaning |
| --- | --- |
| **Full** | Enough current, permitted history for every price-based module |
| **Partial** | Enough for some modules (for example short and medium, not long) |
| **Insufficient** | Not enough for any price-based module |
| **No data** | The market has no permitted price source |

Rules (proposed; decision C-1):

- A module without enough history returns no value: shown as "—" with a reason (for example
  `insufficient_history`), stored in `technical_indicators.missing_reason`. Never 0, never an
  estimate, never a fill.
- An instrument with missing modules never receives a full composite score. How the composite
  handles missing modules (for example "not scored" or a clearly labelled partial score) is a
  Phase 4 model decision (C-2), documented with its own model version. Today `stock_scores` requires
  weights for all six modules, so a partial score would need a model rule and possibly an
  additive migration, approved separately.
- History status and data-quality tier are shown next to every score and in the screener.
- Backfilled history marked `reconstructed` is labelled in backtests.

## 6. Technically realistic route to daily EOD coverage

| Layer | US | Europe |
| --- | --- | --- |
| Calendars | Official exchange notices, manual, loaded first (D-028) | Same |
| FX | Norges Bank | Norges Bank |
| Universe and liquidity | SEC lists and Massive reference data | ESMA FITRS (after R8); FCA only with consent (R9) |
| Fundamentals | SEC EDGAR | filings.xbrl.org (annual, partial) |
| Price backfill | Massive, 2 years (Conditional) | Only if R2–R6, R10 or R11 is answered yes |
| Daily prices | Massive (Conditional) | Exchange delayed files aggregated to daily bars, venue by venue, only after written permission |
| Corporate actions | Massive (Conditional) | Issuer and exchange notices, manual |

**Is full US and Europe daily coverage achievable at 0 NOK?** Not today. The US is achievable
once the free-plan terms are confirmed (R7), the purge mechanism (designed, D-039) is implemented
and tested, and the owner approves a free Massive account and the first retrieval. Europe is
technically achievable from exchange delayed-data files, but legally open for every venue. It
depends on written permission, and some venues (Nasdaq Nordic, EuroCTP) are blocked at 0 NOK
under their current terms. Coverage will be reported per market and never presented as complete.

## 7. Staged implementation proposal (not implemented)

Each stage needs the owner's approval before it starts, ships with tests (CLAUDE.md §5) and ends
with `pnpm check` and the database tests passing.

### Stage 0: permissions and owner decisions (no code)

- Owner decides whether to send requests R1–R11 personally (A-1) and whether they include the
  backfill question (A-2).
- Owner decides decisions B-1, B-2, C-1, C-2 and D-1 to D-3 (see the decisions document).
  Decided on 2026-12-01: A-1, A-2, C-1, D-1 and D-3 (D-033 to D-037), B-1 and B-2 (D-038,
  D-039). Open: C-2 and D-2.
- **Acceptance:** each reply recorded in the feasibility analysis with date and summary; every
  source's readiness class updated only on a clear written answer.

### Stage 1: approved non-price sources (only after decision D-1)

Calendars (manual, from official notices), Norges Bank FX, SEC EDGAR fundamentals,
filings.xbrl.org annual reports.

- **Acceptance:** calendars cover every exchange in scope for the current and next year with
  session close times, including early closes; FX rates stored with `available_at`; fundamentals
  stored with `published_at` and restatements as revisions; every record has `source` and
  `fetched_at`; `data_quality_events` written on every ingest.
- **Tests:** recorded synthetic fixtures only (`DEMO-A`, year 2000); mapper tests with hand-checked
  values; point-in-time tests proving no record is used before its `available_at`; rate-limit
  test for SEC (≤ 10 requests/s, User-Agent set); calendar tests for early closes and DST.

### Stage 2: additive schema support (migrations; only after decision D-2)

`raw_payloads`, availability precision (`exact_timestamp`, `date_only`, `first_observed`,
`reconstructed`, `unknown`), new `data_source` values, new data-quality kinds (for example
`insufficient_history`, `aggregated_from_trades`), history status storage.

- **Acceptance:** new versioned migrations only; existing migrations untouched; append-only rules
  unchanged; RLS on every new table; `DATA_MODEL.md` updated.
- **Tests:** migration tests on plain PostgreSQL and local Supabase; RLS tests in `99_rls.sql`;
  UPDATE and DELETE still blocked on raw tables.

### Stage 3: US prices via Massive (D-038, D-039; each step needs its own approval)

Massive Stocks Basic is the prioritised US source (D-038) but stays Conditional. The purge
mechanism comes **before** any Massive integration. Design, implementation, testing and real data
retrieval are separate steps:

| Step | What | Status | Gate |
| --- | --- | --- | --- |
| 3a Purge design | [`LICENSED_DATA_PURGE_DESIGN.md`](LICENSED_DATA_PURGE_DESIGN.md): dependency map, provenance, preview, confirmation, audit, backups | Documented (D-039) | Owner reviews the design |
| 3b Purge implementation | New migrations (Massive `data_source` value, provenance, purge tables and functions); no Massive data | Not started | Owner approves the implementation PR |
| 3c Purge testing | End-to-end purge on synthetic data, on local PostgreSQL and the local Supabase stack in CI | Not started | Tests pass; owner approves |
| 3d Licence clarification | Free-plan confirmation of automated retrieval, permanent storage, private use and automated analysis (R7, sent by the owner) | Open | Written answer recorded |
| 3e Massive integration | Client, mapper, writer with provenance; synthetic fixtures only; no account | Not started | 3a–3d done; owner approves |
| 3f First real retrieval | Owner creates the free account; backfill and daily collection approved separately | Not started | Separate owner approval per track |

Backfill (up to 2 years if the free plan still offers it) and daily collection stay separate
tracks with separate approvals. Planned content of 3e and 3f: as-printed daily bars; corporate
actions; universe snapshots from the first day.

- **Acceptance (3e/3f):** rate limits respected with a client-side limiter; raw bars stored as
  delivered with `source` and provenance; adjusted series derived only from `corporate_actions`;
  prices rejected without an open session (D-028); the purge mechanism verified on the stored
  data; coverage report for the US universe (usable / limited / insufficient).
- **Tests:** fixtures recorded from synthetic payloads; adapter tests for splits and missing days;
  test that no request exceeds 5 per minute; test that delisted instruments stay in the universe;
  determinism test for adjusted series; every derived row written with `input_sources`.

### Stage 4: European prices, venue by venue (only after written permission)

Daily collection of delayed-data files for each venue with a written yes, aggregated to daily
OHLCV; backfill only where a written answer permits it.

- **Acceptance:** each venue enabled by configuration only after its permission is recorded;
  aggregation from trades documented and deterministic; official closing prices compared where
  permitted; per-venue coverage and history status reported.
- **Tests:** aggregation tests with hand-checked OHLCV from synthetic trades; auction-close
  handling; missing-file and late-file handling; no request sent for a venue without recorded
  permission.

### Stage 5: universe, liquidity and coverage reporting

ESMA FITRS (after R8) for EU turnover and liquidity; USD thresholds with same-date FX; universe
snapshots per date; coverage report per market in the UI.

- **Acceptance:** every market in scope listed with status Covered / Partial / No data; no market
  hidden; history status shown per instrument.
- **Tests:** universe filter tests with hand-checked thresholds; same-date FX test; survivorship
  test (delisted instruments kept).

## 8. Coverage gaps and data-quality risks

See the risk table in [`MARKET_DATA_COVERAGE_MATRIX.md`](MARKET_DATA_COVERAGE_MATRIX.md). The main
gaps today:

- No approved daily price source for any market.
- No lawful free price backfill for any European market.
- Nasdaq Nordic and EuroCTP blocked at 0 NOK under their current terms.
- No free European corporate-action feed.
- No free survivorship-free history before AlphaDesk's first universe snapshot.
- Remaining European venues researched as documentation (D-037, [`EUROPEAN_VENUES_RESEARCH.md`](EUROPEAN_VENUES_RESEARCH.md)): none is Approved.

## 9. Out of scope for Phase 3B planning

Code, migrations, integrations, accounts, API keys, downloads, provider contact, deployment and
any deletion or retention change (the purge design in
[`LICENSED_DATA_PURGE_DESIGN.md`](LICENSED_DATA_PURGE_DESIGN.md) is a plan, not a change). Scoring
models belong to Phase 4.
