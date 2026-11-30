-- AlphaDesk 0011: point-in-time fundamentals and analyst estimates.
-- The fiscal period (period_start/period_end, fiscal_year, fiscal_period) is stored separately
-- from when the value became available to the market (published_at). Rows are never updated:
-- a restatement is a new row with a later published_at.

alter table public.fundamentals
  add column period_start date,
  add column filed_at timestamptz,
  add column statement text not null default 'other'
    check (statement in ('income', 'balance', 'cash_flow', 'per_share', 'other')),
  add column supersedes_id uuid references public.fundamentals (id),
  add column restatement_reason text,
  add constraint fundamentals_restatement_link check (is_restatement = (supersedes_id is not null)),
  add constraint fundamentals_restatement_reason check (
    supersedes_id is null or length(trim(coalesce(restatement_reason, ''))) > 0
  ),
  add constraint fundamentals_period_order check (period_start is null or period_start <= period_end),
  add constraint fundamentals_filed_before_available check (filed_at is null or filed_at <= published_at + interval '1 day');
comment on column public.fundamentals.published_at is
  'When the value became available to the market. The only timestamp PIT queries may use.';
comment on column public.fundamentals.filed_at is 'Regulatory filing timestamp, informational.';

create index fundamentals_supersedes_idx on public.fundamentals (supersedes_id);

-- A restatement must refer to an earlier-published value for the same instrument/metric/period.
create or replace function public.check_fundamental_restatement()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  prev public.fundamentals;
begin
  if new.supersedes_id is null then
    return new;
  end if;
  select * into prev from public.fundamentals where id = new.supersedes_id;
  if (prev.instrument_id, prev.metric, prev.fiscal_period, prev.period_end, prev.source)
       is distinct from (new.instrument_id, new.metric, new.fiscal_period, new.period_end, new.source) then
    raise exception 'restatement must keep instrument, metric, fiscal period and source' using errcode = 'check_violation';
  end if;
  if new.published_at <= prev.published_at then
    raise exception 'restatement must be published after the value it revises' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger fundamentals_restatement before insert on public.fundamentals
  for each row execute function public.check_fundamental_restatement();
create trigger fundamentals_immutable before update or delete on public.fundamentals
  for each row execute function public.forbid_mutation();

create table public.fundamental_estimates (
  id uuid primary key default gen_random_uuid(),
  instrument_id uuid not null references public.instruments (id),
  metric text not null check (metric ~ '^[a-z][a-z0-9_]{1,63}$'),
  target_fiscal_year smallint not null check (target_fiscal_year between 1900 and 2200),
  target_fiscal_period text not null check (target_fiscal_period in ('FY', 'Q1', 'Q2', 'Q3', 'Q4', 'H1', 'H2')),
  estimate_as_of timestamptz not null,
  mean numeric(28, 6),
  median numeric(28, 6),
  high numeric(28, 6),
  low numeric(28, 6),
  analyst_count integer check (analyst_count >= 0),
  currency public.currency_code,
  source public.data_source not null,
  fetched_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (instrument_id, metric, target_fiscal_year, target_fiscal_period, source, estimate_as_of),
  constraint fundamental_estimates_range check (high is null or low is null or high >= low),
  constraint fundamental_estimates_mean check (mean is null or high is null or low is null or mean between low and high),
  constraint fundamental_estimates_has_value check (coalesce(mean, median, high, low) is not null),
  constraint fundamental_estimates_known check (estimate_as_of <= fetched_at)
);
comment on table public.fundamental_estimates is
  'Consensus estimate snapshots. estimate_as_of = when the consensus was observable.';
create index fundamental_estimates_pit_idx
  on public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period, estimate_as_of desc);

create trigger fundamental_estimates_immutable before update or delete on public.fundamental_estimates
  for each row execute function public.forbid_mutation();

-- Latest value per metric and period as known at p_known_at. Later restatements never leak back.
create or replace function public.fundamentals_as_of(p_instrument_id uuid, p_known_at timestamptz)
returns setof public.fundamentals
language sql
stable
set search_path = ''
as $$
  select distinct on (f.metric, f.fiscal_period, f.period_end, f.source) f.*
  from public.fundamentals f
  where f.instrument_id = p_instrument_id
    and f.published_at <= p_known_at
  order by f.metric, f.fiscal_period, f.period_end, f.source, f.published_at desc, f.created_at desc;
$$;

create or replace function public.fundamental_estimates_as_of(p_instrument_id uuid, p_known_at timestamptz)
returns setof public.fundamental_estimates
language sql
stable
set search_path = ''
as $$
  select distinct on (e.metric, e.target_fiscal_year, e.target_fiscal_period, e.source) e.*
  from public.fundamental_estimates e
  where e.instrument_id = p_instrument_id
    and e.estimate_as_of <= p_known_at
  order by e.metric, e.target_fiscal_year, e.target_fiscal_period, e.source, e.estimate_as_of desc;
$$;
