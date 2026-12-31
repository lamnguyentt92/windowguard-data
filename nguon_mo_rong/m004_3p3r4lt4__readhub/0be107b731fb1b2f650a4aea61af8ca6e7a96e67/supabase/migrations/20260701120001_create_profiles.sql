-- PROFILES
-- Relación uno a uno con auth.users: mismo UUID como PK y FK.
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  birth_date date,
  phone text,
  role text not null default 'reader' check (role in ('reader', 'writer', 'admin')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
