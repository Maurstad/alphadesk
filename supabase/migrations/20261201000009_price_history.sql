-- AlphaDesk 0009: auditable price history, adjusted series and trading calendars.
--
-- Raw market data is append-only. A correction is a NEW row that names the row it supersedes
-- (`supersedes_id`), carries `revision = previous + 1` and a `correction_reason`. The previous
-- row stays, flagged `is_current = false`. Nothing else may ever be updated or deleted.

-- Generic guards ---------------------------------------------------------------------------

-- Block UPDATE/DELETE entirely (append-only tables).
create or replace function public.forbid_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception '% on %.% is not allowed: rows are append-only', tg_op, tg_table_schema, tg_table_name
    using errcode = 'restrict_violation';
end;
$$;

-- Allow only `is_current: true -> false` (done by the supersede trigger); block everything else.
create or replace function public.forbid_mutation_except_supersede()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  -- Generated columns are not yet computed in NEW inside a BEFORE trigger; compare the rest.
  ignored text[] := array['is_current'] || coalesce((
    select array_agg(a.attname::text)
    from pg_catalog.pg_attribute a
    where a.attrelid = tg_relid and a.attgenerated <> '' and a.attnum > 0 and not a.attisdropped
  ), array[]::text[]);
begin
  if tg_op = 'DELETE' then
    raise exception 'DELETE on %.% is not allowed: record a correction instead', tg_table_schema, tg_table_name
      using errcode = 'restrict_violation';
  end if;
  if (to_jsonb(new) - ignored) is distinct from (to_jsonb(old) - ignored)
     or not (old.is_current and not new.is_current) then
    raise exception 'UPDATE on %.% is not allowed: record a correction instead', tg_table_schema, tg_table_name
      using errcode = 'restrict_violation';
  end if;
  return new;
end;
$$;

-- On INSERT of a correction: verify it targets the current row with the same natural key, then
-- retire that row. Trigger arguments are the natural-key column names.
create or replace function public.apply_supersede()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  prev jsonb;
  cur jsonb := to_jsonb(new);
  key_col text;
begin
  if new.supersedes_id is null then
    if new.revision <> 1 then
      raise exception 'revision must be 1 for a new record' using errcode = 'check_violation';
    end if;
    return new;
  end if;

  execute format('select to_jsonb(t) from %I.%I t where t.id = $1 for update', tg_table_schema, tg_table_name)
    into prev using new.supersedes_id;
  if prev is null then
    raise exception 'superseded row % not found', new.supersedes_id using errcode = 'foreign_key_violation';
  end if;
  if not (prev ->> 'is_current')::boolean then
    raise exception 'only the current revision can be corrected' using errcode = 'check_violation';
  end if;
  foreach key_col in array tg_argv loop
    if (prev -> key_col) is distinct from (cur -> key_col) then
      raise exception 'correction must keep key column % unchanged', key_col using errcode = 'check_violation';
    end if;
  end loop;
  if new.revision <> (prev ->> 'revision')::int + 1 then
    raise exception 'revision must be % for this correction', (prev ->> 'revision')::int + 1
      using errcode = 'check_violation';
  end if;
  if new.correction_reason is null or length(trim(new.correction_reason)) = 0 then
    raise exception 'correction_reason is required' using errcode = 'check_violation';
  end if;

  execute format('update %I.%I set is_current = false where id = $1', tg_table_schema, tg_table_name)
    using new.supersedes_id;
  new.is_current := true;
  return new;
end;
$$;

-- daily_prices ----------------------------------------------------------------------------

alter table public.daily_prices
  add column listing_id uuid not null,
  add column quote_unit text not null,
  add column quote_divisor smallint generated always as (public.quote_unit_divisor(quote_unit)) stored,
  add column available_at timestamptz not null,
  add column revision integer not null default 1 check (revision >= 1),
  add column supersedes_id uuid references public.daily_prices (id),
  add column is_current boolean not null default true,
  add column correction_reason text,
  add constraint daily_prices_listing_fk foreign key (listing_id, instrument_id)
    references public.instrument_listings (id, instrument_id),
  add constraint daily_prices_quote_unit check (public.valid_quote_unit(currency, quote_unit)),
  add constraint daily_prices_revision_chain check ((revision = 1) = (supersedes_id is null)),
  add constraint daily_prices_available_after_close check (available_at >= trade_date::timestamp at time zone 'UTC');

alter table public.daily_prices drop constraint daily_prices_instrument_id_trade_date_source_key;
alter table public.daily_prices
  add constraint daily_prices_revision_key unique (listing_id, trade_date, source, revision);
create unique index daily_prices_current_uidx
  on public.daily_prices (listing_id, trade_date, source) where is_current;
