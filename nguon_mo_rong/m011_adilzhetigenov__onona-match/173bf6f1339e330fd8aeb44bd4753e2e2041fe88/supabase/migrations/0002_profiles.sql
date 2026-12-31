create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  birthdate date not null,
  gender text not null check (gender in ('male', 'female')),
  bio text,
  photos jsonb not null default '[]'::jsonb,
  islamic_mode_enabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "profiles_select_own" on public.profiles
  for select to authenticated using (auth.uid() = id);

create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (auth.uid() = id);

create policy "profiles_update_own" on public.profiles
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);
