-- 039_student_bsi_virtual_accounts.sql
-- Student-level Virtual Account tracking for Bank BSI operations.

create table if not exists public.student_virtual_accounts (
  id uuid primary key default gen_random_uuid(),
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  provider text not null default 'bsi',
  bank_code text not null default 'BSI',
  va_number text not null,
  account_name text,
  balance numeric(14,2) not null default 0,
  status text not null default 'active' check (status in ('active', 'inactive', 'expired')),
  last_sync_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (provider, bank_code, va_number)
);

create unique index if not exists idx_student_virtual_accounts_active_mahasiswa_provider
  on public.student_virtual_accounts(mahasiswa_id, provider, bank_code)
  where deleted_at is null;

create index if not exists idx_student_virtual_accounts_mahasiswa
  on public.student_virtual_accounts(mahasiswa_id)
  where deleted_at is null;

do $$
begin
  if not exists (select 1 from pg_trigger where tgname = 'trg_student_virtual_accounts_updated') then
    create trigger trg_student_virtual_accounts_updated
    before update on public.student_virtual_accounts
    for each row execute procedure public.set_updated_at();
  end if;
end $$;

alter table public.student_virtual_accounts enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'student_virtual_accounts' and policyname = 'Service role manage student virtual accounts'
  ) then
    create policy "Service role manage student virtual accounts"
    on public.student_virtual_accounts
    for all
    using (auth.role() = 'service_role')
    with check (auth.role() = 'service_role');
  end if;
end $$;

insert into public.menus (key, label, href, icon, parent_key, sort_order, roles, is_active)
values (
  'keuangan.mahasiswa',
  'Mahasiswa & VA',
  '/dashboard/keuangan/mahasiswa',
  'Users',
  'keuangan',
  145,
  ARRAY['Admin', 'Keuangan', 'Bendahara'],
  true
)
on conflict (key) do update
set
  label = excluded.label,
  href = excluded.href,
  icon = excluded.icon,
  parent_key = excluded.parent_key,
  sort_order = excluded.sort_order,
  roles = excluded.roles,
  is_active = excluded.is_active;

