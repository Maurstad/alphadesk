-- AlphaDesk 0003: market data (prices, corporate actions, FX, indices, data quality).

create table public.daily_prices (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id),
  trade_date date not null,
  open numeric(20, 6) not null check (open > 0),
  high numeric(20, 6) not null check (high > 0),
  low numeric(20, 6) not null check (low > 0),
  close numeric(20, 6) not null check (close > 0),
  adjusted_close numeric(20, 6) check (adjusted_close > 0),
  volume bigint not null check (volume >= 0),
  currency public.currency_code not null,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (instrument_id, trade_date, source),
  constraint daily_prices_ohlc check (
    high >= low and open between low and high and close between low and high
  )
);
comment on table public.daily_prices is
  'Raw end-of-day bars as delivered, plus provider adjusted close. Never interpolated.';
create index daily_prices_date_idx on public.daily_prices (trade_date);

create table public.corporate_actions (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id),
  action_type text not null check (action_type in (
    'split', 'cash_dividend', 'stock_dividend', 'spinoff', 'symbol_change', 'merger', 'delisting'
  )),
  ex_date date not null,
  announced_at timestamptz,
  record_date date,
  payment_date date,
  split_ratio numeric(20, 10) check (split_ratio > 0),
  amount numeric(20, 6) check (amount >= 0),
  currency public.currency_code,
  details jsonb not null default '{}'::jsonb,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (instrument_id, action_type, ex_date, source),
  constraint corporate_actions_split check (action_type <> 'split' or split_ratio is not null),
  constraint corporate_actions_dividend check (
    action_type <> 'cash_dividend' or (amount is not null and currency is not null)
  )
);
comment on column public.corporate_actions.split_ratio is 'New shares per old share (2-for-1 = 2).';
create index corporate_actions_instrument_idx on public.corporate_actions (instrument_id, ex_date);

create table public.fx_rates (
  id uuid primary key default gen_random_uuid(),
  base_currency public.currency_code not null,
  quote_currency public.currency_code not null,
  rate_date date not null,
  rate numeric(24, 10) not null check (rate > 0),
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (base_currency, quote_currency, rate_date, source),
  constraint fx_rates_distinct check (base_currency <> quote_currency)
);
comment on table public.fx_rates is '1 unit of base_currency = rate units of quote_currency on rate_date.';

create table public.market_indices (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9_]{2,32}$'),
  name text not null,
  region public.region_code not null,
  currency public.currency_code not null,
  is_benchmark boolean not null default false,
  external_ids jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.market_indices is 'Index definitions used for regimes and relative strength.';

create table public.market_index_levels (
  id uuid primary key default gen_random_uuid(),
  index_id uuid not null references public.market_indices (id),
  trade_date date not null,
  close numeric(20, 6) not null check (close > 0),
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (index_id, trade_date, source)
);
comment on table public.market_index_levels is 'Daily index closes (addition to the planned entity list).';

create table public.data_quality_events (
  id uuid primary key default gen_random_uuid(),
  analysis_run_id uuid references public.analysis_runs (id) on delete set null,
  instrument_id uuid references public.instruments (id),
  entity text not null check (length(entity) between 1 and 64),
  kind text not null check (length(kind) between 1 and 64),
  severity text not null check (severity in ('info', 'warning', 'error')),
  message text not null,
  affected_date date,
  details jsonb not null default '{}'::jsonb,
  source public.data_source,
  detected_at timestamptz not null default now(),
  resolved_at timestamptz,
  constraint dq_resolution check (resolved_at is null or resolved_at >= detected_at)
);
create index data_quality_events_run_idx on public.data_quality_events (analysis_run_id);
create index data_quality_events_instrument_idx on public.data_quality_events (instrument_id);
create index data_quality_events_open_idx on public.data_quality_events (detected_at desc)
  where resolved_at is null;

create trigger market_indices_updated_at before update on public.market_indices
  for each row execute function public.set_updated_at();
