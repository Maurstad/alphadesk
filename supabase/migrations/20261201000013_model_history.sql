-- AlphaDesk 0013: model version history and reproducible analysis outputs.

alter table public.model_versions
  add column parent_version_id uuid references public.model_versions (id),
  add column config_hash text generated always as (md5(parameters::text)) stored,
  add column activated_at timestamptz,
  add column retired_at timestamptz,
  add constraint model_versions_not_own_parent check (parent_version_id is distinct from id),
  add constraint model_versions_status_times check (
    (status = 'draft' and activated_at is null and retired_at is null)
    or (status = 'active' and activated_at is not null and retired_at is null)
    or (status = 'retired' and retired_at is not null and (activated_at is null or retired_at >= activated_at))
  ),
  add constraint model_versions_config_unique unique (model_key, config_hash);
create index model_versions_parent_idx on public.model_versions (parent_version_id);
comment on column public.model_versions.config_hash is 'md5 of the canonical jsonb parameters; identical configs cannot be re-registered.';

-- Definition is immutable (extends 0002); status may only move draft -> active -> retired.
create or replace function public.model_versions_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.model_key <> old.model_key
     or new.version <> old.version
     or new.parameters <> old.parameters
     or new.code_ref is distinct from old.code_ref
     or new.description <> old.description
     or new.parent_version_id is distinct from old.parent_version_id then
    raise exception 'model_versions % % is immutable; create a new version', old.model_key, old.version
      using errcode = 'restrict_violation';
  end if;
  if new.status <> old.status and not (
       (old.status = 'draft' and new.status in ('active', 'retired'))
       or (old.status = 'active' and new.status = 'retired')) then
    raise exception 'invalid model status transition % -> %', old.status, new.status
      using errcode = 'check_violation';
  end if;
  if old.activated_at is not null and new.activated_at is distinct from old.activated_at then
    raise exception 'activated_at cannot change' using errcode = 'restrict_violation';
  end if;
  return new;
end;
$$;

create trigger model_versions_no_delete before delete on public.model_versions
  for each row execute function public.forbid_mutation();

-- A composite weight set is valid when every module is present, non-negative and the sum is 1.
create or replace function public.valid_composite_weights(p_weights jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(p_weights) = 'object'
    and (select array_agg(k order by k) from jsonb_object_keys(p_weights) k)
        = array['fundamental_quality', 'momentum', 'relative_strength', 'risk_quality', 'trend', 'volume']
    and (select bool_and(jsonb_typeof(v) = 'number' and (v #>> '{}')::numeric >= 0)
         from jsonb_each(p_weights) as e(k, v))
    and (select sum((v #>> '{}')::numeric) from jsonb_each(p_weights) as e(k, v)) = 1;
$$;

-- Scores keep the exact configuration they were computed with (D-017: adjustable fundamental weight).
alter table public.stock_scores
  add column weights jsonb not null,
  add column fundamental_weight numeric(3, 2) not null,
  add column data_cutoff_at timestamptz not null,
  add constraint stock_scores_weights_valid check (public.valid_composite_weights(weights)),
  add constraint stock_scores_fundamental_weight check (
    fundamental_weight between 0 and 0.50
    and (weights ->> 'fundamental_quality')::numeric = fundamental_weight
  ),
  add constraint stock_scores_cutoff check ((data_cutoff_at at time zone 'UTC')::date between as_of_date and as_of_date + 1);
alter table public.stock_scores drop constraint stock_scores_as_of_date_instrument_id_model_version_id_key;
alter table public.stock_scores
  add constraint stock_scores_config_key unique (as_of_date, instrument_id, model_version_id, fundamental_weight);
comment on column public.stock_scores.data_cutoff_at is 'No input newer than this timestamp was used.';

alter table public.universe_snapshots
  add column data_cutoff_at timestamptz not null,
  add constraint universe_snapshots_cutoff check ((data_cutoff_at at time zone 'UTC')::date between as_of_date and as_of_date + 1);
alter table public.market_regimes
  add column data_cutoff_at timestamptz not null,
  add constraint market_regimes_cutoff check ((data_cutoff_at at time zone 'UTC')::date between as_of_date and as_of_date + 1);
alter table public.trade_signals
  add column data_cutoff_at timestamptz not null,
  add constraint trade_signals_cutoff check ((data_cutoff_at at time zone 'UTC')::date between as_of_date and as_of_date + 1);

-- Published analysis outputs are immutable; a re-run uses a new model version or as_of_date.
create trigger stock_scores_immutable before update or delete on public.stock_scores
  for each row execute function public.forbid_mutation();
create trigger universe_snapshots_immutable before update or delete on public.universe_snapshots
  for each row execute function public.forbid_mutation();
create trigger market_regimes_immutable before update or delete on public.market_regimes
  for each row execute function public.forbid_mutation();
create trigger trade_signals_immutable before update or delete on public.trade_signals
  for each row execute function public.forbid_mutation();
