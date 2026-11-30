-- Test helpers (test-only schema). Loaded once per run before the test files.
create schema if not exists tests;
grant usage on schema tests to anon, authenticated, service_role;

create or replace function tests.ok(p_condition boolean, p_message text)
returns void language plpgsql as $$
begin
  if p_condition is distinct from true then
    raise exception 'FAIL: %', p_message;
  end if;
  raise notice 'ok - %', p_message;
end;
$$;

-- Run p_sql as the current role and require it to fail with SQLSTATE p_state (or any error if null).
-- p_state may list alternatives separated by '|' where PostgreSQL versions differ.
create or replace function tests.throws(p_sql text, p_state text, p_message text)
returns void language plpgsql as $$
declare
  got text;
begin
  begin
    execute p_sql;
  exception when others then
    got := sqlstate;
  end;
  if got is null then
    raise exception 'FAIL: % (statement succeeded, expected error %)', p_message, coalesce(p_state, 'any');
  end if;
  if p_state is not null and not (got = any (string_to_array(p_state, '|'))) then
    raise exception 'FAIL: % (expected SQLSTATE %, got %)', p_message, p_state, got;
  end if;
  raise notice 'ok - %', p_message;
end;
$$;

create or replace function tests.as_user(p_user uuid)
returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
end;
$$;

grant execute on all functions in schema tests to anon, authenticated, service_role;
