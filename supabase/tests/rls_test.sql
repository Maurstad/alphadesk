-- Verifies Row Level Security and key constraints. Run after migrations + seed.
-- Every check raises an exception on failure, so the script fails fast (ON_ERROR_STOP).
\set ON_ERROR_STOP on

-- Fixture users (test-only identities, no real people).
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'user-a@example.test'),
  ('00000000-0000-0000-0000-00000000000b', 'user-b@example.test');

-- Server (service role) writes reference data. Synthetic instrument, clearly not real.
set role service_role;
insert into public.instruments (id, exchange_id, symbol, name, currency, source, fetched_at)
select '00000000-0000-0000-0000-0000000000f1', id, 'TESTONLY', 'Synthetic test instrument', 'USD', 'manual', now()
from public.exchanges where mic = 'XNYS';
reset role;

-- User A creates a portfolio, position and trade.
set role authenticated;
set request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}';
insert into public.portfolios (id, name) values ('00000000-0000-0000-0000-0000000000a1', 'A main');
insert into public.positions (id, portfolio_id, instrument_id, quantity, average_cost, cost_currency, opened_at)
  values ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1',
          '00000000-0000-0000-0000-0000000000f1', 1, 1, 'USD', now());
insert into public.trades (portfolio_id, instrument_id, position_id, side, trade_date, quantity, price, currency)
  values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000f1',
          '00000000-0000-0000-0000-0000000000a2', 'buy', current_date, 1, 1, 'USD');
insert into public.watchlist_items (instrument_id) values ('00000000-0000-0000-0000-0000000000f1');

do $$ begin
  if (select count(*) from public.portfolios) <> 1 then raise exception 'A should see own portfolio'; end if;
  if (select user_id from public.portfolios) <> '00000000-0000-0000-0000-00000000000a' then
    raise exception 'user_id default should be auth.uid()'; end if;
  if (select count(*) from public.exchanges) < 1 then raise exception 'authenticated should read market data'; end if;
end $$;

-- Authenticated users must not write shared market data.
do $$ begin
  begin
    insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at)
      values ('USD', 'NOK', current_date, 1, 'manual', now());
    raise exception 'FAIL: authenticated wrote fx_rates';
  exception when insufficient_privilege then null;
  end;
end $$;

-- Users must not write risk snapshots (server-computed).
do $$ begin
  begin
    insert into public.risk_snapshots (portfolio_id, as_of_date) values ('00000000-0000-0000-0000-0000000000a1', current_date);
    raise exception 'FAIL: authenticated wrote risk_snapshots';
  exception when insufficient_privilege then null;
  end;
end $$;

-- User B sees none of A's private data and cannot attach rows to A's portfolio.
set request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}';
do $$ begin
  if (select count(*) from public.portfolios) <> 0 then raise exception 'FAIL: B sees A portfolio'; end if;
  if (select count(*) from public.positions) <> 0 then raise exception 'FAIL: B sees A positions'; end if;
  if (select count(*) from public.trades) <> 0 then raise exception 'FAIL: B sees A trades'; end if;
  if (select count(*) from public.watchlist_items) <> 0 then raise exception 'FAIL: B sees A watchlist'; end if;
  begin
    insert into public.trades (portfolio_id, instrument_id, side, trade_date, quantity, price, currency)
      values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000f1', 'buy', current_date, 1, 1, 'USD');
    raise exception 'FAIL: B inserted into A portfolio';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.portfolios (name, user_id) values ('spoof', '00000000-0000-0000-0000-00000000000a');
    raise exception 'FAIL: B created portfolio for A';
  exception when insufficient_privilege then null;
  end;
  update public.portfolios set name = 'hijack' where id = '00000000-0000-0000-0000-0000000000a1';
  delete from public.trades;
end $$;
reset role;
do $$ begin
  if (select name from public.portfolios where id = '00000000-0000-0000-0000-0000000000a1') <> 'A main' then
    raise exception 'FAIL: B modified A portfolio'; end if;
  if (select count(*) from public.trades) <> 1 then raise exception 'FAIL: B deleted A trades'; end if;
end $$;

-- Anonymous sees nothing at all.
set role anon;
do $$ begin
  begin
    perform 1 from public.exchanges limit 1;
    raise exception 'FAIL: anon read exchanges';
  exception when insufficient_privilege then null;
  end;
  begin
    perform 1 from public.portfolios limit 1;
    raise exception 'FAIL: anon read portfolios';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- Constraints: inconsistent OHLC, fundamentals published before period end, immutable model.
do $$ begin
  begin
    insert into public.daily_prices (instrument_id, trade_date, open, high, low, close, volume, currency, source, fetched_at)
      values ('00000000-0000-0000-0000-0000000000f1', current_date, 10, 9, 11, 10, 0, 'USD', 'manual', now());
    raise exception 'FAIL: inconsistent OHLC accepted';
  exception when check_violation then null;
  end;
  begin
    insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value, published_at, source, fetched_at)
      values ('00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'Q1', '2000-03-31', 1, '2000-03-01T00:00:00Z', 'manual', now());
    raise exception 'FAIL: look-ahead fundamental accepted';
  exception when check_violation then null;
  end;
  begin
    update public.model_versions set parameters = '{}'::jsonb where model_key = 'composite';
    raise exception 'FAIL: model version mutated';
  exception when raise_exception then
    if sqlerrm like 'FAIL%' then raise; end if;
  end;
  update public.model_versions set status = 'retired' where model_key = 'composite';  -- status may change
  begin
    insert into public.stock_scores (as_of_date, instrument_id, model_version_id, composite)
      select current_date, '00000000-0000-0000-0000-0000000000f1', id, 101 from public.model_versions limit 1;
    raise exception 'FAIL: score above 100 accepted';
  exception when check_violation then null;
  end;
end $$;

\echo 'RLS and constraint checks passed'
