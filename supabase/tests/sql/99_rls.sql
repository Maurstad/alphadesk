-- 0017: Row Level Security with two users, anon, least privilege and catalog checks.
-- Runs as the database owner, switching role with SET LOCAL ROLE to simulate Supabase requests.
-- PostgREST/JWT are not involved here; the real-Supabase CI job covers that path.
begin;
\ir _fixtures.sql

-- Fixtures written by the server (owner). User B owns everything private below.
insert into public.portfolios (id, user_id, name) values
  ('00000000-0000-0000-0000-00000000aa01', '00000000-0000-0000-0000-00000000000a', 'Test A'),
  ('00000000-0000-0000-0000-00000000bb01', '00000000-0000-0000-0000-00000000000b', 'Test B');
insert into public.positions (id, portfolio_id, instrument_id, quantity, average_cost, cost_currency, opened_at)
values ('00000000-0000-0000-0000-00000000bb02', '00000000-0000-0000-0000-00000000bb01', '00000000-0000-0000-0000-0000000000f1',
        1, 1, 'USD', '2000-01-03T00:00:00Z');
insert into public.trades (portfolio_id, instrument_id, position_id, side, trade_date, quantity, price, currency)
values ('00000000-0000-0000-0000-00000000bb01', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000bb02',
        'buy', '2000-01-03', 1, 1, 'USD');
insert into public.watchlist_items (user_id, instrument_id) values
  ('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f1');
insert into public.risk_snapshots (id, portfolio_id, as_of_date) values
  ('00000000-0000-0000-0000-00000000bb03', '00000000-0000-0000-0000-00000000bb01', '2000-01-03');
