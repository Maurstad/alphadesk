-- AlphaDesk 0007: Row Level Security.
--
-- Zone 1, shared market & analysis data: signed-in users may READ. Only the quant API
--   (service_role, which bypasses RLS) may write. Anonymous visitors see nothing.
-- Zone 2, private user data: each user sees and changes only their own rows.

do $$
declare
  t text;
  shared_tables text[] := array[
    'exchanges', 'instruments', 'model_versions', 'analysis_runs',
    'daily_prices', 'corporate_actions', 'fx_rates', 'market_indices', 'market_index_levels',
    'data_quality_events', 'fundamentals',
    'universe_snapshots', 'market_regimes', 'stock_scores', 'trade_signals'
  ];
begin
  foreach t in array shared_tables loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('revoke insert, update, delete, truncate on public.%I from authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format(
      'create policy %I on public.%I for select to authenticated using (true)',
      t || '_read_authenticated', t
    );
  end loop;
end;
$$;

-- Zone 2: private data.
alter table public.portfolios enable row level security;
alter table public.positions enable row level security;
alter table public.trades enable row level security;
alter table public.watchlist_items enable row level security;
alter table public.risk_snapshots enable row level security;

revoke all on public.portfolios, public.positions, public.trades, public.watchlist_items,
  public.risk_snapshots from anon;

-- Helper: does the current user own this portfolio? SECURITY DEFINER avoids recursive RLS
-- evaluation; it only answers yes/no for the calling user.
create or replace function public.owns_portfolio(p_portfolio_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.portfolios p
    where p.id = p_portfolio_id and p.user_id = (select auth.uid())
  );
$$;
revoke all on function public.owns_portfolio(uuid) from public, anon;
grant execute on function public.owns_portfolio(uuid) to authenticated;

create policy portfolios_owner_all on public.portfolios
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy positions_owner_all on public.positions
  for all to authenticated
  using (public.owns_portfolio(portfolio_id))
  with check (public.owns_portfolio(portfolio_id));

create policy trades_owner_all on public.trades
  for all to authenticated
  using (public.owns_portfolio(portfolio_id))
  with check (public.owns_portfolio(portfolio_id));

create policy watchlist_owner_all on public.watchlist_items
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Risk snapshots are computed by the server; users may only read their own.
create policy risk_snapshots_owner_read on public.risk_snapshots
  for select to authenticated
  using (public.owns_portfolio(portfolio_id));
revoke insert, update, delete, truncate on public.risk_snapshots from authenticated;

-- A position or trade must stay in the same portfolio, and a trade must reference a position
-- in that same portfolio.
create or replace function public.trades_position_consistency()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.position_id is not null and not exists (
    select 1 from public.positions p
    where p.id = new.position_id and p.portfolio_id = new.portfolio_id
  ) then
    raise exception 'trade position must belong to the same portfolio';
  end if;
  return new;
end;
$$;

create trigger trades_position_consistency
  before insert or update on public.trades
  for each row execute function public.trades_position_consistency();
