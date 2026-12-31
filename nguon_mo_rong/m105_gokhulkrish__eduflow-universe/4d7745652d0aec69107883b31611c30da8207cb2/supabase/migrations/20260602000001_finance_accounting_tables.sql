-- Patch 19: Finance & Accounting tables (transactions + budgets)

create table if not exists public.finance_accounts (
  id uuid primary key default gen_random_uuid(),
  date timestamptz not null default now(),
  description text not null,
  category text not null,
  type text not null check (type in ('income', 'expense')),
  amount numeric(12, 2) not null default 0,
  reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_finance_accounts_type on public.finance_accounts (type);
create index if not exists idx_finance_accounts_category on public.finance_accounts (category);

alter table public.finance_accounts enable row level security;

create table if not exists public.finance_budgets (
  id uuid primary key default gen_random_uuid(),
  category text not null,
  allocated numeric(12, 2) not null default 0,
  spent numeric(12, 2) not null default 0,
  fiscal_year text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (category, fiscal_year)
);

create index if not exists idx_finance_budgets_fiscal_year on public.finance_budgets (fiscal_year);

alter table public.finance_budgets enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_accounts' and policyname = 'finance_accounts_select') then
    create policy "finance_accounts_select" on public.finance_accounts for select to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_accounts' and policyname = 'finance_accounts_insert') then
    create policy "finance_accounts_insert" on public.finance_accounts for insert to authenticated with check (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_accounts' and policyname = 'finance_accounts_update') then
    create policy "finance_accounts_update" on public.finance_accounts for update to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_accounts' and policyname = 'finance_accounts_delete') then
    create policy "finance_accounts_delete" on public.finance_accounts for delete to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_budgets' and policyname = 'finance_budgets_select') then
    create policy "finance_budgets_select" on public.finance_budgets for select to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_budgets' and policyname = 'finance_budgets_insert') then
    create policy "finance_budgets_insert" on public.finance_budgets for insert to authenticated with check (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_budgets' and policyname = 'finance_budgets_update') then
    create policy "finance_budgets_update" on public.finance_budgets for update to authenticated using (true);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'finance_budgets' and policyname = 'finance_budgets_delete') then
    create policy "finance_budgets_delete" on public.finance_budgets for delete to authenticated using (true);
  end if;
end $$;
