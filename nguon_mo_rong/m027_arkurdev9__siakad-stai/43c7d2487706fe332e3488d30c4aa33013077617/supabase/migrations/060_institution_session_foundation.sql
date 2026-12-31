-- M2 foundation: introduce an explicit institution boundary before tenant-scoping
-- the remaining business tables and queries.

create table if not exists public.institutions (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  timezone text not null default 'Asia/Jakarta',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint institutions_code_not_blank check (btrim(code) <> ''),
  constraint institutions_name_not_blank check (btrim(name) <> '')
);

insert into public.institutions (id, code, name, timezone, is_active)
select
  '00000000-0000-4000-9000-000000000001'::uuid,
  coalesce((select nullif(btrim(kode), '') from public.kampus where deleted_at is null order by created_at limit 1), 'STAI'),
  coalesce((select nullif(btrim(nama), '') from public.kampus where deleted_at is null order by created_at limit 1), 'STAI Al-Ittihad'),
  'Asia/Jakarta',
  true
on conflict (id) do nothing;

alter table public.institutions enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'institutions'
      and policyname = 'Service role manage institutions'
  ) then
    create policy "Service role manage institutions"
      on public.institutions for all to service_role
      using (true) with check (true);
  end if;
end
$$;

revoke all on table public.institutions from anon, authenticated;
grant all on table public.institutions to service_role;

do $$
begin
  if not exists (select 1 from pg_trigger where tgname = 'trg_institutions_updated') then
    create trigger trg_institutions_updated
      before update on public.institutions
      for each row execute function public.set_updated_at();
  end if;
end
$$;

-- The first migration preserves the current single-institution deployment by
-- backfilling every existing row into a deterministic default institution.
alter table public.users
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.users
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;
alter table public.users
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create index if not exists idx_users_institution_active
  on public.users(institution_id, is_active)
  where deleted_at is null;

alter table public.kampus
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.kampus
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;
alter table public.kampus
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create index if not exists idx_kampus_institution_active
  on public.kampus(institution_id, is_active)
  where deleted_at is null;

alter table public.fakultas
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.fakultas
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;
alter table public.fakultas
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create index if not exists idx_fakultas_institution_active
  on public.fakultas(institution_id, is_active);

alter table public.program_studi
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.program_studi
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;
alter table public.program_studi
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create index if not exists idx_program_studi_institution_active
  on public.program_studi(institution_id, is_active)
  where deleted_at is null;

alter table public.tahun_akademik
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.tahun_akademik
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;
alter table public.tahun_akademik
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create unique index if not exists uq_tahun_akademik_id_institution
  on public.tahun_akademik(id, institution_id);
create index if not exists idx_tahun_akademik_institution_active
  on public.tahun_akademik(institution_id, is_aktif);

alter table public.user_roles
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.user_roles ur
set institution_id = u.institution_id
from public.users u
where u.id = ur.user_id
  and ur.institution_id is distinct from u.institution_id;
alter table public.user_roles
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create index if not exists idx_user_roles_institution_user
  on public.user_roles(institution_id, user_id);

alter table public.role_menu_permissions
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.role_menu_permissions
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;
alter table public.role_menu_permissions
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
alter table public.role_menu_permissions
  drop constraint if exists role_menu_permissions_role_menu_key_key;
create unique index if not exists uq_role_menu_permissions_institution_role_menu
  on public.role_menu_permissions(institution_id, role, menu_key);

alter table public.auth_sessions
  add column if not exists institution_id uuid
  references public.institutions(id) on delete restrict;
update public.auth_sessions s
set institution_id = u.institution_id
from public.users u
where u.id = s.user_id
  and s.institution_id is distinct from u.institution_id;
alter table public.auth_sessions
  alter column institution_id set default '00000000-0000-4000-9000-000000000001'::uuid,
  alter column institution_id set not null;
create index if not exists idx_auth_sessions_institution_user_active
  on public.auth_sessions(institution_id, user_id, last_activity_at desc)
  where revoked_at is null;

alter table public.auth_sessions
  drop constraint if exists auth_sessions_active_academic_period_id_fkey;
alter table public.auth_sessions
  drop constraint if exists auth_sessions_period_institution_fkey;
alter table public.auth_sessions
  add constraint auth_sessions_period_institution_fkey
  foreign key (active_academic_period_id, institution_id)
  references public.tahun_akademik(id, institution_id)
  on delete set null (active_academic_period_id);

create or replace function public.enforce_user_role_institution()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  expected_institution_id uuid;
begin
  select institution_id into expected_institution_id
  from public.users
  where id = new.user_id;

  if expected_institution_id is null or new.institution_id <> expected_institution_id then
    raise exception 'Role assignment institution does not match the user institution.'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_user_roles_institution_guard on public.user_roles;
create trigger trg_user_roles_institution_guard
  before insert or update of user_id, institution_id on public.user_roles
  for each row execute function public.enforce_user_role_institution();

comment on table public.institutions is
  'Top-level tenant boundary. Business data must be scoped to one institution.';
comment on column public.auth_sessions.institution_id is
  'Immutable tenant context selected for this authenticated application session.';
