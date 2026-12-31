create extension if not exists "pgcrypto";

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  report_type text not null check (report_type in ('owner_report','revenue_report','expense_report','property_performance','occupancy','cleaning_cost','maintenance_cost','booking_summary','workspace_summary')),
  title text not null,
  description text,
  status text not null default 'draft' check (status in ('draft','generated','exported','archived')),
  date_from date,
  date_to date,
  property_id uuid references public.properties(id) on delete set null,
  owner_id uuid references public.profiles(id) on delete set null,
  generated_by uuid references public.profiles(id) on delete set null,
  generated_for_user_id uuid references public.profiles(id) on delete set null,
  filters jsonb not null default '{}'::jsonb,
  summary jsonb not null default '{}'::jsonb,
  metrics jsonb not null default '{}'::jsonb,
  file_asset_id uuid references public.file_uploads(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reports_date_range_check check (date_from is null or date_to is null or date_from <= date_to)
);

create index if not exists reports_workspace_created_idx on public.reports (workspace_id, created_at desc);
create index if not exists reports_workspace_type_status_idx on public.reports (workspace_id, report_type, status);

alter table public.report_exports add column if not exists report_id uuid references public.reports(id) on delete set null;
alter table public.report_exports add column if not exists export_type text;
alter table public.report_exports add column if not exists file_asset_id uuid references public.file_uploads(id) on delete set null;
alter table public.report_exports add column if not exists exported_by uuid references public.profiles(id) on delete set null;
alter table public.report_exports add column if not exists exported_at timestamptz not null default now();
alter table public.report_exports add column if not exists metadata jsonb not null default '{}'::jsonb;
update public.report_exports set export_type = coalesce(export_type, format);
alter table public.report_exports alter column export_type set default 'csv';
alter table public.report_exports drop constraint if exists report_exports_export_type_check;
alter table public.report_exports add constraint report_exports_export_type_check check (export_type in ('pdf','csv'));

alter table public.reports enable row level security;

drop policy if exists reports_select_authorized on public.reports;
create policy reports_select_authorized on public.reports for select to authenticated using (
  public.has_workspace_role(workspace_id, array['workspace_owner','owner_admin','company_admin','property_manager','host','accountant'])
  or (public.has_workspace_role(workspace_id, array['owner']) and (generated_for_user_id = auth.uid() or owner_id = auth.uid() or (property_id is not null and public.can_access_property(workspace_id, property_id))))
);

drop policy if exists reports_insert_authorized on public.reports;
create policy reports_insert_authorized on public.reports for insert to authenticated with check (
  public.has_workspace_role(workspace_id, array['workspace_owner','owner_admin','company_admin','property_manager','host','accountant'])
);

drop policy if exists reports_update_authorized on public.reports;
create policy reports_update_authorized on public.reports for update to authenticated using (
  public.has_workspace_role(workspace_id, array['workspace_owner','owner_admin','company_admin','property_manager','host','accountant'])
) with check (
  public.has_workspace_role(workspace_id, array['workspace_owner','owner_admin','company_admin','property_manager','host','accountant'])
);
