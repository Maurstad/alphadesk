-- AlphaDesk 0014: backtest run records (private per user, D-020). Storage only; no calculations.

create table public.backtest_runs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  model_version_id uuid not null references public.model_versions (id),
  name text not null check (length(name) between 1 and 120),
  config jsonb not null check (jsonb_typeof(config) = 'object'),
  config_hash text generated always as (md5(config::text)) stored,
  universe_rule jsonb not null default '{}'::jsonb,
  cost_model jsonb not null default '{}'::jsonb,
  base_currency public.currency_code not null default 'NOK',
  in_sample_start date not null,
  in_sample_end date not null,
  out_of_sample_start date not null,
  out_of_sample_end date not null,
  execution_lag_days smallint not null default 1 check (execution_lag_days >= 1),
  status text not null default 'draft'
    check (status in ('draft', 'queued', 'running', 'succeeded', 'failed', 'cancelled')),
  data_cutoff_at timestamptz,
  code_ref text,
  results jsonb,
  error_message text,
  started_at timestamptz,
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint backtest_runs_in_sample check (in_sample_end >= in_sample_start),
  constraint backtest_runs_out_of_sample check (
    out_of_sample_end >= out_of_sample_start and out_of_sample_start > in_sample_end
  ),
  constraint backtest_runs_results check ((results is not null) = (status = 'succeeded')),
  constraint backtest_runs_error check ((error_message is not null) = (status = 'failed')),
  constraint backtest_runs_reproducible check (
    status <> 'succeeded' or (data_cutoff_at is not null and code_ref is not null and finished_at is not null)
  ),
  constraint backtest_runs_finish check (finished_at is null or (started_at is not null and finished_at >= started_at))
);
comment on table public.backtest_runs is
  'Backtest configuration and results. In-sample and out-of-sample periods are separate and ordered.';
comment on column public.backtest_runs.execution_lag_days is 'Signals at close of D execute no earlier than D + lag (>= 1).';
create index backtest_runs_user_idx on public.backtest_runs (user_id, created_at desc);
create index backtest_runs_model_idx on public.backtest_runs (model_version_id);

create trigger backtest_runs_updated_at before update on public.backtest_runs
  for each row execute function public.set_updated_at();

-- A finished run is a historical record: it cannot be changed (create a new run instead).
create or replace function public.backtest_runs_freeze_finished()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.status in ('succeeded', 'failed', 'cancelled') then
    raise exception 'backtest run % is finished and cannot be changed', old.id using errcode = 'restrict_violation';
  end if;
  return new;
end;
$$;

create trigger backtest_runs_freeze_finished before update on public.backtest_runs
  for each row execute function public.backtest_runs_freeze_finished();
