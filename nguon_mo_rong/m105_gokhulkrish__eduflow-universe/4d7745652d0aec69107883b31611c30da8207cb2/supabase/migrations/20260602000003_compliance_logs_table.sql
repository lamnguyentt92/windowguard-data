-- Patch 21: Security & Compliance audit log table

create table if not exists public.compliance_logs (
  id uuid primary key default gen_random_uuid(),
  user_name text not null,
  action text not null,
  resource text not null,
  ip_address text,
  status text not null default 'success'
    check (status in ('success', 'blocked', 'warning', 'pending')),
  incident_type text,
  risk_level text default 'low'
    check (risk_level in ('low', 'medium', 'high', 'critical')),
  notes text,
  created timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_compliance_logs_status on public.compliance_logs (status);
create index if not exists idx_compliance_logs_created on public.compliance_logs (created);

alter table public.compliance_logs enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'compliance_logs' and policyname = 'compliance_logs_select') then
    create policy "compliance_logs_select" on public.compliance_logs for select to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'compliance_logs' and policyname = 'compliance_logs_insert') then
    create policy "compliance_logs_insert" on public.compliance_logs for insert to authenticated with check (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'compliance_logs' and policyname = 'compliance_logs_update') then
    create policy "compliance_logs_update" on public.compliance_logs for update to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'compliance_logs' and policyname = 'compliance_logs_delete') then
    create policy "compliance_logs_delete" on public.compliance_logs for delete to authenticated using (true);
  end if;
end $$;
