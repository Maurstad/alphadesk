# Data model

Database: Supabase PostgreSQL. Schema source of truth: `supabase/migrations/`. This document
explains intent; if they disagree, the migrations win and this file must be fixed.

The schema is complete for storage, but **contains no market data**: no provider is connected
yet (Phase 3). Nothing in this document is computed by the database; it only stores, validates
and answers point-in-time questions about data written by the quant API.

## Conventions

- `uuid` primary keys (`gen_random_uuid()`), plus a **unique natural key** on every time series
  (e.g. `(listing_id, trade_date, source, revision)`) to prevent duplicates.
- `timestamptz` everywhere, stored in UTC. `created_at` on all tables, `updated_at` (trigger
  maintained) on mutable ones.
- Value sets use `text` + `CHECK` (easier to evolve than enums). Shared domains:
  `currency_code` (ISO 4217, **never** a minor unit such as GBX), `data_source`,
  `region_code` (`US`, `EUROPE`), `score_value` (0–100).
- Prices and money: `numeric`. Never floats in the database.
- External data: `source` + `fetched_at` on every row, plus `available_at` (when the market could
  know it) on time series.
- Missing values stay `NULL` and, where a value is expected, carry a reason (e.g.
  `technical_indicators.missing_reason`). Nothing is filled.

## Identity: an instrument is not a ticker (0008)

| Table | Purpose |
| --- | --- |
| `instruments` | The permanent company/security id. No ticker, exchange, ISIN or currency columns. `delisted_on` + `delisting_reason` |
| `instrument_listings` | Where and under which symbol it traded, with `valid_from`/`valid_to`. Ticker changes and exchange moves are new rows. Exclusion constraints: one symbol per exchange at a time, one primary listing per instrument at a time |
| `instrument_identifiers` | ISIN, FIGI, CUSIP, SEDOL and provider ids with validity periods (ISINs can change) |
| `current_listings` (view) | Today's listings, for convenience |
| `resolve_listing(mic, symbol, date)` | Which listing a symbol meant on a date |

The ticker/exchange/ISIN/currency/external id columns were moved out of `instruments` in 0008.
The migration copies every value into the new tables first and aborts if anything would be lost
(tested by an upgrade test with a Phase 1 row).

**Quote unit (GBX vs GBP).** A listing has a `currency` (GBP) and a `quote_unit` (GBX), and a
generated `quote_divisor` (100). Prices are stored exactly as quoted, in the quote unit. GBX is
not accepted as a currency anywhere, so it can never be confused with GBP.

## Prices and corrections (0009)

| Table | Purpose |
| --- | --- |
| `daily_prices` | Raw OHLCV per listing as delivered, in the listing's quote unit. `available_at`, `revision`, `supersedes_id`, `is_current`, `correction_reason` |
| `corporate_actions` | Splits, dividends, etc. with `available_at` (when it was announced) and the same correction columns |
| `market_index_levels` | Index closes with the same correction columns |
| `exchange_trading_days` | Trading calendar per exchange (open/closed/early close). An open session must have `session_close_at` (actual close in UTC, incl. early closes) |
| `price_adjustment_series` | One adjusted series = `adjustment_type` (`split` or `total_return`) + `as_of_date` + `knowledge_cutoff_at` + model version |
| `price_adjustment_series_actions` | Exactly which corporate actions (and revisions) the series applied |
| `adjusted_prices` | Adjusted OHLC with `cumulative_factor`, pointing to the raw price row used |

**Raw, split-adjusted and total-return prices are separate.** Raw prices live in
`daily_prices` only. Adjusted prices exist only inside a named series with a basis and a
knowledge cutoff, so a backtest for 2010 uses the series computed with what was known in 2010,
never the latest adjusted history. Triggers reject a series that uses a corporate action or a
price revision that became available after its cutoff.

**Raw data is never overwritten.** UPDATE and DELETE are blocked. A correction is a new row
with `revision + 1`, `supersedes_id` and a required `correction_reason`; the insert trigger
retires the previous row (`is_current = false`) and keeps it.

