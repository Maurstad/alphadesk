-- AlphaDesk 0006: private user data (portfolios, positions, trades, watchlist, risk snapshots).
-- AlphaDesk never executes trades. `trades` is a manual journal of executions done elsewhere.

create table public.portfolios (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (length(name) between 1 and 100),
  base_currency public.currency_code not null default 'NOK',
  initial_capital numeric(20, 2) check (initial_capital >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, name)
);
create index portfolios_user_idx on public.portfolios (user_id);

create table public.positions (
  id uuid primary key default gen_random_uuid(),
  portfolio_id uuid not null references public.portfolios (id) on delete cascade,
  instrument_id uuid not null references public.instruments (id),
  status text not null default 'open' check (status in ('open', 'closed')),
  quantity numeric(20, 6) not null check (quantity > 0),
  average_cost numeric(20, 6) not null check (average_cost > 0),
  cost_currency public.currency_code not null,
  stop_price numeric(20, 6) check (stop_price > 0),
  opened_at timestamptz not null,
  closed_at timestamptz,
  notes text check (length(notes) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint positions_closed check (
    (status = 'open' and closed_at is null) or (status = 'closed' and closed_at >= opened_at)
  )
);
create index positions_portfolio_idx on public.positions (portfolio_id);
create index positions_instrument_idx on public.positions (instrument_id);
create unique index positions_one_open_per_instrument
  on public.positions (portfolio_id, instrument_id) where status = 'open';

create table public.trades (
  id uuid primary key default gen_random_uuid(),
  portfolio_id uuid not null references public.portfolios (id) on delete cascade,
  instrument_id uuid not null references public.instruments (id),
  position_id uuid references public.positions (id) on delete set null,
  trade_signal_id uuid references public.trade_signals (id) on delete set null,
  side text not null check (side in ('buy', 'sell')),
  trade_date date not null,
  executed_at timestamptz,
  quantity numeric(20, 6) not null check (quantity > 0),
  price numeric(20, 6) not null check (price > 0),
  currency public.currency_code not null,
  fx_rate_to_base numeric(24, 10) check (fx_rate_to_base > 0),
  fees numeric(20, 6) not null default 0 check (fees >= 0),
  fees_currency public.currency_code,
  notes text check (length(notes) <= 2000),
  created_at timestamptz not null default now()
);
comment on table public.trades is 'Manual journal of trades executed outside AlphaDesk.';
create index trades_portfolio_idx on public.trades (portfolio_id, trade_date desc);
create index trades_instrument_idx on public.trades (instrument_id);
create index trades_position_idx on public.trades (position_id);
create index trades_signal_idx on public.trades (trade_signal_id);

create table public.watchlist_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  instrument_id uuid not null references public.instruments (id),
  note text check (length(note) <= 1000),
  created_at timestamptz not null default now(),
  unique (user_id, instrument_id)
);
comment on table public.watchlist_items is 'Per-user watchlist (addition to the planned entity list).';
create index watchlist_items_instrument_idx on public.watchlist_items (instrument_id);

create table public.risk_snapshots (
  id uuid primary key default gen_random_uuid(),
  portfolio_id uuid not null references public.portfolios (id) on delete cascade,
  as_of_date date not null,
  model_version_id uuid references public.model_versions (id),
  equity_base numeric(20, 2) check (equity_base >= 0),
  cash_base numeric(20, 2),
  invested_base numeric(20, 2) check (invested_base >= 0),
  open_risk_base numeric(20, 2) check (open_risk_base >= 0),
  drawdown numeric(9, 6) check (drawdown <= 0 and drawdown >= -1),
  exposures jsonb not null default '{}'::jsonb,
  warnings jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  unique (portfolio_id, as_of_date)
);
comment on column public.risk_snapshots.drawdown is 'Fraction from peak equity, 0 to -1.';
create index risk_snapshots_model_idx on public.risk_snapshots (model_version_id);

create trigger portfolios_updated_at before update on public.portfolios
  for each row execute function public.set_updated_at();
create trigger positions_updated_at before update on public.positions
  for each row execute function public.set_updated_at();
