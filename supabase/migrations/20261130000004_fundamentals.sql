-- AlphaDesk 0004: point-in-time fundamentals (long format).
-- A restated figure is a NEW row with a later published_at; old rows are never overwritten,
-- so an analysis as of date D can reproduce exactly what was known at D.

create table public.fundamentals (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id),
  metric text not null check (metric ~ '^[a-z][a-z0-9_]{1,63}$'),
  fiscal_year smallint not null check (fiscal_year between 1900 and 2200),
  fiscal_period text not null check (fiscal_period in ('FY', 'Q1', 'Q2', 'Q3', 'Q4', 'H1', 'H2')),
  period_end date not null,
  value numeric(28, 6) not null,
  currency public.currency_code,
  published_at timestamptz not null,
  is_restatement boolean not null default false,
  source public.data_source not null,
  source_reference text,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (instrument_id, metric, fiscal_period, period_end, source, published_at),
  constraint fundamentals_published_after_period check ((published_at at time zone 'UTC')::date >= period_end)
);
comment on column public.fundamentals.published_at is
  'When the value became public. Analyses as of D may only use rows with published_at < close of D.';
create index fundamentals_pit_idx on public.fundamentals (instrument_id, metric, published_at desc);
