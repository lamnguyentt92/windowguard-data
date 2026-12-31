-- Phase 6: AI Layer, Conflict Intelligence, and Defensibility
-- Run in Supabase SQL Editor after 003_phase5_growth.sql

-- ─── Audit Log ──────────────────────────────────────────────────────────────
create table if not exists public.audit_log (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  action text not null,
  resource_type text not null,
  resource_id text,
  metadata jsonb default '{}',
  ip_address text,
  created_at timestamptz not null default now()
);

create index if not exists idx_audit_user on public.audit_log(user_id, created_at desc);
create index if not exists idx_audit_action on public.audit_log(action, created_at desc);

-- ─── AI Summary Cache ───────────────────────────────────────────────────────
create table if not exists public.ai_summary_cache (
  id uuid primary key default gen_random_uuid(),
  group_id text not null,
  summary_type text not null,
  content text not null,
  metadata jsonb default '{}',
  computed_at timestamptz not null default now(),
  expires_at timestamptz not null
);

create unique index if not exists idx_ai_cache_group_type
  on public.ai_summary_cache(group_id, summary_type);

-- ─── Conflict Snapshots (friction trajectory persistence) ───────────────────
create table if not exists public.conflict_snapshots (
  id uuid primary key default gen_random_uuid(),
  group_id text not null,
  friction_score integer default 0,
  trend text default 'stable',
  silent_contributors jsonb default '[]',
  avoidance_signals jsonb default '[]',
  computed_at timestamptz not null default now()
);

create index if not exists idx_conflict_group on public.conflict_snapshots(group_id, computed_at desc);

-- ─── Materialized Harmony Aggregates (performance at scale) ─────────────────
-- Supabase doesn't support materialized views via SQL Editor directly,
-- but we create an RPC function for server-side aggregation.

create or replace function public.get_group_harmony_trend(p_group_id text, p_limit int default 12)
returns table(score int, computed_at timestamptz)
language sql stable
as $$
  select score, computed_at
  from public.harmony_snapshots
  where group_id = p_group_id
  order by computed_at desc
  limit p_limit;
$$;

create or replace function public.get_group_expense_summary(p_group_id text)
returns json
language sql stable
as $$
  select json_build_object(
    'total_expenses', count(*) filter (where kind = 'expense'),
    'total_settlements', count(*) filter (where kind = 'settlement'),
    'total_amount', coalesce(sum(amount) filter (where kind = 'expense'), 0),
    'total_settled', coalesce(sum(amount) filter (where kind = 'settlement'), 0),
    'first_expense', min(created_at),
    'last_expense', max(created_at)
  )
  from public.expenses
  where group_id = p_group_id;
$$;

-- ─── RLS for new tables ─────────────────────────────────────────────────────
alter table public.audit_log enable row level security;
alter table public.ai_summary_cache enable row level security;
alter table public.conflict_snapshots enable row level security;

create policy "Users can read own audit log"
  on public.audit_log for select
  using (auth.uid()::text = user_id);

create policy "System can insert audit log"
  on public.audit_log for insert
  with check (true);

create policy "Group owners can read AI cache"
  on public.ai_summary_cache for select
  using (
    exists (
      select 1 from public.groups g
      where g.group_id = ai_summary_cache.group_id and g.owner_user_id = auth.uid()::text
    )
  );

create policy "System can manage AI cache"
  on public.ai_summary_cache for all
  using (true);

create policy "Group owners can read conflict snapshots"
  on public.conflict_snapshots for select
  using (
    exists (
      select 1 from public.groups g
      where g.group_id = conflict_snapshots.group_id and g.owner_user_id = auth.uid()::text
    )
  );

create policy "System can insert conflict snapshots"
  on public.conflict_snapshots for insert
  with check (true);

-- ─── Additional performance indexes ─────────────────────────────────────────
create index if not exists idx_expenses_paid_by on public.expenses(paid_by);
create index if not exists idx_expenses_group_created on public.expenses(group_id, created_at desc);
