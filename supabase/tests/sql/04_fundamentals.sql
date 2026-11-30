-- 0011: point-in-time fundamentals and estimates (requirement B).
begin;
\ir _fixtures.sql

-- FY 2000 revenue: originally published 2001-02-15 as 100, restated 2001-06-01 as 90.
insert into public.fundamentals (id, instrument_id, metric, fiscal_year, fiscal_period, period_start, period_end, value,
  currency, published_at, filed_at, statement, source, fetched_at)
values ('00000000-0000-0000-0000-0000000007a1', '00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY',
        '2000-01-01', '2000-12-31', 100, 'USD', '2001-02-15T21:00:00Z', '2001-02-15T20:00:00Z', 'income', 'manual',
        '2001-02-16T00:00:00Z');

select tests.throws($$ insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value,
  published_at, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2000, 'FY', '2000-12-31', 1, '2000-12-30T00:00:00Z', 'manual', now()) $$,
  '23514', 'value published before its period ended is rejected');
select tests.throws($$ insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_start, period_end, value,
  published_at, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2000, 'FY', '2001-01-01', '2000-12-31', 1, '2001-02-01T00:00:00Z', 'manual', now()) $$,
  '23514', 'period start after period end is rejected');
select tests.throws($$ insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value,
  published_at, is_restatement, supersedes_id, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY', '2000-12-31', 90, '2001-06-01T00:00:00Z', true,
          '00000000-0000-0000-0000-0000000007a1', 'manual', now()) $$,
  '23514', 'restatement without a reason is rejected');
select tests.throws($$ insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value,
  published_at, is_restatement, supersedes_id, restatement_reason, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY', '2000-12-31', 90, '2001-02-01T00:00:00Z', true,
          '00000000-0000-0000-0000-0000000007a1', 'Test', 'manual', now()) $$,
  '23514', 'restatement published before the original is rejected');
select tests.throws($$ insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value,
  published_at, is_restatement, supersedes_id, restatement_reason, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'net_income', 2000, 'FY', '2000-12-31', 90, '2001-06-01T00:00:00Z', true,
          '00000000-0000-0000-0000-0000000007a1', 'Test', 'manual', now()) $$,
  '23514', 'restatement of a different metric is rejected');
select tests.throws($$ insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_end, value,
  published_at, is_restatement, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY', '2000-12-31', 90, '2001-06-01T00:00:00Z', true, 'manual', now()) $$,
  '23514', 'restatement flag without a link to the original is rejected');

insert into public.fundamentals (instrument_id, metric, fiscal_year, fiscal_period, period_start, period_end, value, currency,
  published_at, is_restatement, supersedes_id, restatement_reason, statement, source, fetched_at)
values ('00000000-0000-0000-0000-0000000000f1', 'revenue', 2000, 'FY', '2000-01-01', '2000-12-31', 90, 'USD',
        '2001-06-01T21:00:00Z', true, '00000000-0000-0000-0000-0000000007a1', 'Test: restated', 'income', 'manual',
        '2001-06-02T00:00:00Z');

select tests.ok((select count(*) from public.fundamentals_as_of('00000000-0000-0000-0000-0000000000f1', '2001-02-15T20:59:59Z')) = 0,
  'nothing is known before publication');
select tests.ok((select value from public.fundamentals_as_of('00000000-0000-0000-0000-0000000000f1', '2001-03-01T00:00:00Z')
                 where metric = 'revenue') = 100,
  'as of March 2001 the original value is returned (restatement does not leak back)');
select tests.ok((select value from public.fundamentals_as_of('00000000-0000-0000-0000-0000000000f1', '2001-07-01T00:00:00Z')
                 where metric = 'revenue') = 90,
  'after the restatement the restated value is returned');
select tests.ok((select count(*) from public.fundamentals where metric = 'revenue') = 2, 'both versions are kept');
select tests.throws($$ update public.fundamentals set value = 1 $$, '23001', 'fundamentals cannot be overwritten');
select tests.throws($$ delete from public.fundamentals $$, '23001', 'fundamentals cannot be deleted');

