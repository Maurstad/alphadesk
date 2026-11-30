-- 0010: FX rate revisions and traceable currency conversions (requirement E).
begin;
\ir _fixtures.sql

insert into public.fx_rates (id, base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
values ('00000000-0000-0000-0000-0000000005a1', 'USD', 'NOK', '2000-01-03', 10, 'manual',
        '2000-01-03T18:00:00Z', '2000-01-03T16:00:00Z', '2000-01-03T17:00:00Z');

select tests.throws($$ insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
  values ('GBX', 'NOK', '2000-01-03', 1, 'manual', now(), '2000-01-03T16:00:00Z', '2000-01-03T17:00:00Z') $$, '23514',
  'GBX is a quote unit, not a currency: rejected in fx_rates');
select tests.throws($$ insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
  values ('EUR', 'NOK', '2000-01-03', 8, 'manual', now(), '2000-01-03T16:00:00Z', '2000-01-03T15:00:00Z') $$, '23514',
  'rate cannot be available before it was observed');
select tests.throws($$ insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
  values ('EUR', 'NOK', '2000-01-03', 8, 'manual', now(), '2000-02-03T16:00:00Z', '2000-02-03T17:00:00Z') $$, '23514',
  'observation time must belong to the rate date');
select tests.throws($$ insert into public.fx_rates (base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at)
  values ('USD', 'NOK', '2000-01-03', 11, 'manual', now(), '2000-01-03T16:00:00Z', '2000-01-03T17:00:00Z') $$, '23505',
  'duplicate current rate without a correction is rejected');
select tests.throws($$ update public.fx_rates set rate = 11 $$, '23001', 'fx rates cannot be overwritten');
select tests.throws($$ delete from public.fx_rates $$, '23001', 'fx rates cannot be deleted');

-- Correction keeps the original.
insert into public.fx_rates (id, base_currency, quote_currency, rate_date, rate, source, fetched_at, observed_at, available_at,
  revision, supersedes_id, correction_reason)
values ('00000000-0000-0000-0000-0000000005a2', 'USD', 'NOK', '2000-01-03', 10.5, 'manual',
        '2000-01-04T18:00:00Z', '2000-01-03T16:00:00Z', '2000-01-04T18:00:00Z', 2, '00000000-0000-0000-0000-0000000005a1',
        'Test: corrected rate');
select tests.ok((select count(*) from public.fx_rates where rate_date = '2000-01-03') = 2
                and not (select is_current from public.fx_rates where id = '00000000-0000-0000-0000-0000000005a1'),
  'fx correction keeps the original revision');

-- Conversions.
insert into public.fx_conversions (id, purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  fx_rate_id, rate_observed_at, rate_source)
values ('00000000-0000-0000-0000-0000000006a1', 'valuation', '2000-01-03', 'USD', 'NOK', 100, 1000, 10,
        '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'manual');
select tests.ok((select r.source = 'manual' and r.observed_at = '2000-01-03T16:00:00Z' and r.rate = 10
                 from public.fx_conversions c join public.fx_rates r on r.id = c.fx_rate_id
                 where c.id = '00000000-0000-0000-0000-0000000006a1'),
  'conversion traces to the exact rate, source and observation time');
insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  rate_inverted, fx_rate_id, rate_observed_at, rate_source)
values ('valuation', '2000-01-03', 'NOK', 'USD', 1000, 100, 0.1, true,
        '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'manual');
select tests.ok(true, 'inverted conversion using the stored rate is accepted');
insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate, rate_source)
values ('valuation', '2000-01-03', 'NOK', 'NOK', 5, 5, 1, 'derived');
select tests.ok(true, 'same-currency identity conversion is accepted');

select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  fx_rate_id, rate_observed_at, rate_source)
  values ('valuation', '2000-01-03', 'USD', 'NOK', 100, 1050, 10.5, '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'manual') $$,
  '23514', 'rate that differs from the referenced fx rate is rejected');
select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  fx_rate_id, rate_observed_at, rate_source)
  values ('valuation', '2000-01-03', 'USD', 'NOK', 100, 999, 10, '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'manual') $$,
  '23514', 'converted amount must equal amount times rate');
select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  fx_rate_id, rate_observed_at, rate_source)
  values ('valuation', '2000-01-03', 'USD', 'NOK', 100, 1000, 10, '00000000-0000-0000-0000-0000000005a1', '2000-01-03T12:00:00Z', 'manual') $$,
  '23514', 'observation time must match the referenced fx rate');
select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate,
  fx_rate_id, rate_observed_at, rate_source)
  values ('valuation', '2000-01-03', 'USD', 'NOK', 100, 1000, 10, '00000000-0000-0000-0000-0000000005a1', '2000-01-03T16:00:00Z', 'eodhd') $$,
  '23514', 'source must match the referenced fx rate');
select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate, rate_source)
  values ('valuation', '2000-01-03', 'USD', 'NOK', 100, 1000, 10, 'eodhd') $$,
  '23514', 'conversion without a stored rate or user-entered rate is rejected');
select tests.throws($$ insert into public.fx_conversions (purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate, rate_source)
  values ('valuation', '2000-01-03', 'GBX', 'GBP', 100, 1, 0.01, 'derived') $$,
  '23514', 'GBX is not accepted as a conversion currency');
select tests.throws($$ update public.fx_conversions set to_amount = 0 $$, '23001', 'conversions are immutable');

-- A user-entered broker rate is allowed only as a private record.
insert into public.fx_conversions (owner_user_id, purpose, conversion_date, from_currency, to_currency, from_amount, to_amount, rate, rate_source)
values ('00000000-0000-0000-0000-00000000000a', 'trade', '2000-01-03', 'USD', 'NOK', 100, 1020, 10.2, 'manual');
select tests.ok(true, 'user-entered broker rate is accepted for that user');

rollback;
