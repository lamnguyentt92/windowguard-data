-- Patch 20: Grievance Redressal table

create table if not exists public.grievances (
  id uuid primary key default gen_random_uuid(),
  student text not null,
  category text not null,
  description text not null,
  priority text not null default 'medium'
    check (priority in ('low', 'medium', 'high', 'critical')),
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'resolved', 'closed')),
  created timestamptz not null default now(),
  resolved timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_grievances_status on public.grievances (status);
create index if not exists idx_grievances_priority on public.grievances (priority);

alter table public.grievances enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'grievances' and policyname = 'grievances_select') then
    create policy "grievances_select" on public.grievances for select to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'grievances' and policyname = 'grievances_insert') then
    create policy "grievances_insert" on public.grievances for insert to authenticated with check (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'grievances' and policyname = 'grievances_update') then
    create policy "grievances_update" on public.grievances for update to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'grievances' and policyname = 'grievances_delete') then
    create policy "grievances_delete" on public.grievances for delete to authenticated using (true);
  end if;
end $$;
