-- 20260602000005_umis_sync_log.sql
-- ---------------------------------------------------------------
-- Stub table for tracking UMIS sync attempts.
--
-- This is a STRUCTURAL migration only — it creates the table,
-- indexes, and RLS scaffolding. The actual sync worker lives in
-- `core/students/umisSync.ts` and is not part of this migration.
--
-- Why a stub now?
--   * Tier 2 recommendation (#6) from the upgrade roadmap
--   * Lets us instrument the createStudent flow today and ship
--     the worker in a follow-up commit
--   * Avoids schema churn later — the table is here, the app code
--     can already log to it
-- ---------------------------------------------------------------

create extension if not exists "pgcrypto";

create table if not exists public.umis_sync_log (
  id uuid primary key default gen_random_uuid(),
  student_id uuid references public.students(id) on delete cascade,
  institution_id uuid,                  -- soft FK, added if/when institutions table present
  direction text not null default 'push' check (direction in ('push','pull')),
  status text not null check (status in ('queued','sent','acknowledged','failed','skipped')),
  http_status int,
  attempt int not null default 1,
  payload jsonb not null default '{}'::jsonb,
  response jsonb,
  error_message text,
  queued_at timestamptz not null default now(),
  sent_at timestamptz,
  acknowledged_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists umis_sync_log_student_idx
  on public.umis_sync_log (student_id);

create index if not exists umis_sync_log_status_idx
  on public.umis_sync_log (status, queued_at desc);

create index if not exists umis_sync_log_institution_idx
  on public.umis_sync_log (institution_id, queued_at desc);

comment on table public.umis_sync_log is
  'Outbound/inbound sync log for the University MIS (UMIS) integration. Created as a stub — the sync worker is in core/students/umisSync.ts.';

-- ---------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------
alter table public.umis_sync_log enable row level security;

drop policy if exists "umis_sync_log read" on public.umis_sync_log;
create policy "umis_sync_log read" on public.umis_sync_log
  for select using (auth.role() = 'authenticated');

drop policy if exists "umis_sync_log write service" on public.umis_sync_log;
create policy "umis_sync_log write service" on public.umis_sync_log
  for all using (auth.role() = 'service_role')
  with check (auth.role() = 'service_role');

-- View: latest sync per student, for the monitoring snapshot.
create or replace view public.umis_sync_latest as
  select distinct on (student_id)
    student_id,
    status,
    attempt,
    queued_at,
    sent_at,
    acknowledged_at,
    error_message
  from public.umis_sync_log
  order by student_id, queued_at desc;

grant select on public.umis_sync_latest to authenticated, anon;
