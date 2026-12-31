-- Network Print Hub — initial schema
-- =====================================================================
-- NOTE ON SEPARATION OF CONCERNS:
-- This app does NOT own user management / RBAC. The central Identity/SSO
-- app is the source of truth. Here we only keep a lightweight `profiles`
-- mirror carrying the single flag this app cares about:
--   has_printer_app_access
-- In production this flag would be provisioned by the Identity app (e.g.
-- via a service-role sync or a shared claim). Locally we seed it so the
-- end-to-end flow is testable.
-- =====================================================================

create extension if not exists "uuid-ossp";

-- ---------------------------------------------------------------------
-- Enum: print job lifecycle
-- ---------------------------------------------------------------------
create type public.print_job_status as enum (
  'pending',
  'printing',
  'completed',
  'failed'
);

-- ---------------------------------------------------------------------
-- profiles: mirror of auth.users + the app-access flag
-- ---------------------------------------------------------------------
create table public.profiles (
  id                       uuid primary key references auth.users (id) on delete cascade,
  email                    text,
  full_name                text,
  avatar_url               text,
  has_printer_app_access   boolean not null default false,
  -- Auditors may view ALL print jobs (Module D). Provisioned by Identity app.
  is_print_auditor         boolean not null default false,
  created_at               timestamptz not null default now(),
  updated_at               timestamptz not null default now()
);

comment on table public.profiles is
  'Lightweight mirror of auth.users. has_printer_app_access is provisioned by the central Identity app; this app only reads it.';

-- ---------------------------------------------------------------------
-- print_jobs: one row per print request
-- ---------------------------------------------------------------------
create table public.print_jobs (
  id            uuid primary key default uuid_generate_v4(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  file_name     text not null,
  file_url      text,                       -- storage path/URL of the saved copy
  file_size     bigint,
  printer_id    text not null,              -- CUPS printer name / IPP uri id
  printer_name  text,                       -- human-friendly name for display
  status        public.print_job_status not null default 'pending',
  cups_job_id   text,                       -- id returned by CUPS/IPP after submit
  error_message text,
  created_at    timestamptz not null default now(),   -- the "timestamp" column
  updated_at    timestamptz not null default now()
);

create index print_jobs_user_id_idx  on public.print_jobs (user_id);
create index print_jobs_status_idx   on public.print_jobs (status);
create index print_jobs_created_idx  on public.print_jobs (created_at desc);

comment on table public.print_jobs is 'Audit log of every print job initiated through the Print Hub.';

-- ---------------------------------------------------------------------
-- updated_at trigger helper
-- ---------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

create trigger print_jobs_set_updated_at
  before update on public.print_jobs
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- Auto-create a profile row when a new auth user appears
-- ---------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, avatar_url, has_printer_app_access, is_print_auditor)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.raw_user_meta_data ->> 'avatar_url',
    -- Respect flags passed by the Identity app at provisioning time,
    -- otherwise default to false.
    coalesce((new.raw_user_meta_data ->> 'has_printer_app_access')::boolean, false),
    coalesce((new.raw_user_meta_data ->> 'is_print_auditor')::boolean, false)
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- Custom Access Token Hook: inject has_printer_app_access into the JWT
-- so middleware can gate routes without a DB round-trip.
-- Enabled in config.toml under [auth.hook.custom_access_token].
-- ---------------------------------------------------------------------
create or replace function public.custom_access_token_hook(event jsonb)
returns jsonb
language plpgsql
stable
as $$
declare
  claims jsonb;
  has_access boolean;
  is_auditor boolean;
begin
  select p.has_printer_app_access, p.is_print_auditor
    into has_access, is_auditor
  from public.profiles p
  where p.id = (event ->> 'user_id')::uuid;

  claims := event -> 'claims';

  has_access := coalesce(has_access, false);
  is_auditor := coalesce(is_auditor, false);

  claims := jsonb_set(claims, '{has_printer_app_access}', to_jsonb(has_access));
  claims := jsonb_set(claims, '{is_print_auditor}', to_jsonb(is_auditor));

  event := jsonb_set(event, '{claims}', claims);
  return event;
end;
$$;

-- Grant the auth admin role access to run the hook + read profiles
grant usage on schema public to supabase_auth_admin;
grant execute on function public.custom_access_token_hook(jsonb) to supabase_auth_admin;
grant select on public.profiles to supabase_auth_admin;
revoke execute on function public.custom_access_token_hook(jsonb) from authenticated, anon, public;

-- ---------------------------------------------------------------------
-- Grants
-- New public entities are NOT auto-exposed to the Data API roles under the
-- current Supabase default, so grant explicitly. RLS (below) still governs
-- which *rows* each role can touch.
-- ---------------------------------------------------------------------
grant usage on schema public to anon, authenticated, service_role;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.print_jobs to authenticated;
-- service_role backs the server-side auditor dashboard + status poller.
grant all on public.profiles to service_role;
grant all on public.print_jobs to service_role;

-- ---------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------
alter table public.profiles   enable row level security;
alter table public.print_jobs enable row level security;

-- Helper: does the current JWT carry printer app access?
create or replace function public.jwt_has_printer_access()
returns boolean
language sql
stable
as $$
  select coalesce(
    (auth.jwt() -> 'has_printer_app_access')::boolean,
    (select p.has_printer_app_access from public.profiles p where p.id = auth.uid()),
    false
  );
$$;

-- profiles: a user can read/update only their own profile
create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using (id = auth.uid());

-- The custom_access_token_hook runs as supabase_auth_admin, which is subject
-- to RLS. Without this policy the hook reads zero rows and the access claim
-- is minted as `false`. Allow the auth admin to read all profiles.
create policy "profiles_select_auth_admin"
  on public.profiles for select
  to supabase_auth_admin
  using (true);

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- print_jobs: authorized users can insert/select their OWN jobs.
create policy "print_jobs_select_own"
  on public.print_jobs for select
  to authenticated
  using (user_id = auth.uid() and public.jwt_has_printer_access());

create policy "print_jobs_insert_own"
  on public.print_jobs for insert
  to authenticated
  with check (user_id = auth.uid() and public.jwt_has_printer_access());

create policy "print_jobs_update_own"
  on public.print_jobs for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Auditor/admin dashboard reads happen through the service role (server-side),
-- which bypasses RLS by design.

-- ---------------------------------------------------------------------
-- Storage bucket for the saved digital copies
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('print-files', 'print-files', false)
on conflict (id) do nothing;

-- Users can upload to a folder named after their uid, and read their own files.
create policy "print_files_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'print-files'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.jwt_has_printer_access()
  );

create policy "print_files_select_own"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'print-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ---------------------------------------------------------------------
-- Realtime: broadcast print_jobs changes (respecting RLS) so the history
-- table updates status live (Module D).
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table public.print_jobs;
