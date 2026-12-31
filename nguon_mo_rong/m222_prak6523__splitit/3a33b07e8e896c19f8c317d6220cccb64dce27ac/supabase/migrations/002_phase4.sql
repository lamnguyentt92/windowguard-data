-- Phase 4: Group Financial Intelligence Platform
-- Run in Supabase SQL Editor after 001_initial.sql

-- ─── Recurring Expenses ─────────────────────────────────────────────────────
create table if not exists public.recurring_expenses (
  id uuid primary key default gen_random_uuid(),
  recurring_id text not null unique,
  group_id text not null references public.groups(group_id) on delete cascade,
  owner_user_id text not null,
  template_name text not null,
  amount numeric not null,
  paid_by text not null,
  split_among jsonb not null default '[]',
  note text default '',
  frequency text not null check (frequency in ('weekly', 'biweekly', 'monthly', 'yearly')),
  next_run timestamptz not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_recurring_group on public.recurring_expenses(group_id);
create index if not exists idx_recurring_next_run on public.recurring_expenses(next_run) where active = true;

-- ─── Harmony Snapshots (trend line) ─────────────────────────────────────────
create table if not exists public.harmony_snapshots (
  id uuid primary key default gen_random_uuid(),
  group_id text not null,
  score integer not null check (score >= 0 and score <= 100),
  settled_ratio numeric,
  fairness_ratio numeric,
  speed_ratio numeric,
  member_count integer,
  computed_at timestamptz not null default now()
);

create index if not exists idx_harmony_group_time on public.harmony_snapshots(group_id, computed_at desc);

-- ─── Behavioral Events (analytics / retention tracking) ────────────────────
create table if not exists public.behavioral_events (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  group_id text,
  event_type text not null,
  metadata jsonb default '{}',
  created_at timestamptz not null default now()
);

create index if not exists idx_events_user on public.behavioral_events(user_id, created_at desc);
create index if not exists idx_events_type on public.behavioral_events(event_type, created_at desc);

-- ─── Group Type (travel, household, couple, event, team) ───────────────────
alter table public.groups add column if not exists group_type text default 'general';

-- ─── Realtime: enable for live updates ──────────────────────────────────────
alter publication supabase_realtime add table public.expenses;

-- ─── RLS for new tables ─────────────────────────────────────────────────────
alter table public.recurring_expenses enable row level security;
alter table public.harmony_snapshots enable row level security;
alter table public.behavioral_events enable row level security;

create policy "Owners can manage recurring expenses"
  on public.recurring_expenses for all
  using (auth.uid()::text = owner_user_id);

create policy "Group owners can read harmony snapshots"
  on public.harmony_snapshots for select
  using (
    exists (
      select 1 from public.groups g
      where g.group_id = harmony_snapshots.group_id and g.owner_user_id = auth.uid()::text
    )
  );

create policy "System can insert harmony snapshots"
  on public.harmony_snapshots for insert
  with check (true);

create policy "Users can read own behavioral events"
  on public.behavioral_events for select
  using (auth.uid()::text = user_id);

create policy "Users can insert own behavioral events"
  on public.behavioral_events for insert
  with check (auth.uid()::text = user_id);