insert into public.fx_rates (id, base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
values ('00000000-0000-0000-0000-0000000005a1', 'USD', 'NOK', '2000-01-03', 10, 'manual',
        '2000-01-03T18:00:00Z', '2000-01-03T16:00:00Z', '2000-01-03T17:00:00Z');
insert into public.risk_snapshot_fx_rates (risk_snapshot_id, fx_rate_id) values
  ('00000000-0000-0000-0000-00000000bb03', '00000000-0000-0000-0000-0000000005a1');
insert into public.backtest_runs (id, user_id, model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end)
values ('00000000-0000-0000-0000-00000000bb04', '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000e1',
        'Test B run', '{}', '2000-01-01', '2000-06-30', '2000-07-01', '2000-12-31');
insert into public.user_settings (user_id, fundamental_weight) values ('00000000-0000-0000-0000-00000000000b', 0.30);
insert into public.fx_conversions (id, owner_user_id, purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate, rate_source)
values ('00000000-0000-0000-0000-00000000bb05', '00000000-0000-0000-0000-00000000000b', 'trade', '2000-01-03', 'USD', 'NOK',
        1, 10.2, 10.2, 'manual');
insert into public.fx_conversions (id, purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  fx_rate_id, rate_observed_at, rate_source)
values ('00000000-0000-0000-0000-0000000006a1', 'valuation', '2000-01-03', 'USD', 'NOK', 1, 10, 10,
        '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'manual');

-- ---------------------------------------------------------------------------------------------
-- User A cannot see or change user B's private data.
set local role authenticated;
select tests.as_user('00000000-0000-0000-0000-00000000000a');

select tests.ok((select count(*) from public.portfolios) = 1, 'A sees only own portfolio');
select tests.ok((select count(*) from public.positions) = 0, 'A cannot read B positions');
select tests.ok((select count(*) from public.trades) = 0, 'A cannot read B trades');
select tests.ok((select count(*) from public.watchlist_items) = 0, 'A cannot read B watchlist');
select tests.ok((select count(*) from public.risk_snapshots) = 0, 'A cannot read B risk snapshots');
select tests.ok((select count(*) from public.risk_snapshot_fx_rates) = 0, 'A cannot read B risk snapshot FX links');
select tests.ok((select count(*) from public.backtest_runs) = 0, 'A cannot read B backtests');
select tests.ok((select count(*) from public.user_settings) = 0, 'A cannot read B settings');
select tests.ok((select count(*) from public.fx_conversions) = 1
                and (select owner_user_id from public.fx_conversions) is null,
  'A sees shared conversions but not B private conversion');
select tests.ok(not public.owns_portfolio('00000000-0000-0000-0000-00000000bb01'), 'owns_portfolio is false for B portfolio');

-- Writes against B's rows silently affect nothing (RLS filters them).
update public.portfolios set name = 'hacked' where id = '00000000-0000-0000-0000-00000000bb01';
delete from public.backtest_runs where id = '00000000-0000-0000-0000-00000000bb04';
update public.user_settings set fundamental_weight = 0 where user_id = '00000000-0000-0000-0000-00000000000b';
delete from public.fx_conversions where id = '00000000-0000-0000-0000-00000000bb05';
select tests.throws($$ insert into public.positions (portfolio_id, instrument_id, quantity, average_cost, cost_currency, opened_at)
  values ('00000000-0000-0000-0000-00000000bb01', '00000000-0000-0000-0000-0000000000f1', 1, 1, 'USD', now()) $$,
  '42501', 'A cannot add a position to B portfolio');
select tests.throws($$ insert into public.backtest_runs (user_id, model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end)
  values ('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000e1', 'x', '{}',
          '2000-01-01', '2000-06-30', '2000-07-01', '2000-12-31') $$, '42501', 'A cannot create a backtest owned by B');
select tests.throws($$ insert into public.user_settings (user_id) values ('00000000-0000-0000-0000-00000000000b') $$,
  '42501', 'A cannot create settings for B');
select tests.throws($$ insert into public.fx_conversions (owner_user_id, purpose, conversion_date, from_currency, to_currency,
  from_amount, to_amount, rate, rate_source)
  values ('00000000-0000-0000-0000-00000000000b', 'trade', '2000-01-03', 'USD', 'NOK', 1, 10, 10, 'manual') $$,
  '42501', 'A cannot create a conversion owned by B');
select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency,
  from_amount, to_amount, rate, fx_rate_id, rate_observed_at, rate_source)
  values ('valuation', '2000-01-03', 'USD', 'NOK', 2, 20, 10, '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'manual') $$,
  '42501', 'A cannot create a shared conversion');
select tests.throws($$ insert into public.trades (portfolio_id, instrument_id, side, trade_date, quantity, price, currency, fx_conversion_id)
  values ('00000000-0000-0000-0000-00000000aa01', '00000000-0000-0000-0000-0000000000f1', 'buy', '2000-01-03', 1, 1, 'USD',
          '00000000-0000-0000-0000-00000000bb05') $$, '23514', 'A cannot attach B conversion to own trade');

-- A's own private data works within the rules.
insert into public.backtest_runs (model_version_id, name, config, in_sample_start, in_sample_end, out_of_sample_start, out_of_sample_end)
values ('00000000-0000-0000-0000-0000000000e1', 'Test A run', '{}', '2000-01-01', '2000-06-30', '2000-07-01', '2000-12-31');
select tests.ok((select user_id from public.backtest_runs) = '00000000-0000-0000-0000-00000000000a', 'A owns the backtest A created');
select tests.throws($$ update public.backtest_runs set status = 'running' $$, '42501', 'A cannot change run status (server only)');
select tests.throws($$ insert into public.backtest_runs (model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end, status, results, data_cutoff_at, code_ref, started_at, finished_at)
  values ('00000000-0000-0000-0000-0000000000e1', 'fake', '{}', '2000-01-01', '2000-06-30', '2000-07-01', '2000-12-31',
          'succeeded', '{}', now(), 'x', now(), now()) $$, '42501', 'A cannot insert results directly');
insert into public.user_settings (fundamental_weight) values (0.20);
select tests.ok((select fundamental_weight from public.user_settings) = 0.20, 'A can save own fundamental weight');
insert into public.watchlist_items (instrument_id) values ('00000000-0000-0000-0000-0000000000f1');
select tests.ok((select count(*) from public.watchlist_items) = 1, 'A can add to own watchlist');
select tests.throws($$ insert into public.risk_snapshots (portfolio_id, as_of_date)
  values ('00000000-0000-0000-0000-00000000aa01', '2000-01-03') $$, '42501', 'A cannot write risk snapshots (server only)');

-- Shared data: readable, never writable by users.
select tests.ok((select count(*) from public.instrument_listings) = 3, 'A can read shared listings');
select tests.ok((select count(*) from public.current_listings) = 3, 'A can read the current listings view');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 1, 1, 1, 1, 1,
          'USD', 'USD', 'manual', now(), now()) $$, '42501', 'users cannot write prices');
select tests.throws($$ insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, is_primary, source, fetched_at)
  select '00000000-0000-0000-0000-0000000000f1', id, 'TESTX', 'USD', 'USD', '2005-01-01', false, 'manual', now()
  from public.exchanges where mic = 'XNYS' $$, '42501', 'users cannot write listings');