create index daily_prices_instrument_date_idx on public.daily_prices (instrument_id, trade_date desc)
  where is_current;
create index daily_prices_supersedes_idx on public.daily_prices (supersedes_id);

comment on column public.daily_prices.open is 'Raw price exactly as delivered, in quote_unit (e.g. GBX pence).';
comment on column public.daily_prices.adjusted_close is
  'Provider-supplied adjusted close, informational only. Use adjusted_prices for analysis.';
comment on column public.daily_prices.available_at is 'When this value became known (PIT queries filter on it).';

-- A price row must use the listing's currency and quote unit (GBX stays GBX).
create or replace function public.check_price_listing_units()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.instrument_listings l
    where l.id = new.listing_id and l.currency = new.currency and l.quote_unit = new.quote_unit
  ) then
    raise exception 'price currency/quote unit must match the listing' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger daily_prices_units before insert on public.daily_prices
  for each row execute function public.check_price_listing_units();
create trigger daily_prices_supersede before insert on public.daily_prices
  for each row execute function public.apply_supersede('listing_id', 'trade_date', 'source', 'instrument_id');
create trigger daily_prices_immutable before update or delete on public.daily_prices
  for each row execute function public.forbid_mutation_except_supersede();

-- corporate_actions -----------------------------------------------------------------------

alter table public.corporate_actions
  add column available_at timestamptz not null,
  add column revision integer not null default 1 check (revision >= 1),
  add column supersedes_id uuid references public.corporate_actions (id),
  add column is_current boolean not null default true,
  add column correction_reason text,
  add constraint corporate_actions_revision_chain check ((revision = 1) = (supersedes_id is null));
alter table public.corporate_actions drop constraint corporate_actions_instrument_id_action_type_ex_date_source_key;
alter table public.corporate_actions
  add constraint corporate_actions_revision_key unique (instrument_id, action_type, ex_date, source, revision);
create unique index corporate_actions_current_uidx
  on public.corporate_actions (instrument_id, action_type, ex_date, source) where is_current;
comment on column public.corporate_actions.available_at is
  'When the action became known to the market. Adjusted series as of D only use actions available by D.';

create trigger corporate_actions_supersede before insert on public.corporate_actions
  for each row execute function public.apply_supersede('instrument_id', 'action_type', 'ex_date', 'source');
create trigger corporate_actions_immutable before update or delete on public.corporate_actions
  for each row execute function public.forbid_mutation_except_supersede();

-- market_index_levels ---------------------------------------------------------------------

alter table public.market_index_levels
  add column available_at timestamptz not null,
  add column revision integer not null default 1 check (revision >= 1),
  add column supersedes_id uuid references public.market_index_levels (id),
  add column is_current boolean not null default true,
  add column correction_reason text,
  add constraint market_index_levels_revision_chain check ((revision = 1) = (supersedes_id is null));
alter table public.market_index_levels drop constraint market_index_levels_index_id_trade_date_source_key;
alter table public.market_index_levels
  add constraint market_index_levels_revision_key unique (index_id, trade_date, source, revision);
create unique index market_index_levels_current_uidx
  on public.market_index_levels (index_id, trade_date, source) where is_current;

create trigger market_index_levels_supersede before insert on public.market_index_levels
  for each row execute function public.apply_supersede('index_id', 'trade_date', 'source');
create trigger market_index_levels_immutable before update or delete on public.market_index_levels
  for each row execute function public.forbid_mutation_except_supersede();

-- Derived adjusted series (requirement A) -------------------------------------------------
-- Raw, split-adjusted and total-return-adjusted prices are kept apart. Back-adjusted prices
-- depend on later corporate actions, so every adjusted series is computed AS OF a date with a
-- knowledge cutoff, and records exactly which corporate actions it applied. A series as of D can
-- only use actions and raw prices that were available by its cutoff, so a backtest for D never
-- sees adjustments that became known later.

create table public.price_adjustment_series (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.instrument_listings (id),
  adjustment_type text not null check (adjustment_type in ('split', 'total_return')),
  as_of_date date not null,
  knowledge_cutoff_at timestamptz not null,
  model_version_id uuid not null references public.model_versions (id),
  computed_at timestamptz not null default now(),
  unique (listing_id, adjustment_type, as_of_date, model_version_id),
  constraint price_adjustment_series_cutoff check (
    (knowledge_cutoff_at at time zone 'UTC')::date between as_of_date and as_of_date + 1
  )
);
comment on table public.price_adjustment_series is
  'One reproducible adjusted series: listing + type + as_of_date + method version + knowledge cutoff.';
create index price_adjustment_series_model_idx on public.price_adjustment_series (model_version_id);

