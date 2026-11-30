-- AlphaDesk 0010: currency traceability.
-- Every currency conversion stores the original amount and currency, the converted amount, and
-- exactly which FX rate (and its observation time) was used.

alter table public.fx_rates
  add column rate_type text not null default 'close' check (rate_type in ('close', 'fixing', 'mid')),
  add column observed_at timestamptz not null,
  add column available_at timestamptz not null,
  add column revision integer not null default 1 check (revision >= 1),
  add column supersedes_id uuid references public.fx_rates (id),
  add column is_current boolean not null default true,
  add column correction_reason text,
  add constraint fx_rates_revision_chain check ((revision = 1) = (supersedes_id is null)),
  add constraint fx_rates_observed_on_date check ((observed_at at time zone 'UTC')::date between rate_date - 1 and rate_date + 1),
  add constraint fx_rates_available_after_observed check (available_at >= observed_at);
alter table public.fx_rates drop constraint fx_rates_base_currency_quote_currency_rate_date_source_key;
alter table public.fx_rates
  add constraint fx_rates_revision_key unique (base_currency, quote_currency, rate_date, rate_type, source, revision);
create unique index fx_rates_current_uidx
  on public.fx_rates (base_currency, quote_currency, rate_date, rate_type, source) where is_current;
create index fx_rates_pair_date_idx on public.fx_rates (base_currency, quote_currency, rate_date desc) where is_current;

create trigger fx_rates_supersede before insert on public.fx_rates
  for each row execute function public.apply_supersede('base_currency', 'quote_currency', 'rate_date', 'rate_type', 'source');
create trigger fx_rates_immutable before update or delete on public.fx_rates
  for each row execute function public.forbid_mutation_except_supersede();

-- One recorded conversion. owner_user_id NULL = shared/system conversion (written by the server);
-- otherwise private to that user (e.g. valuing their trade in NOK).
create table public.fx_conversions (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid references auth.users (id) on delete cascade,
  purpose text not null check (purpose in ('trade', 'valuation', 'universe_filter', 'risk_snapshot')),
  conversion_date date not null,
  from_currency public.currency_code not null,
  to_currency public.currency_code not null,
  from_amount numeric(24, 6) not null,
  to_amount numeric(24, 6) not null,
  rate numeric(24, 10) not null check (rate > 0),
  rate_inverted boolean not null default false,
  fx_rate_id uuid references public.fx_rates (id),
  rate_observed_at timestamptz,
  rate_source public.data_source not null,
  created_at timestamptz not null default now(),
  constraint fx_conversions_identity check (
    (from_currency = to_currency) = (fx_rate_id is null and rate = 1 and rate_source = 'derived')
  ),
  constraint fx_conversions_stored_rate check (fx_rate_id is null or rate_observed_at is not null),
  -- A conversion between two currencies either references a stored rate, or is a rate the user
  -- entered themselves (e.g. the broker's rate), which is then private to that user.
  constraint fx_conversions_rate_origin check (
    from_currency = to_currency or fx_rate_id is not null
    or (rate_source = 'manual' and owner_user_id is not null)
  ),
  constraint fx_conversions_amount check (to_amount = round(from_amount * rate, 6))
);
comment on table public.fx_conversions is
  'Audit record of each currency conversion: original amount/currency, result, and the exact rate used.';
comment on column public.fx_conversions.rate is
  'Units of to_currency per unit of from_currency as applied (inverse of fx_rates.rate when rate_inverted).';
create index fx_conversions_owner_idx on public.fx_conversions (owner_user_id);
create index fx_conversions_rate_idx on public.fx_conversions (fx_rate_id);

-- The applied rate must match the referenced fx_rates row (directly or inverted).
create or replace function public.fx_conversions_check_rate()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  r public.fx_rates;
begin
  if new.fx_rate_id is null then
    return new;
  end if;
  select * into r from public.fx_rates where id = new.fx_rate_id;
  if not new.rate_inverted and (r.base_currency, r.quote_currency, r.rate) is distinct from
       (new.from_currency::text, new.to_currency::text, new.rate) then
    raise exception 'conversion does not match fx rate %', new.fx_rate_id using errcode = 'check_violation';
  end if;
  if new.rate_inverted and (r.base_currency <> new.to_currency or r.quote_currency <> new.from_currency
       or new.rate <> round(1 / r.rate, 10)) then
    raise exception 'inverted conversion does not match fx rate %', new.fx_rate_id using errcode = 'check_violation';
  end if;
  if new.rate_source is distinct from r.source then
    raise exception 'rate_source must equal the fx rate source' using errcode = 'check_violation';
  end if;
  if new.rate_observed_at is distinct from r.observed_at then
    raise exception 'rate_observed_at must equal the fx rate observation time' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger fx_conversions_check_rate before insert on public.fx_conversions
  for each row execute function public.fx_conversions_check_rate();
create trigger fx_conversions_immutable before update on public.fx_conversions
  for each row execute function public.forbid_mutation();

-- Link conversions and rates to the records that used them.
alter table public.trades
  add column listing_id uuid references public.instrument_listings (id),
  add column fx_conversion_id uuid references public.fx_conversions (id);
comment on column public.trades.fx_rate_to_base is 'Rate the broker actually applied, as entered by the user.';
comment on column public.trades.fx_conversion_id is 'AlphaDesk''s recorded conversion of this trade into the portfolio base currency.';
create index trades_fx_conversion_idx on public.trades (fx_conversion_id);
create index trades_listing_idx on public.trades (listing_id);

create table public.universe_snapshot_fx_rates (
  universe_snapshot_id uuid not null references public.universe_snapshots (id) on delete cascade,
  fx_rate_id uuid not null references public.fx_rates (id),
  purpose text not null check (purpose in ('market_cap', 'traded_value')),
  primary key (universe_snapshot_id, fx_rate_id, purpose)
);
comment on table public.universe_snapshot_fx_rates is 'FX rates used to express market cap / traded value in USD.';
create index universe_snapshot_fx_rates_rate_idx on public.universe_snapshot_fx_rates (fx_rate_id);

create table public.risk_snapshot_fx_rates (
  risk_snapshot_id uuid not null references public.risk_snapshots (id) on delete cascade,
  fx_rate_id uuid not null references public.fx_rates (id),
  primary key (risk_snapshot_id, fx_rate_id)
);
comment on table public.risk_snapshot_fx_rates is 'FX rates used to value a risk snapshot in NOK.';
create index risk_snapshot_fx_rates_rate_idx on public.risk_snapshot_fx_rates (fx_rate_id);

alter table public.risk_snapshots
  add column fx_cutoff_at timestamptz;
comment on column public.risk_snapshots.fx_cutoff_at is 'Latest FX observation time allowed for this snapshot.';
