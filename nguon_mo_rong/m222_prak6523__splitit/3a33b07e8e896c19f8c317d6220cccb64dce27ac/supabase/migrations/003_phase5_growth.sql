-- Phase 5: Network Effects & Growth Engine
-- Run in Supabase SQL Editor after 002_phase4.sql

-- ─── Group Invites (viral expansion loop) ───────────────────────────────────
create table if not exists public.group_invites (
  id uuid primary key default gen_random_uuid(),
  invite_token text not null unique,
  group_id text not null,
  created_by text not null,
  reusable boolean not null default false,
  used boolean not null default false,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_invites_token on public.group_invites(invite_token);
create index if not exists idx_invites_group on public.group_invites(group_id);

-- ─── Notifications ──────────────────────────────────────────────────────────
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  group_id text,
  type text not null,
  title text not null,
  body text default '',
  metadata jsonb default '{}',
  read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_notifications_user on public.notifications(user_id, read, created_at desc);

-- ─── Settlement Reliability (private per-user metric) ───────────────────────
create table if not exists public.settlement_reliability (
  id uuid primary key default gen_random_uuid(),
  user_id text not null unique,
  avg_days_to_settle numeric default 0,
  total_settlements integer default 0,
  total_balances_cleared integer default 0,
  percent_cleared numeric default 100,
  last_computed timestamptz default now()
);

create index if not exists idx_reliability_user on public.settlement_reliability(user_id);

-- ─── RLS ─────────────────────────────────────────────────────────────────────
alter table public.group_invites enable row level security;
alter table public.notifications enable row level security;
alter table public.settlement_reliability enable row level security;

create policy "Invite creators can manage invites"
  on public.group_invites for all
  using (auth.uid()::text = created_by);

create policy "Anyone with token can read invites"
  on public.group_invites for select
  using (true);

create policy "Users can read own notifications"
  on public.notifications for select
  using (auth.uid()::text = user_id);

create policy "Users can update own notifications"
  on public.notifications for update
  using (auth.uid()::text = user_id);

create policy "System can insert notifications"
  on public.notifications for insert
  with check (true);

create policy "Users can read own reliability"
  on public.settlement_reliability for select
  using (auth.uid()::text = user_id);

create policy "System can upsert reliability"
  on public.settlement_reliability for all
  using (true);

-- ─── Performance indexes for scale ──────────────────────────────────────────
create index if not exists idx_expenses_group_kind on public.expenses(group_id, kind);
create index if not exists idx_expenses_created on public.expenses(created_at desc);
create index if not exists idx_groups_created on public.groups(created_at desc);

-- ─── Realtime for notifications ─────────────────────────────────────────────
alter publication supabase_realtime add table public.notifications;