-- Estimates: estimate_as_of (what the consensus describes) vs available_at (when it was public).
insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period, estimate_as_of,
  available_at, mean, high, low, analyst_count, currency, source, fetched_at)
values
  ('00000000-0000-0000-0000-0000000000f1', 'eps', 2001, 'FY', '2001-01-01T00:00:00Z', '2001-01-01T00:00:00Z',
   1, 2, 0.5, 3, 'USD', 'manual', '2001-01-01T00:00:00Z'),
  -- Snapshot dated March 1 but only published April 15 (estimate_as_of earlier than available_at).
  ('00000000-0000-0000-0000-0000000000f1', 'eps', 2001, 'FY', '2001-03-01T00:00:00Z', '2001-04-15T00:00:00Z',
   2, 3, 1, 4, 'USD', 'manual', '2001-04-16T00:00:00Z');
select tests.ok((select mean from public.fundamental_estimates_as_of('00000000-0000-0000-0000-0000000000f1', '2001-02-01T00:00:00Z')) = 1,
  'estimate as of February is the January consensus');
select tests.ok((select mean from public.fundamental_estimates_as_of('00000000-0000-0000-0000-0000000000f1', '2001-03-15T00:00:00Z')) = 1,
  'estimate dated March 1 but published April 15 does not leak into a March 15 query');
select tests.ok((select mean from public.fundamental_estimates_as_of('00000000-0000-0000-0000-0000000000f1', '2001-04-14T23:59:59Z')) = 1,
  'one second before publication the older estimate is still returned');
select tests.ok((select mean from public.fundamental_estimates_as_of('00000000-0000-0000-0000-0000000000f1', '2001-04-15T00:00:00Z')) = 2,
  'from its publication time the newer estimate is returned');
select tests.ok((select count(*) from public.fundamental_estimates_as_of('00000000-0000-0000-0000-0000000000f1', '2000-12-31T00:00:00Z')) = 0,
  'nothing is returned before the first publication');
select tests.throws($$ insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period,
  estimate_as_of, mean, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2002, 'FY', '2001-01-01T00:00:00Z', 1, 'manual', '2001-01-01T00:00:00Z') $$,
  '23502', 'estimate without available_at is rejected');
select tests.throws($$ insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period,
  estimate_as_of, available_at, mean, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2002, 'FY', '2001-02-01T00:00:00Z', '2001-01-01T00:00:00Z', 1, 'manual', '2001-03-01T00:00:00Z') $$,
  '23514', 'estimate available before the time it describes is rejected');
select tests.throws($$ insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period,
  estimate_as_of, available_at, mean, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2002, 'FY', '2001-01-01T00:00:00Z', '2001-02-01T00:00:00Z', 1, 'manual', '2001-01-15T00:00:00Z') $$,
  '23514', 'estimate fetched before it was available is rejected');
select tests.throws($$ insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period,
  estimate_as_of, available_at, high, low, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2002, 'FY', '2001-01-01T00:00:00Z', '2001-01-01T00:00:00Z', 1, 2, 'manual', '2001-01-01T00:00:00Z') $$,
  '23514', 'estimate with high below low is rejected');
select tests.throws($$ insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period,
  estimate_as_of, available_at, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2002, 'FY', '2001-01-01T00:00:00Z', '2001-01-01T00:00:00Z', 'manual', '2001-01-01T00:00:00Z') $$,
  '23514', 'estimate without any value is rejected (no zero fill)');
select tests.throws($$ insert into public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period,
  estimate_as_of, available_at, mean, source, fetched_at)
  values ('00000000-0000-0000-0000-0000000000f1', 'eps', 2002, 'FY', '2001-02-01T00:00:00Z', '2001-02-01T00:00:00Z', 1, 'manual', '2001-01-01T00:00:00Z') $$,
  '23514', 'estimate observed after it was fetched is rejected');
select tests.throws($$ update public.fundamental_estimates set mean = 5 $$, '23001', 'estimates are immutable');

rollback;
