-- 0009: raw prices (immutable + auditable corrections), adjusted series (PIT), trading calendar.
begin;
\ir _fixtures.sql

insert into public.daily_prices (id, instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000002a1', '00000000-0000-0000-0000-0000000000f1',
        '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 10, 10, 10, 10, 100, 'USD', 'USD', 'manual',
        '2000-01-03T22:00:00Z', '2000-01-03T22:00:00Z');
select tests.ok(true, 'valid raw price is accepted');

-- Duplicates and invalid values.
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 10, 10, 10, 10, 100,
          'USD', 'USD', 'manual', now(), now()) $$, '23505', 'duplicate price for listing/date/source is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 9, 11, 10, 100,
          'USD', 'USD', 'manual', now(), now()) $$, '23514', 'high below low is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', -1, 10, 10, 10, 100,
          'USD', 'USD', 'manual', now(), now()) $$, '23514', 'negative price is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 10, 10, 10, -5,
          'USD', 'USD', 'manual', now(), now()) $$, '23514', 'negative volume is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', null, 10, 10, 10, 1,
          'USD', 'USD', 'manual', now(), now()) $$, '23502', 'missing price is rejected (never filled)');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 10, 10, 10, 1,
          'USD', 'USD', 'manual', '2000-01-01T00:00:00Z', '2000-01-01T00:00:00Z') $$, '23514',
  'price available before its trading day is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 10, 10, 10, 1,
          'USD', 'USD', 'manual', now(), now()) $$, '23503', 'price listing must belong to the same instrument');

-- GBX vs GBP (requirement E).
insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000001f3', '2000-01-04',
        1000, 1000, 1000, 1000, 1, 'GBP', 'GBX', 'manual', '2000-01-04T18:00:00Z', '2000-01-04T18:00:00Z');
select tests.ok((select quote_divisor from public.daily_prices where listing_id = '00000000-0000-0000-0000-0000000001f3') = 100,
  'GBX price keeps pence and divisor 100');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000001f3', '2000-01-05', 10, 10, 10, 10, 1,
          'GBP', 'GBP', 'manual', now(), now()) $$, '23514', 'GBP-quoted price on a GBX listing is rejected');

-- Raw data cannot be overwritten or deleted.
select tests.throws($$ update public.daily_prices set close = 11 where id = '00000000-0000-0000-0000-0000000002a1' $$,
  '23001', 'raw price update is rejected');
select tests.throws($$ delete from public.daily_prices where id = '00000000-0000-0000-0000-0000000002a1' $$,
  '23001', 'raw price delete is rejected');

-- Auditable correction (requirement C).
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at, revision, supersedes_id)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 11, 11, 11, 11, 100,
          'USD', 'USD', 'manual', now(), now(), 2, '00000000-0000-0000-0000-0000000002a1') $$, '23514',
  'correction without reason is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at, revision, supersedes_id, correction_reason)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-05', 11, 11, 11, 11, 100,
          'USD', 'USD', 'manual', now(), now(), 2, '00000000-0000-0000-0000-0000000002a1', 'x') $$, '23514',
  'correction that changes the trade date is rejected');
insert into public.daily_prices (id, instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at, revision, supersedes_id, correction_reason)
values ('00000000-0000-0000-0000-0000000002a2', '00000000-0000-0000-0000-0000000000f1',
        '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 11, 11, 11, 11, 100, 'USD', 'USD', 'manual',
        '2000-01-10T12:00:00Z', '2000-01-10T12:00:00Z', 2, '00000000-0000-0000-0000-0000000002a1',
        'Test: provider re-sent corrected close');
select tests.ok(not (select is_current from public.daily_prices where id = '00000000-0000-0000-0000-0000000002a1')
                and (select is_current from public.daily_prices where id = '00000000-0000-0000-0000-0000000002a2'),
  'correction retires the previous revision and keeps it');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at, revision, supersedes_id, correction_reason)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 12, 12, 12, 12, 100,
          'USD', 'USD', 'manual', now(), now(), 2, '00000000-0000-0000-0000-0000000002a1', 'again') $$, '23514',
  'only the current revision can be corrected');

-- Point in time: before the correction was known, the original value is returned.
select tests.ok((select close from public.daily_prices_as_of('00000000-0000-0000-0000-0000000001f1', '2000-01-05', '2000-01-05T00:00:00Z')) = 10,
  'PIT query before correction returns the original price');
