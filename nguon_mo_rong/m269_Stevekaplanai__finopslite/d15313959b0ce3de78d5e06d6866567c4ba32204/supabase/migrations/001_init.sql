-- ============================================================
-- FinOpsLite Migration (Kill CloudHealth, Week 9)
-- Run in Supabase SQL Editor in one paste
-- ============================================================

-- cost_records
create table cost_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  service text not null,
  region text,
  cost numeric(12,4) not null,
  tags jsonb default '{}',
  date date not null,
  currency text default 'USD',
  created_at timestamptz not null default now(),
  unique(user_id, service, region, date)
);

-- budgets
create table budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  name text not null,
  service text not null default '*',
  tags_filter jsonb default '{}',
  monthly_limit numeric(10,2) not null,
  alert_threshold numeric(5,2) not null default 80,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- anomaly_alerts
create table anomaly_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  service text not null,
  detected_at timestamptz not null default now(),
  expected_cost numeric(10,2) not null,
  actual_cost numeric(10,2) not null,
  spike_percentage numeric(6,2) not null,
  ai_explanation text,
  is_acknowledged boolean not null default false,
  slack_sent boolean not null default false,
  created_at timestamptz not null default now()
);

-- indexes
create index idx_cost_records_user_date on cost_records(user_id, date);
create index idx_cost_records_user_service on cost_records(user_id, service);
create index idx_budgets_user_active on budgets(user_id, is_active);
create index idx_anomaly_alerts_user_detected on anomaly_alerts(user_id, detected_at desc);

-- RLS: all owner-only (admin-facing product, no public surface)
alter table cost_records enable row level security;
create policy "Owners can CRUD their cost records"
  on cost_records for all
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

alter table budgets enable row level security;
create policy "Owners can CRUD their budgets"
  on budgets for all
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

alter table anomaly_alerts enable row level security;
create policy "Owners can CRUD their anomaly alerts"
  on anomaly_alerts for all
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
