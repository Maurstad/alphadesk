-- 0016: per-user settings (Fundamental Quality weight, D-017). RLS in 99_rls.sql.
begin;
\ir _fixtures.sql

insert into public.user_settings (user_id) values ('00000000-0000-0000-0000-00000000000a');
select tests.ok((select fundamental_weight from public.user_settings) = 0.15, 'default fundamental weight is 15 %');
update public.user_settings set fundamental_weight = 0.50;
select tests.ok(true, '50 % is allowed');
update public.user_settings set fundamental_weight = 0;
select tests.ok(true, '0 % is allowed');
select tests.throws($$ update public.user_settings set fundamental_weight = 0.51 $$, '23514', 'above 50 % is rejected');
select tests.throws($$ update public.user_settings set fundamental_weight = -0.01 $$, '23514', 'negative weight is rejected');
select tests.throws($$ update public.user_settings set fundamental_weight = null $$, '23502', 'missing weight is rejected');
select tests.throws($$ insert into public.user_settings (user_id) values ('00000000-0000-0000-0000-00000000000a') $$, '23505',
  'one settings row per user');

rollback;
