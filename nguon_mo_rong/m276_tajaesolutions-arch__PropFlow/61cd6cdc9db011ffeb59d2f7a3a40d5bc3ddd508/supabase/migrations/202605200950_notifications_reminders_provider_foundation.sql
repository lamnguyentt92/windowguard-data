-- Notifications reminders/provider foundation alignment
create table if not exists public.scheduled_reminders (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete set null,
  related_entity_type text not null,
  related_entity_id uuid,
  reminder_type text not null,
  scheduled_for timestamptz not null,
  status text not null default 'scheduled' check (status in ('scheduled','processing','sent','skipped','failed','cancelled')),
  channel text not null default 'in_app' check (channel in ('in_app','email','sms','whatsapp')),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists scheduled_reminders_workspace_idx on public.scheduled_reminders (workspace_id);
create index if not exists scheduled_reminders_user_idx on public.scheduled_reminders (user_id);
create index if not exists scheduled_reminders_status_idx on public.scheduled_reminders (status);
create index if not exists scheduled_reminders_schedule_idx on public.scheduled_reminders (scheduled_for);
create index if not exists scheduled_reminders_entity_idx on public.scheduled_reminders (related_entity_type, related_entity_id);

drop trigger if exists scheduled_reminders_updated_at on public.scheduled_reminders;
create trigger scheduled_reminders_updated_at
before update on public.scheduled_reminders
for each row execute function public.set_updated_at();

alter table public.scheduled_reminders enable row level security;

drop policy if exists scheduled_reminders_select_policy on public.scheduled_reminders;
create policy scheduled_reminders_select_policy on public.scheduled_reminders
for select to authenticated
using (
  public.user_is_active_workspace_member(workspace_id, auth.uid())
  and (
    user_id is null
    or user_id = auth.uid()
    or public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host','accountant'])
  )
);

drop policy if exists scheduled_reminders_insert_policy on public.scheduled_reminders;
create policy scheduled_reminders_insert_policy on public.scheduled_reminders
for insert to authenticated
with check (
  public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host'])
  and (user_id is null or public.user_is_active_workspace_member(workspace_id, user_id))
);

drop policy if exists scheduled_reminders_update_policy on public.scheduled_reminders;
create policy scheduled_reminders_update_policy on public.scheduled_reminders
for update to authenticated
using (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']))
with check (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']));
