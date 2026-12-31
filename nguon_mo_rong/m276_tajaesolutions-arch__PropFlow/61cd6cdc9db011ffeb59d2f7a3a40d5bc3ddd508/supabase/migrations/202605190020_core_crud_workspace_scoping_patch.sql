-- Core CRUD workspace-scoping patch: additive field alignment + strict table RLS enablement.

alter table public.maintenance_work_orders add column if not exists issue_title text;
alter table public.maintenance_work_orders add column if not exists issue_description text;
alter table public.maintenance_work_orders add column if not exists assigned_to uuid;

-- Keep backwards compatibility for legacy `title`/`description`/`assigned_maintenance_id`.
update public.maintenance_work_orders
set issue_title = coalesce(issue_title, title),
    issue_description = coalesce(issue_description, description),
    assigned_to = coalesce(assigned_to, assigned_maintenance_id)
where issue_title is null
   or issue_description is null
   or assigned_to is null;

-- Ensure all core workspace-owned tables have RLS switched on.
alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.properties enable row level security;
alter table public.contacts enable row level security;
alter table public.bookings enable row level security;
alter table public.cleaning_tasks enable row level security;
alter table public.maintenance_work_orders enable row level security;
alter table public.notifications enable row level security;
alter table public.activity_logs enable row level security;
