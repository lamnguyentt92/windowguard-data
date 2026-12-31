create table if not exists public.property_availability_blocks (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade,
  start_date date not null,
  end_date date not null,
  reason text,
  status text not null default 'active' check (status in ('active','cancelled','archived')),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  check (start_date <= end_date)
);

create index if not exists property_availability_blocks_workspace_id_idx on public.property_availability_blocks(workspace_id);
create index if not exists property_availability_blocks_property_id_idx on public.property_availability_blocks(property_id);
create index if not exists property_availability_blocks_start_date_idx on public.property_availability_blocks(start_date);
create index if not exists property_availability_blocks_end_date_idx on public.property_availability_blocks(end_date);
create index if not exists property_availability_blocks_status_idx on public.property_availability_blocks(status);

alter table public.property_availability_blocks enable row level security;

drop policy if exists property_availability_blocks_select_policy on public.property_availability_blocks;
create policy property_availability_blocks_select_policy
on public.property_availability_blocks
for select
using (
  public.user_is_active_workspace_member(workspace_id, auth.uid())
);

drop policy if exists property_availability_blocks_manage_policy on public.property_availability_blocks;
create policy property_availability_blocks_manage_policy
on public.property_availability_blocks
for all
using (
  public.has_workspace_role(workspace_id, array['workspace_owner','owner_admin','company_admin','property_manager','host'])
)
with check (
  public.has_workspace_role(workspace_id, array['workspace_owner','owner_admin','company_admin','property_manager','host'])
);

drop trigger if exists property_availability_blocks_updated_at on public.property_availability_blocks;
create trigger property_availability_blocks_updated_at
before update on public.property_availability_blocks
for each row execute function public.set_updated_at();
