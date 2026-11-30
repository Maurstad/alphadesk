-- 0012: technical indicator storage.
begin;
\ir _fixtures.sql

insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key, parameters, price_basis, value,
  model_version_id, data_cutoff_at)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 'sma',
        '{"window": 20}', 'split', 10, '00000000-0000-0000-0000-0000000000e1', '2000-01-03T23:00:00Z');
select tests.ok((select parameters_hash = md5('{"window": 20}'::jsonb::text) from public.technical_indicators), 'parameters hash is derived');

insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key, parameters, price_basis, value,
  model_version_id, data_cutoff_at)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 'sma',
        '{"window": 20}', 'total_return', 10, '00000000-0000-0000-0000-0000000000e1', '2000-01-03T23:00:00Z');
select tests.ok(true, 'same indicator on a different price basis is stored separately');

select tests.throws($$ insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key, parameters,
  price_basis, value, model_version_id, data_cutoff_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-03', 'sma', '{"window": 20}',
          'split', 11, '00000000-0000-0000-0000-0000000000e1', '2000-01-03T23:00:00Z') $$, '23505', 'duplicate indicator value is rejected');
select tests.throws($$ insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key,
  price_basis, value, model_version_id, data_cutoff_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 'rsi',
          'raw', null, '00000000-0000-0000-0000-0000000000e1', '2000-01-04T23:00:00Z') $$, '23514', 'missing value without a reason is rejected');
insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key, price_basis, value, missing_reason,
  model_version_id, data_cutoff_at)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-04', 'rsi', 'raw', null,
        'insufficient history', '00000000-0000-0000-0000-0000000000e1', '2000-01-04T23:00:00Z');
select tests.ok(true, 'missing value with a reason is stored as NULL');
select tests.throws($$ insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key,
  price_basis, value, model_version_id, data_cutoff_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-05', 'rsi',
          'raw', 50, '00000000-0000-0000-0000-0000000000e1', '2000-01-04T23:00:00Z') $$, '23514', 'data cutoff before the trade date is rejected');
select tests.throws($$ insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key,
  price_basis, value, model_version_id, data_cutoff_at)
  values ('00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-0000000001f1', '2000-01-05', 'rsi',
          'raw', 50, '00000000-0000-0000-0000-0000000000e1', '2000-01-05T23:00:00Z') $$, '23503', 'listing of another instrument is rejected');
select tests.throws($$ insert into public.technical_indicators (instrument_id, listing_id, trade_date, indicator_key,
  price_basis, value, model_version_id, data_cutoff_at)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000001f1', '2000-01-05', 'rsi',
          'adjusted', 50, '00000000-0000-0000-0000-0000000000e1', '2000-01-05T23:00:00Z') $$, '23514', 'unknown price basis is rejected');
select tests.throws($$ update public.technical_indicators set value = 1 $$, '23001', 'indicator values are immutable');
select tests.throws($$ delete from public.technical_indicators $$, '23001', 'indicator values cannot be deleted');

rollback;
