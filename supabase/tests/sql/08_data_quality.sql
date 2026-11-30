-- 0015: data-quality taxonomy and the raw-data revision trail (requirement C).
begin;
\ir _fixtures.sql

-- Data-quality events.
insert into public.data_quality_events (instrument_id, listing_id, entity, kind, severity, message, affected_date,
  record_table, record_id, detected_by, source)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', 'daily_prices', 'missing_date',
        'warning', 'Test: expected trading day has no price', '2000-01-04', null, null, 'test', 'manual');
select tests.ok(true, 'missing trading day is recorded as an event (never filled)');
select tests.throws($$ insert into public.data_quality_events (entity, kind, severity, message, detected_by)
  values ('daily_prices', 'made_up_kind', 'warning', 'x', 'test') $$, '23514', 'unknown event kind is rejected');
select tests.throws($$ insert into public.data_quality_events (entity, kind, severity, message, detected_by, record_table)
  values ('daily_prices', 'invalid_value', 'error', 'x', 'test', 'daily_prices') $$, '23514', 'record table without record id is rejected');
select tests.throws($$ update public.data_quality_events set resolved_at = now() $$, '23514', 'resolving requires a resolution');
update public.data_quality_events set resolved_at = now(), resolution = 'accepted', resolution_note = 'Test: exchange holiday';
select tests.ok(true, 'event can be resolved with a resolution');

-- Revision trail across tables.
insert into public.daily_prices (id, instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000002a1', '00000000-0000-0000-0000-0000000000f1',
        '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 10, 10, 10, 10, 100, 'USD', 'USD', 'manual',
        '2000-01-03T22:00:00Z', '2000-01-03T22:00:00Z');
insert into public.daily_prices (id, instrument_id, listing_id, trade_date, open, high, low, close, volume,
  currency, quote_unit, source, fetched_at, available_at, revision, supersedes_id, correction_reason)
values ('00000000-0000-0000-0000-0000000002a2', '00000000-0000-0000-0000-0000000000f1',
        '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 11, 11, 11, 11, 100, 'USD', 'USD', 'manual',
        '2000-01-10T12:00:00Z', '2000-01-10T12:00:00Z', 2, '00000000-0000-0000-0000-0000000002a1',
        'Test: provider re-sent corrected close');
select tests.ok((select previous_value ->> 'close' = '10.000000' and new_value ->> 'close' = '11.000000'
                    and reason like 'Test:%' and source = 'manual' and available_at = '2000-01-10T12:00:00Z'
                    and fetched_at = '2000-01-10T12:00:00Z'
                    and previous_value ->> 'available_at' is not null and previous_value ->> 'fetched_at' is not null
                 from public.raw_data_revisions where new_id = '00000000-0000-0000-0000-0000000002a2'),
  'price revision shows previous value, new value, source, fetch/availability times and reason');

insert into public.fx_rates (id, base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
values ('00000000-0000-0000-0000-0000000005a1', 'USD', 'NOK', '2000-01-03', 10, 'manual',
        '2000-01-03T18:00:00Z', '2000-01-03T16:00:00Z', '2000-01-03T17:00:00Z');
insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at,
  revision, supersedes_id, correction_reason)
values ('USD', 'NOK', '2000-01-03', 10.5, 'manual', '2000-01-04T18:00:00Z', '2000-01-03T16:00:00Z', '2000-01-04T18:00:00Z',
        2, '00000000-0000-0000-0000-0000000005a1', 'Test: corrected rate');
select tests.ok((select previous_value ->> 'rate' = '10.0000000000' and new_value ->> 'rate' = '10.5000000000'
                 from public.raw_data_revisions where record_table = 'fx_rates'), 'fx revision is in the trail');

insert into public.market_indices (id, code, name, region, currency) values
  ('00000000-0000-0000-0000-0000000009a0', 'TESTIDX', 'Synthetic test index', 'US', 'USD');
insert into public.market_index_levels (id, index_id, trade_date, close, source, fetched_at, available_at)
values ('00000000-0000-0000-0000-0000000009a1', '00000000-0000-0000-0000-0000000009a0', '2000-01-03', 100, 'manual',
        '2000-01-03T22:00:00Z', '2000-01-03T22:00:00Z');
insert into public.market_index_levels (index_id, trade_date, close, source, fetched_at, available_at, revision, supersedes_id, correction_reason)
values ('00000000-0000-0000-0000-0000000009a0', '2000-01-03', 101, 'manual', '2000-01-05T00:00:00Z', '2000-01-05T00:00:00Z',
        2, '00000000-0000-0000-0000-0000000009a1', 'Test: index close corrected');
select tests.ok((select previous_value ->> 'close' = '100.000000' and new_value ->> 'close' = '101.000000'
                 from public.raw_data_revisions where record_table = 'market_index_levels'), 'index level revision is in the trail');

insert into public.fundamentals (id, instrument_id, metric, fiscal_year, fiscal_period, period_end, value, published_at, source, fetched_at)
values ('00000000-0000-0000-0000-0000000007a1', '00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY', '2000-12-31', 100,
        '2001-02-15T21:00:00Z', 'manual', '2001-02-16T00:00:00Z');
insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value, published_at,
  is_restatement, supersedes_id, restatement_reason, source, fetched_at)
values ('00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY', '2000-12-31', 90, '2001-06-01T21:00:00Z', true,
        '00000000-0000-0000-0000-0000000007a1', 'Test: restated', 'manual', '2001-06-02T00:00:00Z');
select tests.ok((select previous_value ->> 'value' = '100.000000' and new_value ->> 'value' = '90.000000'
                    and reason = 'Test: restated' and available_at = '2001-06-01T21:00:00Z'
                 from public.raw_data_revisions where record_table = 'fundamentals'), 'fundamental restatement is in the trail');
select tests.ok((select count(*) from public.raw_data_revisions) = 4, 'trail lists exactly the four corrections');

rollback;
