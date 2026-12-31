-- Notifications foundation pass: additive schema alignment and stricter RLS coverage.

alter table public.notifications add column if not exists user_id uuid references public.profiles(id) on delete set null;
alter table public.notifications add column if not exists recipient_member_id uuid references public.workspace_members(id) on delete set null;
alter table public.notifications add column if not exists linked_route text;
alter table public.notifications add column if not exists is_read boolean not null default false;

update public.notifications
set user_id = coalesce(user_id, recipient_user_id)
where user_id is null;

update public.notifications
set linked_route = coalesce(linked_route, action_url)
where linked_route is null;

update public.notifications
set is_read = (status = 'read' or read_at is not null)
where is_read is distinct from (status = 'read' or read_at is not null);

alter table public.notifications add column if not exists entity_type text;
alter table public.notifications add column if not exists entity_id uuid;
alter table public.notifications add column if not exists updated_at timestamptz not null default now();

alter table public.notification_preferences add column if not exists booking_notifications boolean not null default true;
alter table public.notification_preferences add column if not exists cleaning_notifications boolean not null default true;
alter table public.notification_preferences add column if not exists maintenance_notifications boolean not null default true;
alter table public.notification_preferences add column if not exists billing_notifications boolean not null default true;
alter table public.notification_preferences add column if not exists team_notifications boolean not null default true;
alter table public.notification_preferences add column if not exists report_notifications boolean not null default true;

create table if not exists public.notification_events (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  notification_id uuid references public.notifications(id) on delete set null,
  event_type text not null,
  channel text not null default 'in_app',
  provider text,
  status text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.notification_events enable row level security;

drop policy if exists notification_events_select_policy on public.notification_events;
create policy notification_events_select_policy on public.notification_events
for select to authenticated
using (public.user_is_active_workspace_member(workspace_id, auth.uid()) and public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host','accountant']));

drop policy if exists notification_events_insert_policy on public.notification_events;
create policy notification_events_insert_policy on public.notification_events
for insert to authenticated
with check (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']));
