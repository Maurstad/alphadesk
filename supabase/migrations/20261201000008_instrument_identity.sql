-- AlphaDesk 0008: permanent instrument identity (Phase 2, DECISION_LOG D-018).
--
-- `instruments.id` (uuid) is the only permanent identifier. Tickers, exchanges, quote
-- currencies and external codes (ISIN, FIGI, provider ids) change over time, so they live in
-- dated history tables. Periods are half-open [valid_from, valid_to); valid_to NULL = current.

create extension if not exists btree_gist with schema extensions;

-- Quote units (requirement E): GBX (pence) is a quote unit, not an ISO 4217 currency. Currency
-- columns may never hold it; prices quoted in pence carry quote_unit = 'GBX' with currency GBP.
alter domain public.currency_code add constraint currency_code_not_minor_unit
  check (value not in ('GBX', 'GBP_PENCE', 'ZAC', 'ILA'));

create or replace function public.quote_unit_divisor(p_quote_unit text)
returns smallint
language sql
immutable
set search_path = ''
as $$ select case p_quote_unit when 'GBX' then 100::smallint else 1::smallint end $$;

create or replace function public.valid_quote_unit(p_currency text, p_quote_unit text)
returns boolean
language sql
immutable
set search_path = ''
as $$ select p_quote_unit = p_currency or (p_quote_unit = 'GBX' and p_currency = 'GBP') $$;

-- 1. Listing history: which ticker on which exchange, in which currency, during which period.
create table public.instrument_listings (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id) on delete restrict,
  exchange_id uuid not null references public.exchanges (id) on delete restrict,
  symbol text not null check (symbol ~ '^[A-Z0-9][A-Z0-9.\-]{0,23}$'),
  currency public.currency_code not null,
  quote_unit text not null,
  quote_divisor smallint generated always as (public.quote_unit_divisor(quote_unit)) stored,
  is_primary boolean not null default true,
  valid_from date not null,
  valid_to date,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint instrument_listings_quote_unit check (public.valid_quote_unit(currency, quote_unit)),
  constraint instrument_listings_period check (valid_to is null or valid_to > valid_from),
  -- Composite key so child tables can prove a listing belongs to the same instrument.
  constraint instrument_listings_id_instrument_key unique (id, instrument_id),
  -- The same ticker on the same exchange can only point to one instrument at a time.
  constraint instrument_listings_symbol_no_overlap exclude using gist (
    exchange_id with =,
    symbol with =,
    daterange(valid_from, valid_to, '[)') with &&
  ),
  -- An instrument has at most one primary listing at any time.
  constraint instrument_listings_one_primary exclude using gist (
    instrument_id with =,
    daterange(valid_from, valid_to, '[)') with &&
  ) where (is_primary)
);
comment on table public.instrument_listings is
  'Dated listing history (ticker, exchange, currency). Supports ticker changes, exchange moves and reuse of tickers.';
comment on column public.instrument_listings.quote_unit is
  'Unit prices are quoted in: the currency itself, or GBX (pence) for GBP listings quoted in pence.';
comment on column public.instrument_listings.quote_divisor is 'Derived: quote units per currency unit (GBX = 100).';
create index instrument_listings_instrument_idx on public.instrument_listings (instrument_id, valid_from desc);
create index instrument_listings_symbol_idx on public.instrument_listings (symbol, exchange_id);
create index instrument_listings_current_idx on public.instrument_listings (exchange_id, symbol)
  where valid_to is null;

