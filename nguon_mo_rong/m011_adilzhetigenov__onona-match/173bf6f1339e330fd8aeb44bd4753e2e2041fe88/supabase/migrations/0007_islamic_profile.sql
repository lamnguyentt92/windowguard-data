alter table public.profiles
  add column blur_photos_until_match boolean not null default false;

create table public.islamic_profile_details (
  user_id uuid primary key references auth.users(id) on delete cascade,
  sect text,
  prayer_frequency text,
  marriage_timeline text,
  family_involvement text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.islamic_profile_details enable row level security;

create policy "islamic_profile_details_select_own" on public.islamic_profile_details
  for select to authenticated using (auth.uid() = user_id);

create policy "islamic_profile_details_select_discoverable" on public.islamic_profile_details
  for select to authenticated using (public.is_selfie_verified(user_id));

create policy "islamic_profile_details_insert_own" on public.islamic_profile_details
  for insert to authenticated with check (auth.uid() = user_id);

create policy "islamic_profile_details_update_own" on public.islamic_profile_details
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