create table public.price_adjustment_series_actions (
  series_id uuid not null references public.price_adjustment_series (id),
  corporate_action_id uuid not null references public.corporate_actions (id),
  primary key (series_id, corporate_action_id)
);
comment on table public.price_adjustment_series_actions is 'Exact corporate-action revisions applied in a series.';
create index price_adjustment_series_actions_action_idx on public.price_adjustment_series_actions (corporate_action_id);

create table public.adjusted_prices (
  id uuid primary key default gen_random_uuid(),
  series_id uuid not null references public.price_adjustment_series (id),
  daily_price_id uuid not null references public.daily_prices (id),
  trade_date date not null,
  open numeric(20, 6) not null check (open > 0),
  high numeric(20, 6) not null check (high > 0),
  low numeric(20, 6) not null check (low > 0),
  close numeric(20, 6) not null check (close > 0),
  cumulative_factor numeric(30, 15) not null check (cumulative_factor > 0),
  unique (series_id, trade_date),
  constraint adjusted_prices_ohlc check (high >= low and open between low and high and close between low and high)
);
comment on table public.adjusted_prices is
  'Adjusted OHLC per series. Raw prices stay untouched in daily_prices.';
create index adjusted_prices_raw_idx on public.adjusted_prices (daily_price_id);

-- Point-in-time guards for adjusted series.
create or replace function public.check_series_action()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  s public.price_adjustment_series;
  a public.corporate_actions;
begin
  select * into s from public.price_adjustment_series where id = new.series_id;
  select * into a from public.corporate_actions where id = new.corporate_action_id;
  if a.available_at > s.knowledge_cutoff_at or a.ex_date > s.as_of_date then
    raise exception 'corporate action % was not known at the series cutoff (look-ahead)', a.id
      using errcode = 'check_violation';
  end if;
  if not exists (select 1 from public.instrument_listings l where l.id = s.listing_id and l.instrument_id = a.instrument_id) then
    raise exception 'corporate action belongs to another instrument' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create or replace function public.check_adjusted_price()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  s public.price_adjustment_series;
  p public.daily_prices;
begin
  select * into s from public.price_adjustment_series where id = new.series_id;
  select * into p from public.daily_prices where id = new.daily_price_id;
  if p.listing_id <> s.listing_id or p.trade_date <> new.trade_date then
    raise exception 'adjusted price must reference the raw price of the same listing and date'
      using errcode = 'check_violation';
  end if;
  if new.trade_date > s.as_of_date or p.available_at > s.knowledge_cutoff_at then
    raise exception 'raw price was not known at the series cutoff (look-ahead)' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger price_adjustment_series_actions_check before insert on public.price_adjustment_series_actions
  for each row execute function public.check_series_action();
create trigger adjusted_prices_check before insert on public.adjusted_prices
  for each row execute function public.check_adjusted_price();
create trigger price_adjustment_series_immutable before update or delete on public.price_adjustment_series
  for each row execute function public.forbid_mutation();
create trigger price_adjustment_series_actions_immutable before update or delete on public.price_adjustment_series_actions
  for each row execute function public.forbid_mutation();
create trigger adjusted_prices_immutable before update or delete on public.adjusted_prices
  for each row execute function public.forbid_mutation();

-- exchange_trading_days: calendars used to detect missing dates ----------------------------

create table public.exchange_trading_days (
  id uuid primary key default gen_random_uuid(),
  exchange_id uuid not null references public.exchanges (id),
  trade_date date not null,
  is_open boolean not null,
  is_early_close boolean not null default false,
  session_close_at timestamptz,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (exchange_id, trade_date),
  constraint exchange_trading_days_close check (is_open or (session_close_at is null and not is_early_close)),
  constraint exchange_trading_days_close_date check (
    session_close_at is null or (session_close_at at time zone 'UTC')::date between trade_date and trade_date + 1
  )
);
comment on table public.exchange_trading_days is
  'Exchange calendar (open days, early closes). Filled from a calendar source in Phase 3.';

-- Point-in-time price query: what was known about a listing's prices at `p_known_at`.
create or replace function public.daily_prices_as_of(
  p_listing_id uuid, p_as_of_date date, p_known_at timestamptz
)
returns setof public.daily_prices
language sql
stable
set search_path = ''
as $$
  select distinct on (p.trade_date, p.source) p.*
  from public.daily_prices p
  where p.listing_id = p_listing_id
    and p.trade_date <= p_as_of_date
    and p.available_at <= p_known_at
  order by p.trade_date, p.source, p.revision desc;
$$;
comment on function public.daily_prices_as_of(uuid, date, timestamptz) is
  'Prices up to p_as_of_date as known at p_known_at (later corrections are excluded).';