select tests.ok((select close from public.daily_prices_as_of('00000000-0000-0000-0000-0000000001f1', '2000-01-31', '2000-01-31T00:00:00Z')) = 11,
  'PIT query after correction returns the corrected price');
select tests.ok((select count(*) from public.daily_prices_as_of('00000000-0000-0000-0000-0000000001f1', '2000-01-02', '2000-12-31T00:00:00Z')) = 0,
  'PIT query never returns prices after as_of_date');

-- Corporate actions and adjusted series (requirement A).
insert into public.corporate_actions (id, instrument_id, action_type, ex_date, split_ratio, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000003a1', '00000000-0000-0000-0000-0000000000f1', 'split', '2000-01-04', 2,
        'manual', '2000-01-02T00:00:00Z', '2000-01-02T00:00:00Z'),
       ('00000000-0000-0000-0000-0000000003a2', '00000000-0000-0000-0000-0000000000f1', 'split', '2000-03-01', 2,
        'manual', '2000-02-15T00:00:00Z', '2000-02-15T00:00:00Z');
insert into public.price_adjustment_series (id, listing_id, adjustment_type, as_of_date, knowledge_cutoff_at, model_version_id)
values ('00000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000001f1', 'split', '2000-01-31',
        '2000-01-31T23:00:00Z', '00000000-0000-0000-0000-0000000000e1');
insert into public.price_adjustment_series_actions values
  ('00000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000003a1');
select tests.ok(true, 'series as of Jan 31 may apply a split known on Jan 2');
select tests.throws($$ insert into public.price_adjustment_series_actions values
  ('00000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000003a2') $$, '23514',
  'series as of Jan 31 cannot apply a split announced in February (look-ahead)');
insert into public.adjusted_prices (series_id, daily_price_id, trade_date, open, high, low, close, cumulative_factor)
values ('00000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000002a2', '2000-01-03', 5.5, 5.5, 5.5, 5.5, 0.5);
select tests.ok((select close from public.daily_prices where id = '00000000-0000-0000-0000-0000000002a2') = 11,
  'adjusted series does not change the raw price');
select tests.throws($$ insert into public.price_adjustment_series (listing_id, adjustment_type, as_of_date, knowledge_cutoff_at, model_version_id)
  values ('00000000-0000-0000-0000-0000000001f1', 'dividend', '2000-01-31', '2000-01-31T23:00:00Z', '00000000-0000-0000-0000-0000000000e1') $$,
  '23514', 'unknown adjustment type is rejected');
insert into public.price_adjustment_series (id, listing_id, adjustment_type, as_of_date, knowledge_cutoff_at, model_version_id)
values ('00000000-0000-0000-0000-0000000004a2', '00000000-0000-0000-0000-0000000001f1', 'total_return', '2000-01-05',
        '2000-01-05T23:00:00Z', '00000000-0000-0000-0000-0000000000e1');
select tests.throws($$ insert into public.adjusted_prices (series_id, daily_price_id, trade_date, open, high, low, close, cumulative_factor)
  values ('00000000-0000-0000-0000-0000000004a2', '00000000-0000-0000-0000-0000000002a2', '2000-01-03', 11, 11, 11, 11, 1) $$,
  '23514', 'series as of Jan 5 cannot use a correction published Jan 10 (look-ahead)');
select tests.throws($$ update public.adjusted_prices set close = 1 $$, '23001', 'adjusted prices are immutable');

-- Corporate action correction keeps history.
insert into public.corporate_actions (instrument_id, action_type, ex_date, split_ratio, source, fetched_at, available_at,
  revision, supersedes_id, correction_reason)
values ('00000000-0000-0000-0000-0000000000f1', 'split', '2000-03-01', 3, 'manual', '2000-02-20T00:00:00Z',
        '2000-02-20T00:00:00Z', 2, '00000000-0000-0000-0000-0000000003a2', 'Test: ratio corrected');
select tests.ok((select count(*) from public.corporate_actions where ex_date = '2000-03-01') = 2
                and (select count(*) from public.corporate_actions where ex_date = '2000-03-01' and is_current) = 1,
  'corporate action correction keeps both revisions');

-- Trading calendar (fixture week 2000-01-03..10 is loaded in _fixtures.sql).
select tests.throws($$ insert into public.exchange_trading_days (exchange_id, trade_date, is_open, session_close_at, source, fetched_at)
  select id, '2000-01-03', true, '2000-01-03T21:00:00Z', 'manual', now() from public.exchanges where mic = 'XNYS' $$, '23505',
  'duplicate calendar day is rejected');
