-- Network Print Hub — per-job event log (advanced logging)
-- =====================================================================
-- Adds a granular, append-only timeline for each print job so the UI can
-- show *why* a job is where it is: queued -> preflight (printer online?)
-- -> submitted -> printing -> completed / failed, each with a message and
-- optional error detail. Written server-side (route handler + status
-- poller) via the service role; read by owners (RLS) and auditors (service).
-- =====================================================================

-- Severity of a single event line.
create type public.job_event_level as enum ('info', 'success', 'error');

create table public.print_job_events (
  id         uuid primary key default uuid_generate_v4(),
  job_id     uuid not null references public.print_jobs (id) on delete cascade,
  -- Lifecycle phase this line belongs to: 'queued' | 'preflight' |
  -- 'submitted' | 'printing' | 'completed' | 'failed'. Free-form text so
  -- drivers can add their own phases without a migration.
  phase      text not null,
  level      public.job_event_level not null default 'info',
  message    text not null,
  -- Optional raw detail (driver error, stderr, CUPS reason, etc.).
  detail     text,
  created_at timestamptz not null default now()
);

create index print_job_events_job_id_idx  on public.print_job_events (job_id, created_at);

comment on table public.print_job_events is
  'Append-only lifecycle timeline for a print job. One row per step/log line.';

-- ---------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------
grant usage on schema public to anon, authenticated, service_role;
grant select on public.print_job_events to authenticated;
grant all on public.print_job_events to service_role;

-- ---------------------------------------------------------------------
-- Row Level Security: a user can read events for jobs they own; auditor
-- reads go through the service role (bypasses RLS) as elsewhere.
-- ---------------------------------------------------------------------
alter table public.print_job_events enable row level security;

create policy "print_job_events_select_own"
  on public.print_job_events for select
  to authenticated
  using (
    exists (
      select 1
      from public.print_jobs j
      where j.id = print_job_events.job_id
        and j.user_id = auth.uid()
    )
    and public.jwt_has_printer_access()
  );

-- ---------------------------------------------------------------------
-- Realtime: stream new event lines to the job detail page live.
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table public.print_job_events;
