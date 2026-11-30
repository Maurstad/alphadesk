-- AlphaDesk 0015: explicit data-quality event taxonomy and traceability.

alter table public.data_quality_events
  add column listing_id uuid references public.instrument_listings (id),
  add column record_table text check (record_table ~ '^[a-z_]{1,63}$'),
  add column record_id uuid,
  add column detected_by text not null default 'unknown' check (length(detected_by) between 1 and 100),
  add column resolution text check (resolution in ('corrected', 'accepted', 'false_positive', 'source_fixed')),
  add column resolution_note text,
  add constraint data_quality_events_kind check (kind in (
    'missing_date', 'duplicate_date', 'invalid_value', 'stale_data', 'gap', 'zero_volume',
    'unsorted', 'empty_series', 'mixed_symbols', 'mixed_currencies', 'fx_mismatch',
    'identity_conflict', 'correction', 'other'
  )),
  add constraint data_quality_events_record check ((record_table is null) = (record_id is null)),
  add constraint data_quality_events_resolved check ((resolved_at is null) = (resolution is null));
create index data_quality_events_listing_idx on public.data_quality_events (listing_id);
create index data_quality_events_kind_idx on public.data_quality_events (kind, detected_at desc);

-- Revision trail (requirement C): every correction of raw data with previous value, new value,
-- source, fetch time, availability time and reason. Built from the append-only tables.
create view public.raw_data_revisions
with (security_invoker = true) as
select 'daily_prices'::text as record_table, n.id as new_id, n.supersedes_id as previous_id, n.revision,
       n.source, n.fetched_at, n.available_at, n.correction_reason as reason,
       jsonb_build_object('open', o.open, 'high', o.high, 'low', o.low, 'close', o.close, 'volume', o.volume,
                          'fetched_at', o.fetched_at, 'available_at', o.available_at) as previous_value,
       jsonb_build_object('open', n.open, 'high', n.high, 'low', n.low, 'close', n.close, 'volume', n.volume)
         as new_value
from public.daily_prices n join public.daily_prices o on o.id = n.supersedes_id
union all
select 'corporate_actions', n.id, n.supersedes_id, n.revision, n.source, n.fetched_at, n.available_at,
       n.correction_reason,
       jsonb_build_object('split_ratio', o.split_ratio, 'amount', o.amount, 'currency', o.currency,
                          'details', o.details, 'fetched_at', o.fetched_at, 'available_at', o.available_at),
       jsonb_build_object('split_ratio', n.split_ratio, 'amount', n.amount, 'currency', n.currency,
                          'details', n.details)
from public.corporate_actions n join public.corporate_actions o on o.id = n.supersedes_id
union all
select 'fx_rates', n.id, n.supersedes_id, n.revision, n.source, n.fetched_at, n.available_at,
       n.correction_reason,
       jsonb_build_object('rate', o.rate, 'observed_at', o.observed_at, 'fetched_at', o.fetched_at,
                          'available_at', o.available_at),
       jsonb_build_object('rate', n.rate, 'observed_at', n.observed_at)
from public.fx_rates n join public.fx_rates o on o.id = n.supersedes_id
union all
select 'market_index_levels', n.id, n.supersedes_id, n.revision, n.source, n.fetched_at, n.available_at,
       n.correction_reason,
       jsonb_build_object('close', o.close, 'fetched_at', o.fetched_at, 'available_at', o.available_at),
       jsonb_build_object('close', n.close)
from public.market_index_levels n join public.market_index_levels o on o.id = n.supersedes_id
union all
select 'fundamentals', n.id, n.supersedes_id, null::integer, n.source, n.fetched_at, n.published_at,
       n.restatement_reason,
       jsonb_build_object('value', o.value, 'currency', o.currency, 'published_at', o.published_at,
                          'fetched_at', o.fetched_at),
       jsonb_build_object('value', n.value, 'currency', n.currency)
from public.fundamentals n join public.fundamentals o on o.id = n.supersedes_id;
comment on view public.raw_data_revisions is
  'Audit trail of raw-data corrections: previous and new values, source, fetch/availability time, reason.';
