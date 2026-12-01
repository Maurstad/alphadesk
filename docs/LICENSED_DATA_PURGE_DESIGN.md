# Licensed data purge: design (Massive)

Status: **design only**, 2026-12-01 (D-039). Nothing here is implemented. No code, migration,
account, API key or data retrieval is part of this document. The current schema (migrations
0001–0018) **does not support** this deletion: raw and derived tables block UPDATE and DELETE.
Implementation needs a separate PR with new, versioned migrations and the owner's approval;
existing migrations are never edited.

Context: [`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md) (Massive terms),
[`MARKET_DATA_IMPLEMENTATION_PLAN.md`](MARKET_DATA_IMPLEMENTATION_PLAN.md) (stage order),
[`DATA_MODEL.md`](DATA_MODEL.md) (current schema).

## 1. Why a purge is needed

Massive's terms (Phase 3A, documented) say that when the licence ends "you must stop using it and
delete it promptly, and in any event within thirty (30) days", including "downloaded files, stored
copies and caches". Unused automatic backups may be kept up to 90 days. Data "derived from" the
Information that can recalculate it or "create a substitute" remains Information. Results that "do
not contain the Information and cannot reasonably be used to recreate it or as a substitute for
it" may be kept.

AlphaDesk's tables are append-only. The goal is to meet the deletion clause **without** weakening
append-only rules for any other data: only rows that came from, or can recreate, licensed Massive
data can ever be deleted, only through one audited server-side path, and never by UPDATE.

What may be kept after a licence ends (in particular scores and signals) is a licence question
(request R7, point b). Until a written answer exists, the design treats it conservatively (§3).

## 2. What Massive data can reach

Not only `daily_prices`. The table below follows every foreign key and every computation path in
the current schema (migrations 0001–0018) from a Massive record to the rows that depend on it.

| Table or store | How Massive data gets there | Recreates or substitutes prices? | Class |
| --- | --- | --- | --- |
| `daily_prices` (`source` = Massive) | Raw daily bars | Yes (it is the Information) | A: raw |
| `corporate_actions` (`source` = Massive) | Splits and dividends from Massive reference endpoints, if used | It is the Information | A: raw |
| `instrument_identifiers` (`source` or `provider` = Massive) | Massive tickers and reference identifiers | It is the Information | A: raw |
| `instruments`, `instrument_listings` | Must **not** be created from Massive (rule below); identity comes from SEC EDGAR or manual entry | — | D: independent |
| `market_index_levels` | Not planned from Massive (indices are outside Stocks Basic) | — | Not in scope; a test refuses Massive rows |
| Raw payload files (RawStore, outside the repository) | Unchanged API responses | Yes | A: raw |
| Local caches, temporary files, exports | Any file written by the client or jobs | Yes | A: raw |
| `adjusted_prices` | FK `daily_price_id` → `daily_prices` | Yes (price-like) | B: recreating |
| `price_adjustment_series`, `price_adjustment_series_actions` | Series built on Massive bars and Massive corporate actions | Yes (with `adjusted_prices`) | B: recreating |
| `technical_indicators` | Computed from Massive prices (moving averages, ATR, returns) | Many can recreate prices; treated as recreating | B: recreating |
| `universe_snapshots` | `avg_daily_value_usd` and `market_cap_usd` use Massive close and volume | Partly (value and size series) | B: recreating |
| `universe_snapshot_fx_rates` | FK `on delete cascade` from `universe_snapshots` | No (FX is Norges Bank) | Follows its parent |
| `market_regimes.metrics` | Breadth or index-like metrics computed from Massive prices | Can be a derived index (needs a separate licence anyway) | B: recreating |
| `stock_scores` | Trend, momentum, relative strength, volume and risk modules use prices | Unknown until R7 (b) | C: undecided |
| `trade_signals` | `conditions` may hold entry, stop and price levels | Price levels: yes; labels only: unknown | B if price levels, else C |
| `trades.trade_signal_id` | FK `on delete set null` to `trade_signals` | No: trades are the owner's own entries | D: the trade stays; only the link is cleared |
| `backtest_runs.results` (user-owned) | Equity curves and per-trade prices from Massive bars | Yes if prices or curves are stored | B: recreating |
| `risk_snapshots` (user-owned) | `equity_base`, `invested_base`, `exposures` valued with Massive closes | Valuations per position can recreate prices | B: recreating |
| `data_quality_events` (`source` = Massive, or `record_table`/`record_id` pointing at a purged row) | Issues found during ingest; `details` and `message` may quote values | Yes if values are quoted | A for `details` with values |
| `raw_data_revisions` (view) | Reads `daily_prices` and `corporate_actions` | Follows the tables | Disappears with the rows |
| `fx_rates`, `fx_conversions` | Norges Bank only | No | D: independent |
| `fundamentals`, `fundamental_estimates` | SEC EDGAR, filings.xbrl.org | No | D: independent |
| `positions`, `trades`, `portfolios`, `watchlist_items`, `user_settings` | Owner's own entries (prices typed by the owner) | No | D: independent |
| `exchange_trading_days`, `exchanges`, `model_versions`, `analysis_runs` | Reference data and run metadata | No | D: independent |
| Supabase backups and point-in-time recovery | Copies of all of the above | Yes | Backup rule (§7) |
| Logs (API, jobs, CI) | Must never contain payload values | — | Rule: values are never logged (tested) |

Classes:

- **A, raw licensed data:** always purged.
- **B, derived data that can recreate or substitute prices:** always purged.
- **C, derived data whose status depends on R7:** purged by default. Kept only for an output type
  that the owner has classified as non-recreating, on the basis of a written answer from Massive,
  recorded in `DECISION_LOG.md`.
- **D, independent data:** never touched by a purge.

Rules that keep the map small and testable:

1. Identity rows (`instruments`, `instrument_listings`) are never created with Massive as their
   source. Massive contributes only `instrument_identifiers` rows. Otherwise a purge would have to
   delete instruments that SEC fundamentals, trades and positions reference.
2. A revision chain stays within one source: a row from another source never supersedes a Massive
   row, and the reverse. The preview reports any violation as a blocker.
3. Derived rows record which sources they were computed from (§4), so the purge never has to guess.
4. Owner-entered values (positions, trades, notes) are never derived from Massive automatically.

## 3. Planned schema support (future migrations, not implemented)

All changes are additive and arrive in new, versioned migrations after the owner approves the
implementation PR. Nothing below exists today.

| Change | Purpose |
| --- | --- |
| New `data_source` value for Massive | The current domain (`fmp`, `eodhd`, `sec_edgar`, `fx_provider`, `manual`, `derived`) has no Massive value, so no Massive row can be stored today |
| `input_sources data_source[] not null` on derived tables (`adjusted_prices` via its series, `price_adjustment_series`, `technical_indicators`, `universe_snapshots`, `market_regimes`, `stock_scores`, `trade_signals`, `backtest_runs`, `risk_snapshots`) | Provenance per row; an insert trigger refuses an empty array for new rows, so a writer must declare its inputs |
| `data_licences` (source, plan, status `active` / `ending` / `ended`, `ended_at`, `purge_deadline` = `ended_at` + 30 days, `backup_expiry` = `ended_at` + 90 days) | Records licence state; a licence that is not `active` stops all new writes from that source |
| `purge_requests` (id, source, reason, status, scope hash, counts per table, requested_at, previewed_at, approved_at, approved_by, executed_at, verified_at, backup_expiry) | One row per purge; statuses `previewed` → `approved` → `executing` → `executed` → `verified` → `backups_expired`, or `cancelled` / `failed` |
| `purge_audit` (purge_request_id, table or store, class, rows or files deleted, date range, distinct instrument count, executed_at) | Audit without data: counts, date ranges and internal ids of runs only, never values, tickers or payloads |
| Changed `forbid_mutation` / `forbid_mutation_except_supersede` (a new `create or replace` in a new migration) | DELETE allowed only while a purge request is `executing` and only for rows whose `source` (or `input_sources`) contains that request's source; UPDATE stays forbidden everywhere |
| `purge_preview(source)`, `execute_purge(request_id)`, `verify_purge(request_id)` | SECURITY DEFINER functions with a fixed `search_path`, owned by a dedicated role; EXECUTE granted only to `service_role`, revoked from `public`, `anon` and `authenticated` |

RLS: `data_licences`, `purge_requests` and `purge_audit` get RLS like every table. `authenticated`
may read `purge_requests` and `purge_audit` (so the owner can see what happened); no client role
may write them. No general DELETE grant is added to any role, and RLS on existing tables is not
changed.

## 4. Provenance

- Raw rows carry `source` (already true for `daily_prices`, `corporate_actions`,
  `instrument_identifiers`).
- Derived rows carry `input_sources` (new). A score computed from Massive prices and SEC
  fundamentals has `{massive, sec_edgar}`; the purge deletes it because Massive is in the set.
- Raw payload files live under one directory per source (`<raw_store>/<source>/...`), each with a
  SHA-256 hash and `fetched_at`, so the purge deletes one directory tree and records the file count.
- Caches and temporary files are written only under the same per-source directory.

## 5. Purge procedure

1. **Trigger.** Licence end notice, a plan change, a terms change, or an owner decision. The
   server records it in `data_licences` (status `ending` or `ended`, with `purge_deadline`). New
   writes from that source stop at once. The target is to finish within 7 days, well inside the
   30-day limit.
2. **Preview.** `purge_preview(source)` counts, per table and class, the rows that would be
   deleted, the raw files and cache files, the user-owned rows affected (`backtest_runs`,
   `risk_snapshots`, the `trades.trade_signal_id` links that will be cleared) and any blockers
   (cross-source revision chains, rows without provenance). It stores counts and a scope hash in
   `purge_requests`. No data is copied.
3. **Confirmation.** The owner reviews the preview and confirms explicitly. The confirmation names
   the request id and the scope hash; the server records `approved_by` and `approved_at`. A preview
   older than 24 hours, or a scope that changed since the preview, must be previewed again.
4. **Execution.** `execute_purge(request_id)` sets the request to `executing` and deletes in one
   transaction, children before parents:
   1. `trades.trade_signal_id` cleared by its existing `on delete set null` (the trade stays)
   2. `trade_signals`
   3. `stock_scores` (class B or C, per §2)
   4. `technical_indicators`
   5. `universe_snapshots` (with `universe_snapshot_fx_rates` by its existing cascade)
   6. `market_regimes`
   7. `adjusted_prices`, then `price_adjustment_series_actions`, then `price_adjustment_series`
   8. `backtest_runs` and `risk_snapshots` whose `input_sources` contain the source (owner's rows;
      shown in the preview; configuration hashes kept in the audit so they can be re-run later
      without Massive)
   9. `data_quality_events` for the source or pointing at purged rows
   10. `daily_prices` and `corporate_actions` for the source (whole revision chains in one
       statement, so the self-references in `supersedes_id` resolve)
   11. `instrument_identifiers` for the source

   If any step fails, the transaction rolls back, the request becomes `failed` and nothing is
   half-deleted. After the transaction commits, the job deletes the raw payload directory and
   caches for the source and records file counts in `purge_audit`.
5. **Verification.** `verify_purge(request_id)` checks that no row with the source (or with the
   source in `input_sources`) remains in any table and that the payload directory is gone. The
   request becomes `verified`. A data-quality event records the purge as a fact (counts only).
6. **Backups.** The request stays open until `backup_expiry` has passed (§7), then becomes
   `backups_expired`.
7. **After the purge.** Affected instruments get history status **No data** for prices
   (D-035); scores are not recomputed with artificial values. If a new licence is granted later,
   data is fetched again under that licence.

## 6. Access and safety

- Only the quant API on the server, with the service role, can call the purge functions. The web
  app has no purge route and never holds the service-role key (CLAUDE.md §10).
- `anon` and `authenticated` cannot call the functions, cannot delete from any market or analysis
  table, and cannot write `purge_requests` or `purge_audit`. Tests prove this.
- A direct DELETE by the service role outside an `executing` purge still fails on every
  append-only table. A DELETE during a purge still fails for rows from any other source.
- UPDATE remains forbidden on every append-only table, including during a purge.
- No purge runs against a hosted database without the owner's approval of that specific request.

## 7. Backups and copies

- Supabase backup and point-in-time recovery retention must stay at or below 90 days, the period
  the terms allow for unused automatic backups. The setting is checked before Massive data is
  first stored.
- A backup taken before a purge is never restored into production without running the same purge
  again before the database is used.
- Raw payload files are not copied to other machines or services. If the raw store is backed up,
  those backups expire within 90 days.
- CI and tests use synthetic fixtures only; no Massive payload ever enters the repository, CI
  artifacts or logs.

## 8. Tests for the implementation PR

All with synthetic data (`DEMO-A`, year 2000, round values, `source = 'manual'` stand-ins where a
real source value is not yet allowed); no network.

| Area | Tests |
| --- | --- |
| Scope | Preview counts match hand-counted synthetic rows per table and class; independent rows (SEC fundamentals, Norges Bank FX, calendars, positions, trades) are untouched |
| Dependencies | Every FK path in §2 handled; trade keeps its row and loses only `trade_signal_id`; `universe_snapshot_fx_rates` cascades; no orphan rows |
| Provenance | Insert into a derived table without `input_sources` fails; a mixed-source score is purged |
| Blockers | A cross-source revision chain blocks the preview |
| Confirmation | Execution without approval fails; a changed scope hash fails; a stale preview fails |
| Atomicity | A forced failure mid-purge leaves every table unchanged and the request `failed` |
| Append-only kept | DELETE outside a purge fails on every append-only table, for every role; UPDATE fails always; DELETE of another source during a purge fails |
| Access | `anon` and `authenticated` cannot execute purge functions or write purge tables (in `99_rls.sql` and the PostgREST integration test) |
| Audit | `purge_audit` holds counts and dates only; a test searches it for any price value or ticker from the fixture and finds none |
| Files | Payload directory and caches for the source are deleted; other sources' files stay |
| Verification | `verify_purge` fails if one row or file remains |
| Idempotency | Running the same request twice deletes nothing more and does not fail |
| After purge | History status becomes No data; no score is filled with artificial values |

## 9. Acceptance criteria for the implementation PR

1. New versioned migrations only; existing migrations unchanged; `DATA_MODEL.md` updated.
2. Purge limited to one licensed source per request, through server-side functions callable only
   by the service role; no general DELETE grant; RLS not weakened; UPDATE still forbidden.
3. Preview, explicit confirmation, execution, verification and backup expiry recorded in
   `purge_requests` and `purge_audit`, without copies of deleted data.
4. Every dependency in §2 covered by a test; independent data provably untouched.
5. End-to-end purge test on the local PostgreSQL and the local Supabase stack in CI.
6. No Massive account, API key, retrieval or real data; synthetic fixtures only.
7. `pnpm check`, Python tests, `ruff`, `mypy --strict` and the database tests pass.

Massive integration (Stage 3) starts only after this mechanism is implemented, tested and
approved, and after the licence conditions are confirmed (D-038).
