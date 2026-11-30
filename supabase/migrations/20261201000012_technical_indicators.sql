-- AlphaDesk 0012: technical indicator storage (long format). Storage only; no calculations.

create table public.technical_indicators (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id),
  listing_id uuid not null,
  trade_date date not null,
  indicator_key text not null check (indicator_key ~ '^[a-z][a-z0-9_]{1,63}$'),
  parameters jsonb not null default '{}'::jsonb check (jsonb_typeof(parameters) = 'object'),
  parameters_hash text generated always as (md5(parameters::text)) stored,
  price_basis text not null check (price_basis in ('raw', 'split', 'total_return')),
  value numeric(28, 10),
  missing_reason text,
  model_version_id uuid not null references public.model_versions (id),
  analysis_run_id uuid references public.analysis_runs (id),
  data_cutoff_at timestamptz not null,
  computed_at timestamptz not null default now(),
  constraint technical_indicators_listing_fk foreign key (listing_id, instrument_id)
    references public.instrument_listings (id, instrument_id),
  unique (listing_id, trade_date, indicator_key, parameters_hash, price_basis, model_version_id),
  constraint technical_indicators_missing check ((value is null) = (missing_reason is not null)),
  constraint technical_indicators_cutoff check ((data_cutoff_at at time zone 'UTC')::date >= trade_date)
);
comment on table public.technical_indicators is
  'Indicator values per listing/date. NULL value requires missing_reason (never filled).';
create index technical_indicators_lookup_idx
  on public.technical_indicators (instrument_id, indicator_key, trade_date desc);
create index technical_indicators_date_idx on public.technical_indicators (trade_date, indicator_key);
create index technical_indicators_model_idx on public.technical_indicators (model_version_id);
create index technical_indicators_run_idx on public.technical_indicators (analysis_run_id);

create trigger technical_indicators_immutable before update or delete on public.technical_indicators
  for each row execute function public.forbid_mutation();
