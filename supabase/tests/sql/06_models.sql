-- 0013: model history and reproducible outputs (requirement D).
begin;
\ir _fixtures.sql

-- Model version lifecycle.
select tests.throws($$ update public.model_versions set parameters = '{"test": 2}' where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23001', 'model parameters cannot be edited');
select tests.throws($$ update public.model_versions set description = 'changed' where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23001', 'model description cannot be edited');
select tests.throws($$ update public.model_versions set status = 'active' where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23514', 'activation requires activated_at');
update public.model_versions set status = 'active', activated_at = '2000-01-01T00:00:00Z'
where id = '00000000-0000-0000-0000-0000000000e1';
select tests.ok(true, 'draft -> active is allowed');
select tests.throws($$ update public.model_versions set status = 'draft', activated_at = null where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23514', 'active -> draft is rejected');
select tests.throws($$ update public.model_versions set activated_at = '2000-01-02T00:00:00Z' where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23001', 'activation time cannot be rewritten');
select tests.throws($$ delete from public.model_versions where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23001', 'model versions cannot be deleted');
select tests.throws($$ insert into public.model_versions (model_key, version, description, parameters)
  values ('test_model', 'v1-copy', 'same config', '{"test": 1}') $$, '23505', 'identical configuration cannot be registered twice');

insert into public.model_versions (id, model_key, version, description, parameters, parent_version_id)
values ('00000000-0000-0000-0000-0000000000e2', 'test_model', 'v2', 'Test-only successor', '{"test": 2}',
        '00000000-0000-0000-0000-0000000000e1');
select tests.ok((select parent_version_id from public.model_versions where id = '00000000-0000-0000-0000-0000000000e2')
                = '00000000-0000-0000-0000-0000000000e1'
                and (select config_hash from public.model_versions where id = '00000000-0000-0000-0000-0000000000e2') = md5('{"test": 2}'::jsonb::text),
  'new version records its parent and configuration hash');
update public.model_versions set status = 'retired', retired_at = '2000-02-01T00:00:00Z'
where id = '00000000-0000-0000-0000-0000000000e1';
select tests.ok(true, 'active -> retired is allowed');
select tests.throws($$ update public.model_versions set status = 'active', retired_at = null where id = '00000000-0000-0000-0000-0000000000e1' $$,
  '23514', 'retired -> active is rejected');

-- Weight validation (pure function, no data).
select tests.ok(public.valid_composite_weights('{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.05}'),
  'default weights are valid');
select tests.ok(not public.valid_composite_weights('{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10}'),
  'missing module is invalid');
select tests.ok(not public.valid_composite_weights('{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.06}'),
  'weights not summing to 1 are invalid');
select tests.ok(not public.valid_composite_weights('{"trend":0.35,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":-0.05}'),
  'negative weight is invalid');
select tests.ok(not public.valid_composite_weights('{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.05,"extra":0}'),
  'unknown module is invalid');

-- Stock scores keep weights, fundamental weight and data cutoff. Score values are test-only.
insert into public.stock_scores (as_of_date, instrument_id, model_version_id, weights, fundamental_weight, data_cutoff_at)
values ('2000-01-03', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2',
        '{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.05}',
        0.15, '2000-01-03T23:00:00Z');
insert into public.stock_scores (as_of_date, instrument_id, model_version_id, weights, fundamental_weight, data_cutoff_at)
values ('2000-01-03', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2',
        '{"trend":0.235294,"momentum":0.235294,"relative_strength":0.188235,"fundamental_quality":0.20,"volume":0.094118,"risk_quality":0.047059}',
        0.20, '2000-01-03T23:00:00Z');
select tests.ok((select count(*) from public.stock_scores) = 2, 'scores with two fundamental weights are stored side by side');
select tests.throws($$ insert into public.stock_scores (as_of_date, instrument_id, model_version_id, weights, fundamental_weight, data_cutoff_at)
  values ('2000-01-04', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2',
    '{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.05}', 0.20, '2000-01-04T23:00:00Z') $$,
  '23514', 'fundamental_weight must match the stored weights');
select tests.throws($$ insert into public.stock_scores (as_of_date, instrument_id, model_version_id, weights, fundamental_weight, data_cutoff_at)
  values ('2000-01-04', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2',
    '{"trend":0.10,"momentum":0.10,"relative_strength":0.10,"fundamental_quality":0.60,"volume":0.05,"risk_quality":0.05}', 0.60, '2000-01-04T23:00:00Z') $$,
  '23514', 'fundamental weight above 50 % is rejected');
select tests.throws($$ insert into public.stock_scores (as_of_date, instrument_id, model_version_id, weights, fundamental_weight, data_cutoff_at)
  values ('2000-01-04', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2',
    '{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.05}', 0.15, '2000-01-08T23:00:00Z') $$,
  '23514', 'data cutoff long after as_of_date is rejected');
select tests.throws($$ insert into public.stock_scores (as_of_date, instrument_id, model_version_id, weights, fundamental_weight, data_cutoff_at)
  values ('2000-01-04', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2',
    '{"trend":0.25,"momentum":0.25,"relative_strength":0.20,"fundamental_quality":0.15,"volume":0.10,"risk_quality":0.05}', 0.15, '2000-01-03T23:00:00Z') $$,
  '23514', 'data cutoff before as_of_date is rejected');
select tests.throws($$ update public.stock_scores set composite = 1 $$, '23001', 'stored scores are immutable');
select tests.throws($$ delete from public.stock_scores $$, '23001', 'stored scores cannot be deleted');

-- Other outputs carry a data cutoff and are immutable.
insert into public.universe_snapshots (as_of_date, instrument_id, model_version_id, is_eligible, exclusion_reasons, data_cutoff_at)
values ('2000-01-03', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2', false, '{test_only}',
        '2000-01-03T23:00:00Z');
select tests.throws($$ update public.universe_snapshots set is_eligible = true, exclusion_reasons = '{}' $$, '23001', 'universe snapshots are immutable');
insert into public.market_regimes (as_of_date, region, model_version_id, regime, data_cutoff_at)
values ('2000-01-03', 'US', '00000000-0000-0000-0000-0000000000e2', 'test_only', '2000-01-03T23:00:00Z');
select tests.throws($$ delete from public.market_regimes $$, '23001', 'market regimes are immutable');
insert into public.trade_signals (as_of_date, instrument_id, model_version_id, signal_type, data_cutoff_at)
values ('2000-01-03', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000e2', 'watch', '2000-01-03T23:00:00Z');
select tests.throws($$ update public.trade_signals set signal_type = 'buy_candidate' $$, '23001', 'trade signals are immutable');

rollback;
