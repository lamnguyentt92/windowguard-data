create extension if not exists "pgcrypto";

alter table public.owner_reports add column if not exists period_start date;
alter table public.owner_reports add column if not exists period_end date;
alter table public.owner_reports add column if not exists summary jsonb not null default '{}'::jsonb;
alter table public.owner_reports add column if not exists revenue_total numeric not null default 0;
alter table public.owner_reports add column if not exists expense_total numeric not null default 0;
alter table public.owner_reports add column if not exists net_profit numeric not null default 0;
alter table public.owner_reports add column if not exists owner_payout numeric not null default 0;
alter table public.owner_reports add column if not exists occupancy_rate numeric not null default 0;
alter table public.owner_reports add column if not exists booking_count integer not null default 0;
alter table public.owner_reports add column if not exists cleaning_cost_total numeric not null default 0;
alter table public.owner_reports add column if not exists maintenance_cost_total numeric not null default 0;
alter table public.owner_reports add column if not exists file_id uuid;
alter table public.owner_reports add column if not exists generated_by uuid references public.profiles(id) on delete set null;
alter table public.owner_reports add column if not exists generated_at timestamptz;
alter table public.owner_reports add column if not exists sent_at timestamptz;
alter table public.owner_reports add column if not exists owner_visible boolean not null default false;
alter table public.owner_reports add column if not exists metadata jsonb not null default '{}'::jsonb;

update public.owner_reports set period_start = coalesce(period_start, start_date) where period_start is null;
update public.owner_reports set period_end = coalesce(period_end, end_date) where period_end is null;

create index if not exists owner_reports_workspace_idx on public.owner_reports (workspace_id);
create index if not exists owner_reports_owner_visible_idx on public.owner_reports (workspace_id, owner_visible, owner_id, property_id);

alter table public.report_schedules add column if not exists owner_id uuid references public.owners(id) on delete cascade;
alter table public.report_schedules add column if not exists property_id uuid references public.properties(id) on delete cascade;
alter table public.report_schedules add column if not exists delivery_channel text not null default 'email';
alter table public.report_schedules add column if not exists enabled boolean not null default false;
alter table public.report_schedules add column if not exists metadata jsonb not null default '{}'::jsonb;

update public.report_schedules set enabled = coalesce(enabled, is_enabled);

alter table public.report_schedules drop constraint if exists report_schedules_delivery_channel_check;
alter table public.report_schedules add constraint report_schedules_delivery_channel_check check (delivery_channel in ('email','in_app'));

alter table public.owner_reports enable row level security;

drop policy if exists owner_reports_select_authorized on public.owner_reports;
create policy owner_reports_select_authorized on public.owner_reports for select to authenticated using (
  public.owner_report_context_is_scoped(workspace_id, property_id, owner_id, contact_id)
  and (
    public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host','accountant'])
    or (owner_visible = true and (owner_id = auth.uid() or (property_id is not null and public.can_access_property(workspace_id, property_id))))
  )
);
