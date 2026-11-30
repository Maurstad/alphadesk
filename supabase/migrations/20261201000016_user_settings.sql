-- AlphaDesk 0016: per-user settings (D-017: adjustable Fundamental Quality weight, default 15 %).

create table public.user_settings (
  user_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  fundamental_weight numeric(3, 2) not null default 0.15
    check (fundamental_weight between 0 and 0.50),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.user_settings is 'One row per user. Values are preferences, not model definitions.';

create trigger user_settings_updated_at before update on public.user_settings
  for each row execute function public.set_updated_at();
