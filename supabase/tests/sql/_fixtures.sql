-- Synthetic fixtures (inside each test's transaction). Obviously fake: TESTONLY symbols, year 2000,
-- round numbers, source 'manual'. Never real market data.
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'user-a@example.test'),
  ('00000000-0000-0000-0000-00000000000b', 'user-b@example.test')
on conflict (id) do nothing;

insert into public.instruments (id, name, source, fetched_at) values
  ('00000000-0000-0000-0000-0000000000f1', 'Synthetic test instrument 1', 'manual', '2000-01-01T00:00:00Z'),
  ('00000000-0000-0000-0000-0000000000f2', 'Synthetic test instrument 2', 'manual', '2000-01-01T00:00:00Z'),
  ('00000000-0000-0000-0000-0000000000f3', 'Synthetic GBX instrument', 'manual', '2000-01-01T00:00:00Z');

insert into public.instrument_listings (id, instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, source, fetched_at)
select v.id::uuid, v.inst::uuid, e.id, v.sym, v.ccy, v.unit, '2000-01-01', 'manual', '2000-01-01T00:00:00Z'
from (values
  ('00000000-0000-0000-0000-0000000001f1', '00000000-0000-0000-0000-0000000000f1', 'XNYS', 'TESTONLY', 'USD', 'USD'),
  ('00000000-0000-0000-0000-0000000001f2', '00000000-0000-0000-0000-0000000000f2', 'XNYS', 'TESTTWO', 'USD', 'USD'),
  ('00000000-0000-0000-0000-0000000001f3', '00000000-0000-0000-0000-0000000000f3', 'XLON', 'TESTGBX', 'GBP', 'GBX')
) as v(id, inst, mic, sym, ccy, unit)
join public.exchanges e on e.mic = v.mic;

insert into public.model_versions (id, model_key, version, description, parameters) values
  ('00000000-0000-0000-0000-0000000000e1', 'test_model', 'v1', 'Test-only model', '{"test": 1}');

-- Synthetic trading calendar, week of Monday 2000-01-03 (weekend closed). Close times in UTC:
-- XNYS 16:00 New York = 21:00Z, XLON 16:30 London = 16:30Z. 2000-01-07 is a test early close on XNYS.
insert into public.exchange_trading_days (exchange_id, trade_date, is_open, is_early_close, session_close_at, source, fetched_at)
select e.id, v.d::date, v.open, v.early and e.mic = 'XNYS',
       case when v.open then v.d::date + (case when v.early and e.mic = 'XNYS' then time '18:00' when e.mic = 'XNYS' then time '21:00' else time '16:30' end)
            at time zone 'UTC' end,
       'manual', '2000-01-01T00:00:00Z'
from public.exchanges e
cross join (values
  ('2000-01-03', true, false), ('2000-01-04', true, false), ('2000-01-05', true, false),
  ('2000-01-06', true, false), ('2000-01-07', true, true), ('2000-01-08', false, false),
  ('2000-01-09', false, false), ('2000-01-10', true, false)
) as v(d, open, early)
where e.mic in ('XNYS', 'XLON');