-- 2. External identifier history (ISIN, FIGI, CUSIP, SEDOL, LEI, CIK, provider ids).
create table public.instrument_identifiers (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id) on delete restrict,
  id_type text not null check (id_type in (
    'isin', 'figi', 'composite_figi', 'share_class_figi', 'cusip', 'sedol', 'lei', 'cik', 'provider'
  )),
  id_value text not null check (length(id_value) between 1 and 64),
  provider public.data_source,
  valid_from date not null,
  valid_to date,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint instrument_identifiers_period check (valid_to is null or valid_to > valid_from),
  constraint instrument_identifiers_provider check ((id_type = 'provider') = (provider is not null)),
  constraint instrument_identifiers_isin check (id_type <> 'isin' or id_value ~ '^[A-Z]{2}[A-Z0-9]{9}[0-9]$'),
  constraint instrument_identifiers_figi check (
    id_type not in ('figi', 'composite_figi', 'share_class_figi') or id_value ~ '^BBG[A-Z0-9]{9}$'
  ),
  -- One identifier value maps to one instrument at any point in time.
  constraint instrument_identifiers_no_overlap exclude using gist (
    id_type with =,
    (coalesce(provider::text, '')) with =,
    id_value with =,
    daterange(valid_from, valid_to, '[)') with &&
  )
);
comment on table public.instrument_identifiers is 'Dated external identifiers. Never use them as primary keys.';
create index instrument_identifiers_lookup_idx on public.instrument_identifiers (id_type, id_value);
create index instrument_identifiers_instrument_idx on public.instrument_identifiers (instrument_id);

-- 3. Move listing attributes out of `instruments` (approved by the owner; tables hold no data).
insert into public.instrument_listings
  (instrument_id, exchange_id, symbol, currency, quote_unit, is_primary, valid_from, valid_to, source, fetched_at)
select id, exchange_id, symbol, currency, currency, true,
       coalesce(listed_on, created_at::date), delisted_on, source, fetched_at
from public.instruments;

insert into public.instrument_identifiers
  (instrument_id, id_type, id_value, valid_from, source, fetched_at)
select id, 'isin', isin, coalesce(listed_on, created_at::date), source, fetched_at
from public.instruments where isin is not null;

-- Verify nothing is lost before dropping the old columns.
do $$
declare
  missing integer;
begin
  select count(*) into missing
  from public.instruments i
  where not exists (
    select 1 from public.instrument_listings l
    where l.instrument_id = i.id and l.exchange_id = i.exchange_id and l.symbol = i.symbol
      and l.currency = i.currency
  ) or (i.isin is not null and not exists (
    select 1 from public.instrument_identifiers x
    where x.instrument_id = i.id and x.id_type = 'isin' and x.id_value = i.isin
  )) or i.external_ids <> '{}'::jsonb;
  if missing > 0 then
    raise exception '% instrument rows would lose identity data; migration aborted', missing;
  end if;
end;
$$;

drop index if exists public.instruments_live_symbol_uidx;
drop index if exists public.instruments_exchange_idx;
drop index if exists public.instruments_isin_idx;
alter table public.instruments
  drop column symbol,
  drop column exchange_id,
  drop column isin,
  drop column currency,
  drop column external_ids;

alter table public.instruments
  add column delisting_reason text check (delisting_reason in (
    'merger', 'acquisition', 'bankruptcy', 'voluntary', 'regulatory', 'other'
  )),
  add constraint instruments_delisting_reason check (delisting_reason is null or delisted_on is not null);
comment on table public.instruments is
  'Permanent security identity (uuid). Listings and external codes are in dated history tables.';

create trigger instrument_listings_updated_at before update on public.instrument_listings
  for each row execute function public.set_updated_at();

-- 4. Point-in-time lookups (security invoker: callers still go through RLS).
create or replace function public.resolve_listing(p_mic text, p_symbol text, p_on date)
returns uuid
language sql
stable
set search_path = ''
as $$
  select l.id
  from public.instrument_listings l
  join public.exchanges e on e.id = l.exchange_id
  where e.mic = p_mic and l.symbol = p_symbol
    and l.valid_from <= p_on and (l.valid_to is null or l.valid_to > p_on);
$$;
comment on function public.resolve_listing(text, text, date) is
  'Listing id for a ticker on an exchange on a given date (handles ticker reuse).';

create view public.current_listings
with (security_invoker = true) as
select l.*, e.mic
from public.instrument_listings l
join public.exchanges e on e.id = l.exchange_id
where l.valid_to is null;
