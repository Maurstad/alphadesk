-- AlphaDesk 0018: availability corrections after owner review of Phase 2 (DECISION_LOG D-027..D-029).
-- 1. Analyst estimates get an explicit public-availability time, used by point-in-time queries.
-- 2. A daily price can only be available after its exchange session actually closed.
-- 3. Execution lag is counted in trading sessions; a calendar helper resolves the session.
-- Additive only. The tables are empty (no market data has been loaded), so NOT NULL is safe.

-- 1. fundamental_estimates.available_at ---------------------------------------------------------

alter table public.fundamental_estimates
  add column available_at timestamptz not null,
  add constraint fundamental_estimates_available_after_as_of check (available_at >= estimate_as_of),
  add constraint fundamental_estimates_fetched_after_available check (fetched_at >= available_at);
comment on column public.fundamental_estimates.estimate_as_of is
  'Date/time the consensus describes (the provider''s snapshot time). Not used for point-in-time filtering.';
comment on column public.fundamental_estimates.available_at is
  'When the estimate became publicly available to the market. The only time point-in-time queries filter on.';
comment on column public.fundamental_estimates.fetched_at is 'When AlphaDesk retrieved it (audit only).';

drop index public.fundamental_estimates_pit_idx;
create index fundamental_estimates_pit_idx
  on public.fundamental_estimates (instrument_id, metric, target_fiscal_year, target_fiscal_period, available_at desc);

-- Latest estimate per metric/period/source that was public at p_known_at. Estimates published
-- after the cutoff never appear, even when their estimate_as_of is earlier.
create or replace function public.fundamental_estimates_as_of(p_instrument_id uuid, p_known_at timestamptz)
returns setof public.fundamental_estimates
language sql
stable
set search_path = ''
as $$
  select distinct on (e.metric, e.target_fiscal_year, e.target_fiscal_period, e.source) e.*
  from public.fundamental_estimates e
  where e.instrument_id = p_instrument_id
    and e.available_at <= p_known_at
  order by e.metric, e.target_fiscal_year, e.target_fiscal_period, e.source,
           e.estimate_as_of desc, e.available_at desc;
$$;

-- 2. Daily price availability against the exchange session ----------------------------------------

-- An open session must state when it closed (early closes included); prices are validated against it.
alter table public.exchange_trading_days
  add constraint exchange_trading_days_open_has_close check (not is_open or session_close_at is not null);
comment on column public.exchange_trading_days.session_close_at is
  'Actual close of the session in UTC (exchange local close converted with its timezone, incl. early closes).';

-- Ingestion contract: a price row needs the calendar day of its listing's exchange first. The
-- session must be open and available_at must be at or after session_close_at. No calendar row
-- means the availability cannot be verified, so the row is rejected (never guessed).
create or replace function public.check_price_session_available()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  d public.exchange_trading_days;
begin
  select t.* into d
  from public.exchange_trading_days t
  join public.instrument_listings l on l.exchange_id = t.exchange_id
  where l.id = new.listing_id and t.trade_date = new.trade_date;
  if not found then
    raise exception 'no trading calendar entry for listing % on %: load the exchange calendar before prices',
      new.listing_id, new.trade_date using errcode = 'check_violation';
  end if;
  if not d.is_open then
    raise exception 'exchange was closed on %: price rejected', new.trade_date using errcode = 'check_violation';
  end if;
  if new.available_at < d.session_close_at then
    raise exception 'available_at % is before the session close % on %', new.available_at, d.session_close_at,
      new.trade_date using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

-- Named to fire before daily_prices_supersede (triggers run in name order).
create trigger daily_prices_session before insert on public.daily_prices
  for each row execute function public.check_price_session_available();
comment on constraint daily_prices_available_after_close on public.daily_prices is
  'Coarse bound only; the exact rule (after the exchange session close) is enforced by trigger daily_prices_session.';

-- 3. Execution lag in trading sessions -------------------------------------------------------------

comment on column public.backtest_runs.execution_lag_days is
  'Number of TRADING SESSIONS (not calendar days) after the signal session at which a trade may execute. '
  '1 = next session: a Friday-close signal executes on the next open session (e.g. Monday), never on a '
  'weekend or holiday. Resolve with nth_trading_session_after().';

-- The n-th open session strictly after p_date on an exchange. Returns NULL when the calendar does
-- not cover every day up to that session (unknown is never guessed).
create or replace function public.nth_trading_session_after(p_exchange_id uuid, p_date date, p_sessions integer)
returns date
language plpgsql
stable
set search_path = ''
as $$
declare
  d date := p_date;
  found_sessions integer := 0;
  open_day boolean;
begin
  if p_sessions is null or p_sessions < 1 then
    raise exception 'p_sessions must be at least 1' using errcode = 'invalid_parameter_value';
  end if;
  loop
    d := d + 1;
    if d > p_date + 31 * p_sessions then
      return null;
    end if;
    select t.is_open into open_day
    from public.exchange_trading_days t
    where t.exchange_id = p_exchange_id and t.trade_date = d;
    if not found then
      return null;
    end if;
    if open_day then
      found_sessions := found_sessions + 1;
      if found_sessions = p_sessions then
        return d;
      end if;
    end if;
  end loop;
end;
$$;
comment on function public.nth_trading_session_after(uuid, date, integer) is
  'Execution session for a signal at the close of p_date with a lag of p_sessions trading sessions.';

revoke execute on function public.nth_trading_session_after(uuid, date, integer),
  public.check_price_session_available() from public, anon, authenticated;
grant execute on function public.nth_trading_session_after(uuid, date, integer) to authenticated, service_role;
