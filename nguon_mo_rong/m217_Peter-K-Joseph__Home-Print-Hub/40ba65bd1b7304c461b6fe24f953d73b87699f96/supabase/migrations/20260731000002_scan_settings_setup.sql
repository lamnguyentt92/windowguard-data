-- Network Print Hub — scan, settings & setup
-- =====================================================================
-- Adds: app_settings (singleton), printer_settings (per-printer overrides),
-- scan_jobs (+ storage + realtime). Writes to settings happen server-side
-- via the service role after an app-level admin check, so no authenticated
-- write policies are needed here.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Enum: scan job lifecycle
-- ---------------------------------------------------------------------
create type public.scan_job_status as enum (
  'pending',
  'scanning',
  'completed',
  'failed'
);

-- ---------------------------------------------------------------------
-- app_settings — single-row application configuration
-- ---------------------------------------------------------------------
create table public.app_settings (
  id                    boolean primary key default true,     -- singleton guard
  app_name              text not null default 'Network Print Hub',
  organization_name     text,
  sso_portal_url        text,
  default_printer_id    text,
  scanning_enabled      boolean not null default true,
  retention_days        integer not null default 90,          -- 0 = keep forever
  max_upload_mb         integer not null default 25,
  onboarding_completed  boolean not null default false,
  updated_at            timestamptz not null default now(),
  updated_by            uuid references auth.users (id) on delete set null,
  constraint app_settings_singleton check (id)
);

comment on table public.app_settings is 'Single-row app configuration edited by admins via server actions.';

-- Seed the singleton (fresh installs start un-onboarded -> setup wizard).
insert into public.app_settings (id) values (true) on conflict (id) do nothing;

-- ---------------------------------------------------------------------
-- printer_settings — per-printer overrides (printers themselves come from CUPS)
-- ---------------------------------------------------------------------
create table public.printer_settings (
  printer_id         text primary key,
  nickname           text,
  location_override  text,
  is_hidden          boolean not null default false,
  updated_at         timestamptz not null default now()
);

comment on table public.printer_settings is 'Admin overrides layered on top of CUPS-discovered printers.';

-- ---------------------------------------------------------------------
-- scan_jobs
-- ---------------------------------------------------------------------
create table public.scan_jobs (
  id              uuid primary key default uuid_generate_v4(),
  user_id         uuid not null references auth.users (id) on delete cascade,
  file_name       text not null,
  file_url        text,
  file_size       bigint,
  scanner_id      text not null,
  scanner_name    text,
  status          public.scan_job_status not null default 'pending',
  resolution      integer,
  color_mode      text,
  format          text,
  print_job_id    uuid references public.print_jobs (id) on delete set null,
  error_message   text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index scan_jobs_user_id_idx on public.scan_jobs (user_id);
create index scan_jobs_created_idx on public.scan_jobs (created_at desc);

create trigger app_settings_set_updated_at
  before update on public.app_settings
  for each row execute function public.set_updated_at();

create trigger printer_settings_set_updated_at
  before update on public.printer_settings
  for each row execute function public.set_updated_at();

create trigger scan_jobs_set_updated_at
  before update on public.scan_jobs
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- Grants (new entities are not auto-exposed under the current default)
-- ---------------------------------------------------------------------
grant select on public.app_settings to authenticated;
grant select on public.printer_settings to authenticated;
grant select, insert, update, delete on public.scan_jobs to authenticated;
grant all on public.app_settings to service_role;
grant all on public.printer_settings to service_role;
grant all on public.scan_jobs to service_role;

-- ---------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------
alter table public.app_settings     enable row level security;
alter table public.printer_settings enable row level security;
alter table public.scan_jobs        enable row level security;

-- Everyone signed in can read config; writes go through the service role.
create policy "app_settings_read"
  on public.app_settings for select to authenticated using (true);
create policy "printer_settings_read"
  on public.printer_settings for select to authenticated using (true);

-- scan_jobs: own rows only for authenticated (auditors read all via service role).
create policy "scan_jobs_select_own"
  on public.scan_jobs for select to authenticated
  using (user_id = auth.uid() and public.jwt_has_printer_access());
create policy "scan_jobs_insert_own"
  on public.scan_jobs for insert to authenticated
  with check (user_id = auth.uid() and public.jwt_has_printer_access());
create policy "scan_jobs_update_own"
  on public.scan_jobs for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---------------------------------------------------------------------
-- Realtime + storage
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table public.scan_jobs;

insert into storage.buckets (id, name, public)
values ('scanned-files', 'scanned-files', false)
on conflict (id) do nothing;

create policy "scanned_files_insert_own"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'scanned-files'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.jwt_has_printer_access()
  );

create policy "scanned_files_select_own"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'scanned-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
