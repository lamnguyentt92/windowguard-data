alter table public.workspaces add column if not exists subscription_plan text;
alter table public.workspaces add column if not exists subscription_status text;
alter table public.workspaces add column if not exists trial_started_at timestamptz;
alter table public.workspaces add column if not exists trial_ends_at timestamptz;
alter table public.workspaces add column if not exists billing_status text;
alter table public.workspaces add column if not exists payment_status text;
alter table public.workspaces add column if not exists payment_failed_at timestamptz;
alter table public.workspaces add column if not exists grace_period_ends_at timestamptz;
alter table public.workspaces add column if not exists stripe_customer_id text;
alter table public.workspaces add column if not exists stripe_subscription_id text;
alter table public.workspaces add column if not exists stripe_price_id text;
alter table public.workspaces add column if not exists billing_email text;
alter table public.workspaces add column if not exists billing_restricted_at timestamptz;

alter table public.workspaces drop constraint if exists workspaces_subscription_status_check;
alter table public.workspaces add constraint workspaces_subscription_status_check
  check (subscription_status is null or subscription_status in ('trialing','active','past_due','unpaid','cancelled','incomplete','incomplete_expired','paused','none'));

alter table public.workspaces drop constraint if exists workspaces_billing_status_check;
alter table public.workspaces add constraint workspaces_billing_status_check
  check (billing_status is null or billing_status in ('good_standing','trialing','payment_failed','grace_period','restricted','cancelled','manual_review'));

create table if not exists public.workspace_invoices (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  stripe_invoice_id text,
  amount_due numeric(12,2) not null default 0,
  amount_paid numeric(12,2) not null default 0,
  currency text not null default 'USD',
  invoice_status text not null default 'draft',
  invoice_url text,
  hosted_invoice_url text,
  due_date timestamptz,
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.billing_events add column if not exists source text;
update public.billing_events set source = coalesce(source, provider, 'stripe') where source is null;

alter table public.workspace_invoices enable row level security;
drop policy if exists workspace_invoices_select_billing_roles on public.workspace_invoices;
create policy workspace_invoices_select_billing_roles
on public.workspace_invoices for select to authenticated
using (public.can_view_billing(workspace_id));
