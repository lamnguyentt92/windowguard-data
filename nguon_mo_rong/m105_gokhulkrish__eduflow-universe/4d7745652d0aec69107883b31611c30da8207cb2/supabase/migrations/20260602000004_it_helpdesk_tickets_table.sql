-- Patch 22: IT Helpdesk tickets table

create table if not exists public.it_helpdesk_tickets (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null default 'other'
    check (category in ('hardware', 'software', 'network', 'account', 'printer', 'other')),
  priority text not null default 'medium'
    check (priority in ('low', 'medium', 'high', 'critical')),
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'resolved', 'closed')),
  reported_by text not null,
  reported_by_id text default '',
  reported_by_type text not null default 'faculty'
    check (reported_by_type in ('faculty', 'staff', 'student')),
  description text not null default '',
  assigned_to text default '',
  solution text default '',
  sla_hours numeric not null default 24,
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  updated_at timestamptz not null default now()
);

create index if not exists idx_it_helpdesk_tickets_status on public.it_helpdesk_tickets (status);
create index if not exists idx_it_helpdesk_tickets_priority on public.it_helpdesk_tickets (priority);

alter table public.it_helpdesk_tickets enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'it_helpdesk_tickets' and policyname = 'it_helpdesk_tickets_select') then
    create policy "it_helpdesk_tickets_select" on public.it_helpdesk_tickets for select to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'it_helpdesk_tickets' and policyname = 'it_helpdesk_tickets_insert') then
    create policy "it_helpdesk_tickets_insert" on public.it_helpdesk_tickets for insert to authenticated with check (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'it_helpdesk_tickets' and policyname = 'it_helpdesk_tickets_update') then
    create policy "it_helpdesk_tickets_update" on public.it_helpdesk_tickets for update to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'it_helpdesk_tickets' and policyname = 'it_helpdesk_tickets_delete') then
    create policy "it_helpdesk_tickets_delete" on public.it_helpdesk_tickets for delete to authenticated using (true);
  end if;
end $$;
