-- AlphaDesk 0002: reference data (exchanges, instruments, model versions, analysis runs).

create table public.exchanges (
  id uuid primary key default gen_random_uuid(),
  mic text not null unique check (mic ~ '^[A-Z0-9]{4}$'),
  name text not null check (length(name) between 1 and 200),
  country_code text not null check (country_code ~ '^[A-Z]{2}$'),
  region public.region_code not null,
  currency public.currency_code not null,
  timezone text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.exchanges is 'Stock exchanges, keyed by ISO 10383 MIC.';

create table public.instruments (
  id uuid primary key default gen_random_uuid(),
  exchange_id uuid not null references public.exchanges (id),
  symbol text not null check (symbol ~ '^[A-Z0-9][A-Z0-9.\-]{0,23}$'),
  isin text check (isin ~ '^[A-Z]{2}[A-Z0-9]{9}[0-9]$'),
  name text not null check (length(name) between 1 and 300),
  instrument_type text not null default 'common_stock'
    check (instrument_type in ('common_stock', 'preferred_stock', 'adr', 'etf', 'index')),
  currency public.currency_code not null,
  sector text,
  industry text,
  country_code text check (country_code ~ '^[A-Z]{2}$'),
  listed_on date,
  delisted_on date,
  external_ids jsonb not null default '{}'::jsonb,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint instruments_listing_dates check (delisted_on is null or listed_on is null or delisted_on >= listed_on)
);
comment on table public.instruments is
  'Tradable instruments, including delisted ones (needed to avoid survivorship bias).';

-- A symbol may be reused after delisting; only one live listing per exchange+symbol.
create unique index instruments_live_symbol_uidx
  on public.instruments (exchange_id, symbol) where delisted_on is null;
create index instruments_exchange_idx on public.instruments (exchange_id);
create index instruments_isin_idx on public.instruments (isin);

create table public.model_versions (
  id uuid primary key default gen_random_uuid(),
  model_key text not null check (model_key ~ '^[a-z][a-z0-9_]{1,63}$'),
  version text not null check (length(version) between 1 and 64),
  description text not null,
  parameters jsonb not null,
  code_ref text,
  status text not null default 'draft' check (status in ('draft', 'active', 'retired')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (model_key, version)
);
comment on table public.model_versions is
  'Immutable record of model definitions. Every score, signal and backtest references one.';

-- Reproducibility: the definition of a model version can never change after creation.
create or replace function public.model_versions_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.model_key <> old.model_key
     or new.version <> old.version
     or new.parameters <> old.parameters
     or new.code_ref is distinct from old.code_ref then
    raise exception 'model_versions % % is immutable; create a new version', old.model_key, old.version;
  end if;
  return new;
end;
$$;

create trigger model_versions_immutable
  before update on public.model_versions
  for each row execute function public.model_versions_immutable();

create table public.analysis_runs (
  id uuid primary key default gen_random_uuid(),
  as_of_date date not null,
  model_version_id uuid not null references public.model_versions (id),
  status text not null default 'running' check (status in ('running', 'succeeded', 'failed')),
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  instruments_analyzed integer check (instruments_analyzed >= 0),
  valid_signals integer check (valid_signals >= 0),
  data_quality_warnings integer check (data_quality_warnings >= 0),
  code_ref text,
  error_message text,
  created_at timestamptz not null default now(),
  constraint analysis_runs_finish check (finished_at is null or finished_at >= started_at)
);
comment on table public.analysis_runs is 'One row per daily (after market close) analysis run.';
create index analysis_runs_date_idx on public.analysis_runs (as_of_date desc);
create index analysis_runs_model_idx on public.analysis_runs (model_version_id);

create trigger exchanges_updated_at before update on public.exchanges
  for each row execute function public.set_updated_at();
create trigger instruments_updated_at before update on public.instruments
  for each row execute function public.set_updated_at();
create trigger model_versions_updated_at before update on public.model_versions
  for each row execute function public.set_updated_at();