select tests.throws($$ insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
  values ('EUR', 'NOK', '2000-01-03', 1, 'manual', now(), '2000-01-03T16:00:00Z', '2000-01-03T17:00:00Z') $$,
  '42501', 'users cannot write fx rates');
select tests.throws($$ insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key, price_basis,
  value, model_version_id, data_cutoff_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 'sma', 'raw', 1,
          '00000000-0000-0000-0000-0000000000e1', '2000-01-03T23:00:00Z') $$, '42501', 'users cannot write indicators');
select tests.throws($$ insert into public.model_versions (model_key, version, description, parameters)
  values ('user_model', 'v1', 'x', '{}') $$, '42501', 'users cannot register model versions');
select tests.throws($$ update public.instruments set name = 'x' $$, '42501', 'users cannot edit instruments');

-- ---------------------------------------------------------------------------------------------
-- User B still has everything (A's attempts changed nothing).
select tests.as_user('00000000-0000-0000-0000-00000000000b');
select tests.ok((select name from public.portfolios) = 'Test B', 'B portfolio name unchanged');
select tests.ok((select count(*) from public.backtest_runs) = 1, 'B backtest still exists and only B sees it');
select tests.ok((select fundamental_weight from public.user_settings) = 0.30, 'B setting unchanged');
select tests.ok((select count(*) from public.fx_conversions) = 2, 'B sees own and shared conversions');
select tests.ok((select count(*) from public.positions) = 1 and (select count(*) from public.trades) = 1
                and (select count(*) from public.risk_snapshot_fx_rates) = 1, 'B sees own positions, trades and FX links');

-- ---------------------------------------------------------------------------------------------
-- Anonymous visitors see nothing.
reset role;
set local role anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
select tests.throws($$ select 1 from public.instruments $$, '42501', 'anon cannot read instruments');
select tests.throws($$ select 1 from public.instrument_listings $$, '42501', 'anon cannot read listings');
select tests.throws($$ select 1 from public.portfolios $$, '42501', 'anon cannot read portfolios');
select tests.throws($$ select 1 from public.backtest_runs $$, '42501', 'anon cannot read backtests');
select tests.throws($$ select 1 from public.user_settings $$, '42501', 'anon cannot read settings');
select tests.throws($$ select 1 from public.raw_data_revisions $$, '42501', 'anon cannot read the revision trail');
select tests.throws($$ select 1 from public.current_listings $$, '42501', 'anon cannot read the listings view');
select tests.throws($$ select public.owns_portfolio('00000000-0000-0000-0000-00000000bb01') $$, '42501', 'anon cannot call owns_portfolio');
select tests.throws($$ select * from public.daily_prices_as_of('00000000-0000-0000-0000-0000000001f1', '2000-01-03', now()) $$,
  '42501', 'anon cannot call as-of functions');

-- ---------------------------------------------------------------------------------------------
-- The server role writes shared data.
reset role;
set local role service_role;
insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 1, 1, 1, 1, 1,
        'USD', 'USD', 'manual', '2000-01-03T22:00:00Z', '2000-01-03T22:00:00Z');
select tests.ok(true, 'service_role can write shared data');
reset role;

-- ---------------------------------------------------------------------------------------------
-- Catalog checks: no table without RLS, nothing for anon, no unexpected SECURITY DEFINER.
select tests.ok(not exists (
  select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity
), 'every public table has RLS enabled');
select tests.ok(not exists (
  select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm')
    and (has_table_privilege('anon', c.oid, 'select') or has_table_privilege('anon', c.oid, 'insert')
         or has_table_privilege('anon', c.oid, 'update') or has_table_privilege('anon', c.oid, 'delete'))
), 'anon has no privileges on any public table or view');
select tests.ok(not exists (
  select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind = 'v'
    and not coalesce('security_invoker=true' = any (c.reloptions), false)
), 'every public view runs with the caller''s rights');
select tests.ok(not exists (
  select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')
    and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
), 'anon cannot execute any public function');
select tests.ok((
  select array_agg(p.proname::text order by p.proname) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.prosecdef
) = array['owns_portfolio'], 'owns_portfolio is the only SECURITY DEFINER function');
select tests.ok(not exists (
  select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.prosecdef
    and not coalesce(exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'), false)
), 'SECURITY DEFINER functions pin search_path');

rollback;
