-- Event-sourced schema (same concepts as DynamoDB version)
-- Run this in Supabase SQL Editor: Project → SQL Editor → New query → Paste → Run

-- Groups: owner-scoped (multi-tenant isolation)
create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  group_id text not null unique,
  owner_user_id text not null,
  name text not null,
  members jsonb not null default '[]',
  created_at timestamptz not null default now()
);

create index if not exists idx_groups_owner on public.groups(owner_user_id);

-- Expenses: append-only events (no stored balances)
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  expense_id text not null unique,
  group_id text not null,
  amount numeric not null,
  paid_by text not null,
  splits jsonb not null default '[]',
  note text default '',
  kind text not null default 'expense',
  created_at timestamptz not null default now()
);

create index if not exists idx_expenses_group on public.expenses(group_id);

-- RLS: tenant isolation at DB level (optional; server validates too)
alter table public.groups enable row level security;
alter table public.expenses enable row level security;

create policy "Users can read own groups"
  on public.groups for select
  using (auth.uid()::text = owner_user_id);

create policy "Users can insert own groups"
  on public.groups for insert
  with check (auth.uid()::text = owner_user_id);

create policy "Users can update own groups"
  on public.groups for update
  using (auth.uid()::text = owner_user_id);

-- Expenses: only group owners can read/write (server enforces; RLS as backup if using service role with set role)
create policy "Group members can read expenses"
  on public.expenses for select
  using (
    exists (
      select 1 from public.groups g
      where g.group_id = expenses.group_id and g.owner_user_id = auth.uid()::text
    )
  );

create policy "Group owners can insert expenses"
  on public.expenses for insert
  with check (
    exists (
      select 1 from public.groups g
      where g.group_id = expenses.group_id and g.owner_user_id = auth.uid()::text
    )
  );
