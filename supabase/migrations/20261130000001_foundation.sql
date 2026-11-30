-- AlphaDesk 0001: foundation helpers.
-- Conventions (see docs/DATA_MODEL.md):
--   * uuid primary keys (gen_random_uuid), timestamptz in UTC, created_at/updated_at.
--   * Every row of external data carries `source` and `fetched_at`.
--   * Text + CHECK constraints instead of enums, so value sets can evolve with migrations.

-- Keep updated_at current on every UPDATE.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

comment on function public.set_updated_at() is 'Trigger: sets updated_at to now() on update.';

-- Reusable domain types.
create domain public.currency_code as text
  check (value ~ '^[A-Z]{3}$');
comment on domain public.currency_code is 'ISO 4217 currency code, upper case.';

create domain public.data_source as text
  check (value in ('fmp', 'eodhd', 'sec_edgar', 'fx_provider', 'manual', 'derived'));
comment on domain public.data_source is
  'Origin of a record. Demo fixtures are never stored in the database.';

create domain public.region_code as text
  check (value in ('US', 'EUROPE'));

create domain public.score_value as numeric(6, 3)
  check (value >= 0 and value <= 100);
comment on domain public.score_value is 'Score on a 0-100 scale. NULL means not computable, never 0.';
