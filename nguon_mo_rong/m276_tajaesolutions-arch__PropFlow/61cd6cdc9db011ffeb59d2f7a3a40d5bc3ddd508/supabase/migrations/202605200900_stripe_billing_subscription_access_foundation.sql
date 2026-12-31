-- Stripe billing/subscription access foundation alignment.
-- Extends existing billing tables without replacing the current architecture.

alter table public.workspace_subscriptions
  add column if not exists plan_key text,
  add column if not exists plan_name text,
  add column if not exists latest_invoice_id text,
  add column if not exists payment_status text;

update public.workspace_subscriptions
set plan_key = coalesce(nullif(plan_key, ''), plan),
    plan_name = coalesce(nullif(plan_name, ''), initcap(plan)),
    payment_status = coalesce(nullif(payment_status, ''), case
      when status in ('active', 'trialing') then 'paid'
      when status in ('past_due', 'grace_period') then 'past_due'
      when status in ('unpaid', 'restricted') then 'unpaid'
      when status in ('canceled', 'cancelled') then 'canceled'
      else 'pending'
    end)
where plan_key is null or plan_name is null or payment_status is null;

alter table public.workspace_subscriptions
  alter column plan_key set default 'starter';

alter table public.workspace_subscriptions
  drop constraint if exists workspace_subscriptions_plan_key_check;
alter table public.workspace_subscriptions
  add constraint workspace_subscriptions_plan_key_check
  check (plan_key in ('starter', 'pro', 'business', 'enterprise'));

alter table public.workspace_subscriptions
  drop constraint if exists workspace_subscriptions_payment_status_check;
alter table public.workspace_subscriptions
  add constraint workspace_subscriptions_payment_status_check
  check (payment_status in ('paid', 'past_due', 'unpaid', 'pending', 'failed', 'canceled', 'refunded'));

create index if not exists workspace_subscriptions_workspace_status_idx
  on public.workspace_subscriptions (workspace_id, status);
create index if not exists workspace_subscriptions_payment_status_idx
  on public.workspace_subscriptions (payment_status);

create table if not exists public.subscription_plans (
  id uuid primary key default gen_random_uuid(),
  plan_key text not null unique,
  plan_name text not null,
  display_price text not null,
  price_monthly numeric(12,2),
  description text,
  is_featured boolean not null default false,
  sort_order integer not null default 100,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.subscription_plans
  drop constraint if exists subscription_plans_plan_key_check;
alter table public.subscription_plans
  add constraint subscription_plans_plan_key_check
  check (plan_key in ('starter', 'pro', 'business', 'enterprise'));

insert into public.subscription_plans (plan_key, plan_name, display_price, price_monthly, description, is_featured, sort_order, metadata)
values
  ('starter', 'Starter', '$49/mo', 49, 'Solo hosts and small landlords', false, 10, '{"support":"standard","recommended_for":"small portfolios"}'::jsonb),
  ('pro', 'Pro', '$129/mo', 129, 'Growing property managers and teams', true, 20, '{"support":"priority email","recommended_for":"team workflows"}'::jsonb),
  ('business', 'Business', '$299/mo', 299, 'Larger operations and real estate teams', false, 30, '{"support":"priority","recommended_for":"larger operations"}'::jsonb),
  ('enterprise', 'Business / Enterprise', 'Custom', null, 'Custom onboarding and contract terms', false, 40, '{"support":"guided onboarding","recommended_for":"enterprise"}'::jsonb)
on conflict (plan_key) do update
set plan_name = excluded.plan_name,
    display_price = excluded.display_price,
    price_monthly = excluded.price_monthly,
    description = excluded.description,
    is_featured = excluded.is_featured,
    sort_order = excluded.sort_order,
    metadata = excluded.metadata,
    updated_at = now();

alter table public.subscription_plans enable row level security;

drop policy if exists subscription_plans_select_authenticated on public.subscription_plans;
create policy subscription_plans_select_authenticated
on public.subscription_plans
for select
to authenticated
using (auth.uid() is not null);

drop trigger if exists subscription_plans_updated_at on public.subscription_plans;
create trigger subscription_plans_updated_at
before update on public.subscription_plans
for each row execute function public.set_updated_at();

create or replace function public.can_view_billing(target_workspace_id uuid)
returns boolean
language sql
security definer
set search_path = public
as $$
  select (
    public.has_workspace_role(target_workspace_id, array['workspace_owner','accountant'])
    or public.is_platform_admin(auth.uid())
  );
$$;