**Price availability follows the exchange session (0018).** A price row is accepted only if its
listing's exchange has a calendar row for that `trade_date`, the session was open, and
`available_at >= session_close_at`. This accounts for the exchange's timezone and early closes
(an NYSE close at 16:00 New York is 21:00Z in winter; a value stamped 20:59Z is rejected even
though it is after midnight UTC). Ingestion contract: load the exchange calendar first; a price
without a calendar row cannot be verified and is rejected, never guessed. Corrections obey the
same rule. The older `daily_prices_available_after_close` check remains as a coarse bound only. `daily_prices_as_of(listing,
as_of_date, known_at)` returns the price history exactly as it was known at a moment.

## Currency (0010)

| Table | Purpose |
| --- | --- |
| `fx_rates` | `rate_type`, `observed_at`, `available_at`, revisions like prices |
| `fx_conversions` | Every conversion: original amount and currency, result, the rate applied, `fx_rate_id`, `rate_observed_at`, `rate_source`, whether the rate was inverted. Checked against the referenced rate |
| `universe_snapshot_fx_rates` | Which rates a universe snapshot used for USD thresholds |
| `risk_snapshot_fx_rates` | Which rates a risk snapshot used for NOK valuation (+ `risk_snapshots.fx_cutoff_at`) |

`trades` now reference `listing_id` and an optional `fx_conversion_id`; the user's own broker
rate stays in `fx_rate_to_base`. A user-entered rate is allowed only as a private conversion.

## Fundamentals point in time (0011)

`fundamentals` stores the fiscal period (`period_start`, `period_end`, `fiscal_year`,
`fiscal_period`) separately from **when the market knew it** (`published_at`). A restatement is
a new row linked with `supersedes_id`, a reason, the same metric/period/source and a later
`published_at`. `fundamentals_as_of(instrument, known_at)` returns the latest version known at
that time, so later restatements never leak back. `fundamental_estimates` stores consensus
snapshots with three separate times (0018):

| Column | Meaning | Used for PIT filtering |
| --- | --- | --- |
| `estimate_as_of` | The time the consensus describes (provider snapshot) | no |
| `available_at` | When the estimate became public to the market (`>= estimate_as_of`) | **yes** |
| `fetched_at` | When AlphaDesk retrieved it (`>= available_at`) | no (audit) |

`fundamental_estimates_as_of(instrument, known_at)` filters on `available_at <= known_at`, so an
estimate dated March 1 but published April 15 is invisible to a query as of March 15.

## Analysis storage (0012–0014)

| Table | Purpose |
| --- | --- |
| `technical_indicators` | Long format: indicator, parameters (+hash), price basis, value or `missing_reason`, model version, `data_cutoff_at`. Storage only |
| `model_versions` | + `parent_version_id`, `config_hash` (duplicates rejected), `activated_at`/`retired_at`. Definitions immutable; status only draft → active → retired; never deleted |
| `stock_scores` | + `weights` (all six modules, sum exactly 1), `fundamental_weight` (0–0.50, must match the weights), `data_cutoff_at`. Scores with different fundamental weights can coexist |
| `universe_snapshots`, `market_regimes`, `trade_signals` | + `data_cutoff_at` |
| `backtest_runs` | Private per user: config + hash, universe rule, cost model, in-sample and out-of-sample periods (must not overlap), `execution_lag_days >= 1` (trading sessions, see below), status, results only when succeeded (then data cutoff and code ref are required). Finished runs are frozen |

All stored analysis outputs are immutable. A re-run means a new model version or date.

**Execution lag is counted in trading sessions, not calendar days (0018).** A signal at the close
of session D with `execution_lag_days = n` may execute on the n-th open session after D on the
listing's exchange. A Friday-close signal with lag 1 executes on Monday (or the next open day
after a holiday), never on Saturday or Sunday. `nth_trading_session_after(exchange, D, n)`
resolves the date from `exchange_trading_days` and returns NULL if the calendar does not cover
every day up to that session. The market-data phase loads the calendars; the backtester must use
this function (or the same rule in the quant API) to resolve execution dates.

