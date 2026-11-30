-- AlphaDesk 0005: analysis outputs (universe, regimes, scores, signals).
-- All outputs are keyed by as_of_date + model_version for reproducibility.

create table public.universe_snapshots (
  id uuid primary key default gen_random_uuid(),
  as_of_date date not null,
  instrument_id uuid not null references public.instruments (id),
  model_version_id uuid not null references public.model_versions (id),
  analysis_run_id uuid references public.analysis_runs (id) on delete set null,
  is_eligible boolean not null,
  market_cap_usd numeric(24, 2) check (market_cap_usd >= 0),
  avg_daily_value_usd numeric(24, 2) check (avg_daily_value_usd >= 0),
  exclusion_reasons text[] not null default '{}',
  created_at timestamptz not null default now(),
  unique (as_of_date, instrument_id, model_version_id),
  constraint universe_reasons check (is_eligible or cardinality(exclusion_reasons) > 0)
);
comment on table public.universe_snapshots is
  'Universe membership per date, including excluded instruments and why (avoids survivorship bias).';
create index universe_snapshots_instrument_idx on public.universe_snapshots (instrument_id);
create index universe_snapshots_model_idx on public.universe_snapshots (model_version_id);

create table public.market_regimes (
  id uuid primary key default gen_random_uuid(),
  as_of_date date not null,
  region public.region_code not null,
  model_version_id uuid not null references public.model_versions (id),
  regime text not null check (regime ~ '^[a-z_]{2,32}$'),
  metrics jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (as_of_date, region, model_version_id)
);
comment on column public.market_regimes.regime is
  'Regime label defined by the model version (labels documented in docs/QUANT_MODELS.md).';
create index market_regimes_model_idx on public.market_regimes (model_version_id);

create table public.stock_scores (
  id uuid primary key default gen_random_uuid(),
  as_of_date date not null,
  instrument_id uuid not null references public.instruments (id),
  model_version_id uuid not null references public.model_versions (id),
  analysis_run_id uuid references public.analysis_runs (id) on delete set null,
  trend public.score_value,
  momentum public.score_value,
  relative_strength public.score_value,
  fundamental_quality public.score_value,
  volume public.score_value,
  risk_quality public.score_value,
  composite public.score_value,
  universe_rank integer check (universe_rank > 0),
  missing_inputs text[] not null default '{}',
  inputs_hash text,
  created_at timestamptz not null default now(),
  unique (as_of_date, instrument_id, model_version_id)
);
comment on table public.stock_scores is
  'Stock quality scores. A score is NOT a trade decision; see trade_signals and positions.';
create index stock_scores_rank_idx on public.stock_scores (as_of_date, model_version_id, composite desc);
create index stock_scores_instrument_idx on public.stock_scores (instrument_id);
create index stock_scores_model_idx on public.stock_scores (model_version_id);

create table public.trade_signals (
  id uuid primary key default gen_random_uuid(),
  as_of_date date not null,
  instrument_id uuid not null references public.instruments (id),
  model_version_id uuid not null references public.model_versions (id),
  stock_score_id uuid references public.stock_scores (id) on delete set null,
  analysis_run_id uuid references public.analysis_runs (id) on delete set null,
  signal_type text not null check (signal_type in (
    'buy_candidate', 'watch', 'approaching_entry', 'exit_warning'
  )),
  conditions jsonb not null default '{}'::jsonb,
  valid_until date,
  created_at timestamptz not null default now(),
  unique (as_of_date, instrument_id, model_version_id, signal_type),
  constraint trade_signals_validity check (valid_until is null or valid_until >= as_of_date)
);
comment on table public.trade_signals is
  'System-generated decision support. Never executed automatically; trades are recorded manually.';
create index trade_signals_instrument_idx on public.trade_signals (instrument_id);
create index trade_signals_model_idx on public.trade_signals (model_version_id);
create index trade_signals_score_idx on public.trade_signals (stock_score_id);