select tests.throws($$ insert into public.exchange_trading_days (exchange_id, trade_date, is_open, is_early_close, source, fetched_at)
  select id, '2000-01-15', false, true, 'manual', now() from public.exchanges where mic = 'XNYS' $$, '23514',
  'closed day cannot have an early close');
select tests.throws($$ insert into public.exchange_trading_days (exchange_id, trade_date, is_open, source, fetched_at)
  select id, '2000-01-17', true, 'manual', now() from public.exchanges where mic = 'XNYS' $$, '23514',
  'open session without a close time is rejected (0018)');

-- Price availability vs the exchange session close (0018).
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 10, 10, 10, 1,
          'USD', 'USD', 'manual', '2000-01-04T22:00:00Z', '2000-01-04T20:59:59Z') $$, '23514',
  'NYSE price available before the 21:00Z close is rejected (passes the old midnight-UTC check)');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 10, 10, 10, 1,
          'USD', 'USD', 'manual', '2000-01-04T22:00:00Z', '2000-01-04T16:45:00Z') $$, '23514',
  'NYSE price available at London close time is rejected (timezone matters)');
insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 10, 10, 10, 10, 1,
        'USD', 'USD', 'manual', '2000-01-04T22:00:00Z', '2000-01-04T21:00:00Z');
select tests.ok(true, 'NYSE price available exactly at the session close is accepted');
insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000001f3', '2000-01-05', 1000, 1000, 1000, 1000, 1,
        'GBP', 'GBX', 'manual', '2000-01-05T17:00:00Z', '2000-01-05T16:30:00Z');
select tests.ok(true, 'LSE price available at the 16:30Z London close is accepted');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f3', '00000000-0000-0000-0000-0000000001f3', '2000-01-06', 1000, 1000, 1000, 1000, 1,
          'GBP', 'GBX', 'manual', '2000-01-06T17:00:00Z', '2000-01-06T16:29:59Z') $$, '23514',
  'LSE price available before the London close is rejected');
insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-07', 10, 10, 10, 10, 1,
        'USD', 'USD', 'manual', '2000-01-07T19:00:00Z', '2000-01-07T18:00:00Z');
select tests.ok(true, 'early-close session: price available at the early close is accepted');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-08', 10, 10, 10, 10, 1,
          'USD', 'USD', 'manual', now(), now()) $$, '23514', 'price on a closed day (Saturday) is rejected');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-02-01', 10, 10, 10, 10, 1,
          'USD', 'USD', 'manual', now(), now()) $$, '23514', 'price without a calendar entry is rejected (cannot be verified)');
select tests.throws($$ insert into public.daily_prices (instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at, revision, supersedes_id, correction_reason)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 11, 11, 11, 11, 1,
          'USD', 'USD', 'manual', '2000-01-04T20:00:00Z', '2000-01-04T20:00:00Z', 2,
          (select id from public.daily_prices where trade_date = '2000-01-04' and listing_id = '00000000-0000-0000-0000-0000000001f1'),
          'Test: early correction') $$, '23514', 'a correction is also bound by the session close');

-- Execution lag in trading sessions (0018).
select tests.ok(public.nth_trading_session_after((select id from public.exchanges where mic = 'XNYS'), '2000-01-07', 1) = '2000-01-10',
  'Friday-close signal with lag 1 executes Monday, not Saturday or Sunday');
select tests.ok(public.nth_trading_session_after((select id from public.exchanges where mic = 'XNYS'), '2000-01-03', 1) = '2000-01-04',
  'Monday-close signal with lag 1 executes Tuesday');
select tests.ok(public.nth_trading_session_after((select id from public.exchanges where mic = 'XNYS'), '2000-01-06', 2) = '2000-01-10',
  'lag 2 from Thursday skips the weekend');
select tests.ok(public.nth_trading_session_after((select id from public.exchanges where mic = 'XNYS'), '2000-01-10', 1) is null,
  'beyond the loaded calendar the session is unknown (NULL, never guessed)');
select tests.throws($$ select public.nth_trading_session_after((select id from public.exchanges where mic = 'XNYS'), '2000-01-03', 0) $$,
  '22023', 'lag below one session is rejected');

rollback;