## Data quality and revision trail (0015)

`data_quality_events` has a fixed list of kinds (`missing_date`, `duplicate_date`,
`invalid_value`, `stale_data`, `gap`, `zero_volume`, `fx_mismatch`, `identity_conflict`,
`correction`, ...), links to the listing and the exact record, who detected it, and a
resolution. Events are detected and reported; data is never repaired silently.

The view `raw_data_revisions` lists every correction across prices, corporate actions, FX
rates, index levels and fundamentals with previous value, new value, source, fetch time,
availability time and reason.

## User settings (0016)

`user_settings`: one row per user. `fundamental_weight` 0–0.50, default 0.15 (D-017).

## Point-in-time summary

| Concern | Mechanism |
| --- | --- |
| Price corrections | New revision rows; `daily_prices_as_of(..., known_at)` |
| Adjusted prices | Series with basis + knowledge cutoff + applied actions; look-ahead triggers |
| Restated fundamentals | New rows with later `published_at`; `fundamentals_as_of` |
| Analyst estimates | `available_at` (not `estimate_as_of`); `fundamental_estimates_as_of` |
| Price availability | `available_at >= exchange session_close_at` (timezone and early closes) |
| Execution delay | Lag in trading sessions; `nth_trading_session_after` |
| Survivorship bias | Instruments and listings keep their end dates; `universe_snapshots` per date |
| Ticker reuse | Listings with validity periods; `resolve_listing` by date |
| Reproducibility | Model version + config hash + weights + fundamental weight + data cutoff on every output |
| FX | Exact rate row, observation time and source on every conversion |

## Planned: licence-controlled deletion (not implemented)

The current schema **does not support** deleting licensed data: raw and derived tables block
UPDATE and DELETE for every role, and `data_source` has no value for Massive. The owner approved
the design direction of a narrow, audited purge for Massive data (D-039); the design is in
[`LICENSED_DATA_PURGE_DESIGN.md`](LICENSED_DATA_PURGE_DESIGN.md). Planned, in new migrations
after a separate approval:

- a `data_source` value for Massive;
- `input_sources` provenance on derived tables (indicators, adjusted series, universe snapshots,
  regimes, scores, signals, backtests, risk snapshots);
- `data_licences`, `purge_requests` and `purge_audit` (counts and dates only, never values);
- purge functions executable only by `service_role`; DELETE allowed only during an approved purge
  and only for the licensed source's rows; UPDATE stays forbidden; no general DELETE grant and no
  change to existing RLS.

## Access control (RLS) (0007, 0017)

| Zone | anon | authenticated | service_role (quant API) |
| --- | --- | --- | --- |
| Shared market & analysis tables and views | no access | SELECT | full (bypasses RLS) |
| `portfolios`, `positions`, `trades`, `watchlist_items`, `user_settings` | no access | own rows only | full |
| `risk_snapshots`, `risk_snapshot_fx_rates` | no access | SELECT own | full |
| `backtest_runs` | no access | read own; create/edit/delete own drafts only | full |
| `fx_conversions` | no access | read shared + own; create/delete own | full |

`owns_portfolio()` is the only SECURITY DEFINER function and only answers yes/no for the caller.
No function is executable by anon. Views use `security_invoker`.

## Tests

| Where | What |
| --- | --- |
| `scripts/test-migrations.sh` | Throwaway PostgreSQL 16 + test-only `auth` stand-in: all migrations, seed, `supabase/tests/sql/*.sql` (one file per migration area, ~215 assertions), and the 0008 upgrade test |
| CI job `supabase` | Real local Supabase stack (`supabase start`): the same SQL tests on Supabase's Postgres, then `supabase/tests/integration/rls.test.mjs`: two real users created in Supabase Auth, signed in with the anon key, tested through PostgREST |

The real-Supabase job runs only in GitHub Actions (no Docker in the development environment).
Nothing is ever applied to a hosted Supabase project without the owner's approval.
