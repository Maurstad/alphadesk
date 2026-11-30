-- 0008: instrument identity, ticker changes, exchange moves, delisting, identifiers.
begin;
\ir _fixtures.sql

-- Ticker change: TESTONLY becomes TESTNEW on 2000-06-01 (same instrument, same exchange).
update public.instrument_listings set valid_to = '2000-06-01' where id = '00000000-0000-0000-0000-0000000001f1';
insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, source, fetched_at)
select '00000000-0000-0000-0000-0000000000f1', id, 'TESTNEW', 'USD', 'USD', '2000-06-01', 'manual', '2000-06-01T00:00:00Z'
from public.exchanges where mic = 'XNYS';

select tests.ok(public.resolve_listing('XNYS', 'TESTONLY', '2000-03-01') = '00000000-0000-0000-0000-0000000001f1',
  'old ticker resolves before the change');
select tests.ok(public.resolve_listing('XNYS', 'TESTONLY', '2000-07-01') is null, 'old ticker does not resolve after the change');
select tests.ok((select instrument_id from public.instrument_listings
                 where id = public.resolve_listing('XNYS', 'TESTNEW', '2000-07-01')) = '00000000-0000-0000-0000-0000000000f1',
  'new ticker resolves to the same permanent instrument id');

-- Ticker reuse by a different instrument after the period ends is allowed; overlap is not.
insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, is_primary, source, fetched_at)
select '00000000-0000-0000-0000-0000000000f2', id, 'TESTONLY', 'USD', 'USD', '2001-01-01', false, 'manual', '2001-01-01T00:00:00Z'
from public.exchanges where mic = 'XNYS';
select tests.ok(true, 'ticker reuse after the previous period is allowed');
select tests.throws($$
  insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, is_primary, source, fetched_at)
  select '00000000-0000-0000-0000-0000000000f3', id, 'TESTONLY', 'USD', 'USD', '2000-05-01', false, 'manual', now()
  from public.exchanges where mic = 'XNYS' $$, '23P01', 'overlapping ticker on same exchange is rejected');

-- Exchange move: second primary listing may not overlap the first.
select tests.throws($$
  insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, source, fetched_at)
  select '00000000-0000-0000-0000-0000000000f2', id, 'TESTTWO', 'USD', 'USD', '2000-03-01', 'manual', now()
  from public.exchanges where mic = 'XNAS' $$, '23P01', 'two overlapping primary listings are rejected');
update public.instrument_listings set valid_to = '2000-03-01' where id = '00000000-0000-0000-0000-0000000001f2';
insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, source, fetched_at)
select '00000000-0000-0000-0000-0000000000f2', id, 'TESTTWO', 'USD', 'USD', '2000-03-01', 'manual', '2000-03-01T00:00:00Z'
from public.exchanges where mic = 'XNAS';
select tests.ok(public.resolve_listing('XNAS', 'TESTTWO', '2000-04-01') is not null
                and public.resolve_listing('XNYS', 'TESTTWO', '2000-04-01') is null, 'exchange move is tracked by date');

-- Delisting keeps the instrument and its history.
update public.instruments set delisted_on = '2000-12-31', delisting_reason = 'acquisition'
where id = '00000000-0000-0000-0000-0000000000f2';
select tests.ok((select count(*) from public.instrument_listings where instrument_id = '00000000-0000-0000-0000-0000000000f2') = 3,
  'delisted instrument keeps its listing history');
select tests.throws($$ update public.instruments set delisted_on = null where id = '00000000-0000-0000-0000-0000000000f2' $$,
  '23514', 'delisting reason without delisting date is rejected');
-- ON DELETE RESTRICT reports 23503 on PostgreSQL 16 and 23001 (restrict_violation) on newer versions.
select tests.throws($$ delete from public.instruments where id = '00000000-0000-0000-0000-0000000000f2' $$,
  '23503|23001', 'instrument with listings cannot be deleted');

-- Identifiers: ISIN format and one owner per period.
insert into public.instrument_identifiers (instrument_id, id_type, id_value, valid_from, source, fetched_at)
values ('00000000-0000-0000-0000-0000000000f1', 'isin', 'XX0000000001', '2000-01-01', 'manual', now());
select tests.throws($$ insert into public.instrument_identifiers (instrument_id, id_type, id_value, valid_from, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f2', 'isin', 'XX0000000001', '2000-02-01', 'manual', now()) $$,
  '23P01', 'same ISIN on two instruments at the same time is rejected');
select tests.throws($$ insert into public.instrument_identifiers (instrument_id, id_type, id_value, valid_from, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'isin', 'not-an-isin', '2000-01-01', 'manual', now()) $$,
  '23514', 'malformed ISIN is rejected');
select tests.throws($$ insert into public.instrument_identifiers (instrument_id, id_type, id_value, valid_from, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'provider', 'ABC', '2000-01-01', 'manual', now()) $$,
  '23514', 'provider id without provider is rejected');

-- Quote units (requirement E).
select tests.ok((select quote_divisor from public.instrument_listings where symbol = 'TESTGBX') = 100,
  'GBX listing has divisor 100');
select tests.throws($$ insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, is_primary, source, fetched_at)
  select '00000000-0000-0000-0000-0000000000f3', id, 'TESTBAD', 'GBX', 'GBX', '2000-01-01', false, 'manual', now()
  from public.exchanges where mic = 'XLON' $$, '23514', 'GBX is not accepted as a currency');
select tests.throws($$ insert into public.instrument_listings (instrument_id, exchange_id, symbol, currency, quote_unit, valid_from, is_primary, source, fetched_at)
  select '00000000-0000-0000-0000-0000000000f3', id, 'TESTBAD', 'USD', 'GBX', '2000-01-01', false, 'manual', now()
  from public.exchanges where mic = 'XNYS' $$, '23514', 'GBX quote unit on a non-GBP listing is rejected');
select tests.ok(not exists (select 1 from information_schema.columns
  where table_schema = 'public' and table_name = 'instruments' and column_name in ('symbol', 'exchange_id', 'isin')),
  'instruments no longer carries ticker, exchange or ISIN');

rollback;
