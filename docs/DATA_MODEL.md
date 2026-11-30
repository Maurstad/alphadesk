# Data model

Database: Supabase PostgreSQL. Schema source of truth: `supabase/migrations/`. This document
explains intent; if they disagree, the migrations win and this file must be fixed.

## Conventions

- `uuid` primary keys (`gen_random_uuid()`), plus a **unique natural key** on every time series
  (e.g. `(instrument_id, trade_date, source)`) to prevent duplicates.
- `timestamptz` everywhere, stored in UTC. `created_at` on all tables, `updated_at` (trigger
  maintained) on mutable ones.
- Value sets use `text` + `CHECK` (easier to evolve than enums). Shared domains:
  `currency_code` (ISO 4217), `data_source`, `region_code` (`US`, `EUROPE`), `score_value` (0–100).
- Prices and money: `numeric`. Never floats in the database.
- External data: `source` + `fetched_at` on every row.
- Note: some providers quote London prices in pence (GBX). Adapters must normalize to GBP and
  record that in `source_reference`/`details`.

## Point-in-time design

| Concern | Mechanism |
| --- | --- |
| Price adjustments | Raw OHLC stored as delivered; `corporate_actions` explain adjustments |
| Restated fundamentals | Long-format `fundamentals` with `published_at`; restatements are new rows |
| Look-ahead in fundamentals | `published_at` must be on/after `period_end` (CHECK); queries filter `published_at < close(D)` |
| Survivorship bias | Instruments keep `delisted_on`; `universe_snapshots` stores membership and exclusion reasons per date |
| Reproducibility | Every output references `model_versions` (immutable; trigger blocks edits) |
| Run audit | `analysis_runs` records each daily run, counts and code reference |

## Entities

Status: **M** = migration created in Phase 1, **D** = designed here, migration deferred.

### Reference
| Table | Status | Purpose / key columns |
| --- | --- | --- |
| `exchanges` | M | MIC (unique), country, region, currency, timezone |
| `instruments` | M | exchange, symbol, ISIN, type, currency, sector/industry, listed/delisted dates; unique live symbol per exchange |
| `model_versions` | M | `(model_key, version)` unique, `parameters` jsonb, `code_ref`, status draft/active/retired; immutable definition |
| `analysis_runs` | M (added) | as_of_date, model version, status, counts (instruments, signals, warnings) |

### Market data (shared zone)
| Table | Status | Purpose / key columns |
| --- | --- | --- |
| `daily_prices` | M | OHLC, adjusted close, volume, currency; OHLC consistency CHECK; unique `(instrument, date, source)` |
| `corporate_actions` | M | split/dividend/spinoff/symbol change/merger/delisting with ex_date and amounts |
| `fx_rates` | M | base, quote, date, rate; unique per source |
| `market_indices` | M | index definitions (code, region, currency, benchmark flag) |
| `market_index_levels` | M (added) | daily index closes |
| `fundamentals` | M | long format: metric, fiscal year/period, period_end, value, currency, `published_at`, restatement flag |
| `fundamental_estimates` | D | analyst estimates: metric, target period, estimate stats, `as_of` snapshot date. Deferred until a provider and use are chosen |
| `technical_indicators` | D | Deferred: storing derived indicators is optional if they can be recomputed deterministically. Decide wide vs long form with the scoring modules |
| `data_quality_events` | M | entity, kind, severity, affected date, run, instrument, resolution |

### Analysis (shared zone)
| Table | Status | Purpose / key columns |
| --- | --- | --- |
| `universe_snapshots` | M | per date + model: eligible flag, market cap USD, ADV USD, exclusion reasons |
| `market_regimes` | M | per date + region + model: regime label, metrics |
| `stock_scores` | M | six module scores + composite (0–100, NULL = not computable), rank, missing inputs, inputs hash |
| `trade_signals` | M | `buy_candidate`, `watch`, `approaching_entry`, `exit_warning`; conditions; validity. Never auto-executed |
| `backtest_runs` | D | model version, in/out-of-sample periods, universe rule, cost model, metrics, code ref, owner. Deferred to the backtesting phase |

### Private user data (owner-only zone)
| Table | Status | Purpose / key columns |
| --- | --- | --- |
| `portfolios` | M | owner (`auth.users`), name, base currency (NOK), initial capital |
| `positions` | M | portfolio, instrument, open/closed, quantity, average cost, stop; one open position per instrument |
| `trades` | M | manual journal: side, date, quantity, price, currency, FX to base, fees, optional signal reference |
| `watchlist_items` | M (added) | owner, instrument, note |
| `risk_snapshots` | M | per portfolio + date: equity, cash, invested, open risk, drawdown, exposures, warnings |

## Access control (RLS)

| Zone | anon | authenticated | service_role (quant API) |
| --- | --- | --- | --- |
| Shared market & analysis | no access | SELECT | full (bypasses RLS) |
| `portfolios`, `positions`, `trades`, `watchlist_items` | no access | own rows only (all operations) | full |
| `risk_snapshots` | no access | SELECT own | full |

Ownership of child rows is checked through `public.owns_portfolio(portfolio_id)` (security
definer, returns only a boolean for the caller). A trigger ensures a trade's position belongs to
the same portfolio. Tests: `supabase/tests/rls_test.sql`.

## Not yet verified

Migrations and RLS are tested on plain PostgreSQL 16 with a stand-in for Supabase's `auth`
schema. They have not yet been applied to a real Supabase stack (requires Docker locally or a
project); do that before relying on them.
