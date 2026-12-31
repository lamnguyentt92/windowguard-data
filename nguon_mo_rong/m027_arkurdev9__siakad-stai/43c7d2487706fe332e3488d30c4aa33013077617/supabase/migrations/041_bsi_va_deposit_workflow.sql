-- 041_bsi_va_deposit_workflow.sql
-- Generic BSI VA workflow for PMB, mahasiswa billing, and overpayment deposit.

create table if not exists public.payment_virtual_accounts (
  id uuid primary key default gen_random_uuid(),
  provider text not null default 'bsi',
  bank_code text not null default 'BSI',
  va_number text not null,
  account_name text not null,
  pmb_pendaftaran_id uuid references public.pmb_pendaftaran(id) on delete set null,
  mahasiswa_id uuid references public.mahasiswa(id) on delete set null,
  balance numeric(14,2) not null default 0,
  status text not null default 'active' check (status in ('active', 'inactive', 'expired')),
  expired_at timestamptz,
  last_sync_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (provider, bank_code, va_number)
);

create unique index if not exists idx_payment_va_active_pmb
  on public.payment_virtual_accounts(provider, bank_code, pmb_pendaftaran_id)
  where pmb_pendaftaran_id is not null and deleted_at is null;

create unique index if not exists idx_payment_va_active_mahasiswa
  on public.payment_virtual_accounts(provider, bank_code, mahasiswa_id)
  where mahasiswa_id is not null and deleted_at is null;

create index if not exists idx_payment_va_lookup
  on public.payment_virtual_accounts(provider, bank_code, va_number)
  where deleted_at is null;

create table if not exists public.payment_va_transactions (
  id uuid primary key default gen_random_uuid(),
  virtual_account_id uuid not null references public.payment_virtual_accounts(id) on delete cascade,
  provider text not null default 'bsi',
  bank_code text not null default 'BSI',
  event_id text not null,
  transaction_reference text,
  paid_at timestamptz not null default now(),
  amount numeric(14,2) not null check (amount > 0),
  allocated_amount numeric(14,2) not null default 0 check (allocated_amount >= 0),
  deposit_amount numeric(14,2) not null default 0 check (deposit_amount >= 0),
  status text not null default 'processed' check (status in ('received', 'processed', 'ignored', 'failed')),
  raw_payload jsonb not null default '{}'::jsonb,
  notes text,
  created_at timestamptz not null default now(),
  unique (provider, event_id)
);

create index if not exists idx_payment_va_transactions_va
  on public.payment_va_transactions(virtual_account_id, paid_at desc);

create table if not exists public.payment_deposit_ledger (
  id uuid primary key default gen_random_uuid(),
  virtual_account_id uuid not null references public.payment_virtual_accounts(id) on delete cascade,
  pmb_pendaftaran_id uuid references public.pmb_pendaftaran(id) on delete set null,
  mahasiswa_id uuid references public.mahasiswa(id) on delete set null,
  source_transaction_id uuid references public.payment_va_transactions(id) on delete set null,
  direction text not null check (direction in ('credit', 'debit')),
  amount numeric(14,2) not null check (amount > 0),
  balance_after numeric(14,2) not null default 0,
  description text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_payment_deposit_ledger_va
  on public.payment_deposit_ledger(virtual_account_id, created_at desc);

do $$
begin
  if not exists (select 1 from pg_trigger where tgname = 'trg_payment_virtual_accounts_updated') then
    create trigger trg_payment_virtual_accounts_updated
    before update on public.payment_virtual_accounts
    for each row execute procedure public.set_updated_at();
  end if;
end $$;

alter table public.payment_virtual_accounts enable row level security;
alter table public.payment_va_transactions enable row level security;
alter table public.payment_deposit_ledger enable row level security;

do $$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'payment_virtual_accounts' and policyname = 'Service role manage payment virtual accounts') then
    create policy "Service role manage payment virtual accounts" on public.payment_virtual_accounts for all using (auth.role() = 'service_role') with check (auth.role() = 'service_role');
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'payment_va_transactions' and policyname = 'Service role manage payment va transactions') then
    create policy "Service role manage payment va transactions" on public.payment_va_transactions for all using (auth.role() = 'service_role') with check (auth.role() = 'service_role');
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'payment_deposit_ledger' and policyname = 'Service role manage payment deposit ledger') then
    create policy "Service role manage payment deposit ledger" on public.payment_deposit_ledger for all using (auth.role() = 'service_role') with check (auth.role() = 'service_role');
  end if;
end $$;

insert into public.payment_virtual_accounts (
  provider, bank_code, va_number, account_name, mahasiswa_id, balance, status, last_sync_at, metadata, created_at, updated_at
)
select
  provider,
  bank_code,
  va_number,
  coalesce(account_name, 'Mahasiswa'),
  mahasiswa_id,
  balance,
  status,
  last_sync_at,
  jsonb_build_object('source', 'migrated_from_student_virtual_accounts', 'legacy_id', id),
  created_at,
  updated_at
from public.student_virtual_accounts
where deleted_at is null
on conflict (provider, bank_code, va_number) do update
set mahasiswa_id = coalesce(public.payment_virtual_accounts.mahasiswa_id, excluded.mahasiswa_id),
    account_name = excluded.account_name,
    balance = greatest(public.payment_virtual_accounts.balance, excluded.balance),
    updated_at = now();
