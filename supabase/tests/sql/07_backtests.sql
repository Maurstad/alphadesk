-- 0014: backtest run records (constraints; RLS in 99_rls.sql). No calculations, no results data.
begin;
\ir _fixtures.sql

insert into public.backtest_runs (id, user_id, model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end)
values ('00000000-0000-0000-0000-0000000008a1', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000e1',
        'Test run', '{"test": true}', '2000-01-01', '2000-06-30', '2000-07-01', '2000-12-31');
select tests.ok((select status = 'draft' and execution_lag_days = 1 and config_hash = md5('{"test": true}'::jsonb::text)
                 from public.backtest_runs), 'new run is a draft with next-day execution and a config hash');

select tests.throws($$ insert into public.backtest_runs (user_id, model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end)
  values ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000e1', 'Overlap', '{}',
          '2000-01-01', '2000-06-30', '2000-06-01', '2000-12-31') $$, '23514', 'out-of-sample overlapping in-sample is rejected');
select tests.throws($$ insert into public.backtest_runs (user_id, model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end)
  values ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000e1', 'Reversed', '{}',
          '2000-06-30', '2000-01-01', '2000-07-01', '2000-12-31') $$, '23514', 'reversed in-sample period is rejected');
select tests.throws($$ insert into public.backtest_runs (user_id, model_version_id, name, config, in_sample_start, in_sample_end,
  out_of_sample_start, out_of_sample_end, execution_lag_days)
  values ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000e1', 'Same day', '{}',
          '2000-01-01', '2000-06-30', '2000-07-01', '2000-12-31', 0) $$, '23514', 'same-day execution (look-ahead) is rejected');
select tests.throws($$ update public.backtest_runs set results = '{}' $$, '23514', 'results on an unfinished run are rejected');
select tests.throws($$ update public.backtest_runs set status = 'succeeded', results = '{}' $$, '23514',
  'succeeded run without data cutoff and code reference is rejected');
select tests.throws($$ update public.backtest_runs set status = 'failed' $$, '23514', 'failed run without an error is rejected');

update public.backtest_runs set status = 'succeeded', results = '{"test": true}', data_cutoff_at = '2001-01-01T00:00:00Z',
  code_ref = 'test', started_at = '2001-01-01T00:00:00Z', finished_at = '2001-01-01T00:01:00Z';
select tests.ok(true, 'complete succeeded run is accepted');
select tests.throws($$ update public.backtest_runs set name = 'renamed' $$, '23001', 'finished run cannot be changed');

rollback;
