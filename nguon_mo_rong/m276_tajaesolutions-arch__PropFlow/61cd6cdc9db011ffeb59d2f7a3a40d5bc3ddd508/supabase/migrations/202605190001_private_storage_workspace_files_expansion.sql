-- Private storage expansion: workspace-scoped buckets + workspace_files metadata table
create extension if not exists pgcrypto;

insert into storage.buckets (id, name, public)
values
  ('property-media', 'property-media', false),
  ('cleaning-media', 'cleaning-media', false),
  ('maintenance-media', 'maintenance-media', false),
  ('workspace-documents', 'workspace-documents', false),
  ('financial-documents', 'financial-documents', false)
on conflict (id) do update set public = false;

create table if not exists public.workspace_files (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  property_id uuid null references public.properties(id) on delete set null,
  related_type text null,
  related_id uuid null,
  bucket text not null,
  storage_path text not null,
  file_name text not null,
  file_type text null,
  mime_type text null,
  file_size bigint null,
  category text null,
  title text null,
  description text null,
  uploaded_by uuid null references public.profiles(id) on delete set null,
  visibility text not null default 'workspace' check (visibility in ('workspace','assigned_only','owner_visible','private_admin')),
  status text not null default 'active' check (status in ('active','archived','deleted')),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists workspace_files_workspace_id_idx on public.workspace_files(workspace_id);
create index if not exists workspace_files_property_id_idx on public.workspace_files(property_id);
create index if not exists workspace_files_related_idx on public.workspace_files(related_type, related_id);
create index if not exists workspace_files_uploaded_by_idx on public.workspace_files(uploaded_by);
create index if not exists workspace_files_category_idx on public.workspace_files(category);
create index if not exists workspace_files_status_idx on public.workspace_files(status);
create index if not exists workspace_files_created_at_idx on public.workspace_files(created_at);

alter table public.workspace_files enable row level security;

drop policy if exists workspace_files_select on public.workspace_files;
create policy workspace_files_select on public.workspace_files
for select to authenticated
using (
  public.is_workspace_member_active(workspace_id)
  and not public.is_profile_suspended(auth.uid())
);

drop policy if exists workspace_files_insert on public.workspace_files;
create policy workspace_files_insert on public.workspace_files
for insert to authenticated
with check (
  public.is_workspace_member_active(workspace_id)
  and not public.is_profile_suspended(auth.uid())
);

drop policy if exists workspace_files_update on public.workspace_files;
create policy workspace_files_update on public.workspace_files
for update to authenticated
using (
  public.is_workspace_member_active(workspace_id)
  and not public.is_profile_suspended(auth.uid())
)
with check (
  public.is_workspace_member_active(workspace_id)
  and not public.is_profile_suspended(auth.uid())
);
