create type verification_stage as enum ('not_started', 'pending', 'passed', 'failed');

create table public.verification_status (
  user_id uuid primary key references auth.users(id) on delete cascade,
  selfie_status verification_stage not null default 'not_started',
  id_status verification_stage not null default 'not_started',
  updated_at timestamptz not null default now()
);

alter table public.verification_status enable row level security;

create policy "verification_select_own" on public.verification_status
  for select to authenticated using (auth.uid() = user_id);
