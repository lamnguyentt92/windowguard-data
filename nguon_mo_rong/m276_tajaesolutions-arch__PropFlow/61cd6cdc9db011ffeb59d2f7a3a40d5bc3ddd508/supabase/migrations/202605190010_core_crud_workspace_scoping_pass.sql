-- Core CRUD + workspace scoping additive alignment pass

alter table public.workspaces add column if not exists subscription_plan text;

alter table public.workspace_members add column if not exists email text;
alter table public.workspace_members add column if not exists role text;
alter table public.workspace_members add column if not exists assigned_property_ids uuid[] not null default '{}';

alter table public.properties add column if not exists owner_id uuid;

alter table public.bookings add column if not exists guest_id uuid;
alter table public.bookings add column if not exists booking_platform text;
alter table public.bookings add column if not exists booking_status text;
alter table public.bookings add column if not exists special_notes text;

alter table public.cleaning_tasks add column if not exists title text;
alter table public.cleaning_tasks add column if not exists cleaning_date date;
alter table public.cleaning_tasks add column if not exists assigned_to uuid;
alter table public.cleaning_tasks add column if not exists checklist jsonb not null default '[]'::jsonb;
alter table public.cleaning_tasks add column if not exists notes text;
alter table public.cleaning_tasks add column if not exists issue_report text;

alter table public.maintenance_work_orders add column if not exists assigned_to uuid;
alter table public.maintenance_work_orders add column if not exists issue_title text;
alter table public.maintenance_work_orders add column if not exists issue_description text;
alter table public.maintenance_work_orders add column if not exists materials_needed text;

alter table public.notifications add column if not exists user_id uuid;
alter table public.notifications add column if not exists title text;
alter table public.notifications add column if not exists linked_route text;
alter table public.notifications add column if not exists is_read boolean not null default false;

alter table public.activity_logs add column if not exists user_id uuid;
alter table public.activity_logs add column if not exists entity_type text;
alter table public.activity_logs add column if not exists entity_id uuid;

update public.workspace_members
set email = p.email
from public.profiles p
where workspace_members.user_id = p.id
  and workspace_members.email is null;

update public.workspace_members
set role = coalesce(workspace_members.roles[1], 'host')
where workspace_members.role is null;

update public.properties
set owner_id = assigned_owner_id
where owner_id is null and assigned_owner_id is not null;

update public.bookings
set booking_platform = source
where booking_platform is null and source is not null;

update public.bookings
set booking_status = status
where booking_status is null and status is not null;

update public.bookings
set special_notes = notes
where special_notes is null and notes is not null;

update public.cleaning_tasks
set title = coalesce(title, 'Cleaning Task'),
    cleaning_date = coalesce(cleaning_date, scheduled_for::date),
    assigned_to = coalesce(assigned_to, assigned_cleaner_id),
    checklist = coalesce(checklist, checklist_items),
    notes = coalesce(notes, cleaner_notes)
where title is null
   or cleaning_date is null
   or assigned_to is null
   or checklist = '[]'::jsonb
   or notes is null;

update public.maintenance_work_orders
set assigned_to = coalesce(assigned_to, assigned_maintenance_id),
    issue_title = coalesce(issue_title, title),
    issue_description = coalesce(issue_description, description)
where assigned_to is null
   or issue_title is null
   or issue_description is null;

update public.notifications
set user_id = coalesce(user_id, recipient_user_id),
    title = coalesce(title, initcap(replace(coalesce(type, 'notification'), '_', ' '))),
    is_read = coalesce(is_read, status = 'read')
where user_id is null
   or title is null;

update public.activity_logs
set user_id = coalesce(user_id, actor_user_id);

create or replace function public.is_workspace_member(target_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.workspace_members wm
    where wm.workspace_id = target_workspace_id
      and wm.user_id = auth.uid()
      and wm.status = 'active'
  );
$$;

grant execute on function public.is_workspace_member(uuid) to authenticated;

create or replace function public.is_workspace_admin(target_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.has_workspace_role(target_workspace_id, array['workspace_owner','company_admin']);
$$;

grant execute on function public.is_workspace_admin(uuid) to authenticated;
