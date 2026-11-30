-- AlphaDesk 0017: Row Level Security for Phase 2 tables and least-privilege hardening.
--
-- Zone 1 (shared market & analysis data): authenticated may SELECT; only service_role writes.
-- Zone 2 (private): owner-only. anon has no access to anything.

do $$
declare
  t text;
  shared_tables text[] := array[
    'instrument_listings', 'instrument_identifiers', 'exchange_trading_days',
    'price_adjustment_series', 'price_adjustment_series_actions', 'adjusted_prices',
    'fundamental_estimates', 'technical_indicators', 'universe_snapshot_fx_rates'
  ];
begin
  foreach t in array shared_tables loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, public', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format(
      'create policy %I on public.%I for select to authenticated using (true)',
      t || '_read_authenticated', t
    );
  end loop;
end;
$$;

-- Views run with the caller's rights (security_invoker) and must not be visible to anon.
revoke all on public.current_listings, public.raw_data_revisions from anon, public;
grant select on public.current_listings, public.raw_data_revisions to authenticated;

-- Private tables ----------------------------------------------------------------------------
alter table public.backtest_runs enable row level security;
alter table public.user_settings enable row level security;
alter table public.risk_snapshot_fx_rates enable row level security;
alter table public.fx_conversions enable row level security;
revoke all on public.backtest_runs, public.user_settings, public.risk_snapshot_fx_rates,
  public.fx_conversions from anon, public;
revoke truncate, references, trigger on public.backtest_runs, public.user_settings,
  public.risk_snapshot_fx_rates, public.fx_conversions from authenticated;

-- Backtests (D-020): owner may create drafts, read own runs, edit/delete only drafts.
-- Status, results and timing are written by the server (service_role).
create policy backtest_runs_owner_read on public.backtest_runs
  for select to authenticated using (user_id = (select auth.uid()));
create policy backtest_runs_owner_insert on public.backtest_runs
  for insert to authenticated
  with check (user_id = (select auth.uid()) and status = 'draft' and results is null
              and started_at is null and finished_at is null);
create policy backtest_runs_owner_update_draft on public.backtest_runs
  for update to authenticated
  using (user_id = (select auth.uid()) and status = 'draft')
  with check (user_id = (select auth.uid()) and status = 'draft' and results is null
              and started_at is null and finished_at is null);
create policy backtest_runs_owner_delete_draft on public.backtest_runs
  for delete to authenticated using (user_id = (select auth.uid()) and status = 'draft');

create policy user_settings_owner_all on public.user_settings
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Risk snapshot FX links are server-written; owners can read their own.
create policy risk_snapshot_fx_rates_owner_read on public.risk_snapshot_fx_rates
  for select to authenticated
  using (exists (
    select 1 from public.risk_snapshots r
    where r.id = risk_snapshot_id and public.owns_portfolio(r.portfolio_id)
  ));
revoke insert, update, delete on public.risk_snapshot_fx_rates from authenticated;

-- Conversions: shared (owner NULL, server-written) are readable by all signed-in users;
-- private ones only by their owner, who may record manual conversions for their own trades.
create policy fx_conversions_read on public.fx_conversions
  for select to authenticated
  using (owner_user_id is null or owner_user_id = (select auth.uid()));
create policy fx_conversions_owner_insert on public.fx_conversions
  for insert to authenticated
  with check (owner_user_id = (select auth.uid()));
create policy fx_conversions_owner_delete on public.fx_conversions
  for delete to authenticated
  using (owner_user_id = (select auth.uid()));
revoke update on public.fx_conversions from authenticated;

-- A trade may only reference a conversion that its owner can see and that belongs to them.
create or replace function public.trades_conversion_owner()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.fx_conversion_id is not null and not exists (
    select 1 from public.fx_conversions c
    join public.portfolios p on p.id = new.portfolio_id
    where c.id = new.fx_conversion_id
      and (c.owner_user_id is null or c.owner_user_id = p.user_id)
  ) then
    raise exception 'fx conversion does not belong to the portfolio owner' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
create trigger trades_conversion_owner before insert or update on public.trades
  for each row execute function public.trades_conversion_owner();

-- Function privileges: nothing executable by anon or PUBLIC by default.
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function
  public.owns_portfolio(uuid),
  public.resolve_listing(text, text, date),
  public.daily_prices_as_of(uuid, date, timestamptz),
  public.fundamentals_as_of(uuid, timestamptz),
  public.fundamental_estimates_as_of(uuid, timestamptz),
  public.valid_composite_weights(jsonb),
  public.quote_unit_divisor(text),
  public.valid_quote_unit(text, text)
to authenticated, service_role;

-- Future objects created by the migration role are closed to anon by default.
alter default privileges in schema public revoke all on tables from anon;
alter default privileges in schema public revoke all on functions from anon, public;
alter default privileges in schema public revoke all on sequences from anon;
