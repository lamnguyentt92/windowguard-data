-- 0031: cada suscripción es un REGISTRO propio en el módulo de suscripciones, con sus pagos y reembolsos.
--
-- 1) payments.stripe_subscription_id: a qué suscripción pertenece cada pago (lo llena recordInvoice con el dato de
--    la factura de Stripe; los pagos viejos se completan con "Sync with Stripe"). Así un reembolso queda en el
--    registro de la suscripción que se reembolsó, no en la nueva.
-- 2) admin_list_subscription_history (reemplazo): una fila por suscripción con lo cobrado, lo reembolsado y su
--    último pago; is_current marca la suscripción vigente de cada comercio, que es la única con acciones (cambiar
--    plan, cancelar, reembolsar...). Nuevo filtro "complimentary".
-- 3) get_my_subscription_history (reemplazo): el dueño también ve lo pagado y reembolsado en cada suscripción.

alter table public.payments add column stripe_subscription_id text;
create index payments_subscription_idx on public.payments (stripe_subscription_id) where stripe_subscription_id is not null;

-- Resumen de pagos de UNA suscripción (solo para las funciones de abajo).
create function public.subscription_payment_summary(p_subscription text) returns jsonb
language sql stable set search_path = '' as $$
  select case when p_subscription is null then null else jsonb_build_object(
    'paid_cents', coalesce(sum(amount_cents) filter (where status = 'paid'), 0),
    'refunded_cents', coalesce(sum(amount_cents) filter (where status = 'refunded'), 0),
    'failed_count', count(*) filter (where status = 'failed'),
    'last', (select jsonb_build_object('status', p.status::text, 'amount_cents', p.amount_cents, 'at', coalesce(p.paid_at, p.created_at))
               from public.payments p where p.stripe_subscription_id = p_subscription order by p.created_at desc limit 1))
  end
  from public.payments where stripe_subscription_id = p_subscription;
$$;
revoke execute on function public.subscription_payment_summary(text) from public, anon, authenticated;

drop function public.admin_list_subscription_history(text, text, text, integer, integer);
create function public.admin_list_subscription_history(p_search text, p_outcome text, p_plan text, p_limit integer, p_offset integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_search text := nullif(btrim(coalesce(p_search, '')), ''); v_total bigint; v_rows jsonb; v_counts jsonb;
begin
  if not public.is_platform_admin() then raise exception 'FORBIDDEN' using errcode = '42501'; end if;
  if p_outcome not in ('all', 'new', 'active', 'canceling', 'pending', 'failed', 'canceled', 'expired', 'complimentary', 'refunded') then
    raise exception 'INVALID_FILTER';
  end if;
  if p_plan not in ('all', 'starter', 'pro', 'business') then raise exception 'INVALID_FILTER'; end if;
  p_limit := least(greatest(coalesce(p_limit, 20), 1), 100);
  p_offset := greatest(coalesce(p_offset, 0), 0);
  if v_search is not null then
    v_search := '%' || replace(replace(replace(v_search, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  end if;

  with base as (
    select h.id, h.tenant_id, t.name as tenant_name, t.status::text as tenant_status, h.source, h.plan_id, pl.name as plan_name,
           h.billing_interval, public.subscription_outcome(h) as outcome, h.started_at >= now() - interval '30 days' as is_new,
           h.started_at, h.ended_at, h.current_period_end, h.failed_at,
           public.subscription_payment_summary(h.stripe_subscription_id) as payments,
           -- La suscripción vigente del comercio: la de Stripe que tiene ahora, o la cortesía abierta.
           case when h.source = 'stripe' then h.stripe_subscription_id is not distinct from s.stripe_subscription_id
                else h.ended_at is null and s.comp_access_until is not null end as is_current,
           s.status::text as current_status, s.cancel_at_period_end as current_cancel_at_period_end,
           s.comp_access_until as current_comp_until, s.stripe_subscription_id is not null as current_has_stripe,
           o.id as owner_id, o.first_name || ' ' || o.last_name as owner_name, o.email::text as owner_email
      from public.subscription_history h
      join public.tenants t on t.id = h.tenant_id
      join public.plans pl on pl.id = h.plan_id
      left join public.tenant_subscriptions s on s.tenant_id = h.tenant_id
      left join lateral (select p.* from public.tenant_members m join public.profiles p on p.id = m.user_id
                          where m.tenant_id = h.tenant_id and m.role = 'owner' order by m.created_at limit 1) o on true
  ), searched as (
    select *, coalesce((payments ->> 'refunded_cents')::bigint, 0) > 0 as refunded from base
     where (v_search is null or tenant_name ilike v_search or owner_name ilike v_search or owner_email ilike v_search)
       and (p_plan = 'all' or plan_id = p_plan)
  ), page as (
    select * from searched
     where p_outcome = 'all' or (p_outcome = 'new' and is_new) or (p_outcome = 'refunded' and refunded)
        or (p_outcome = 'complimentary' and source = 'complimentary' and outcome = 'active') or outcome = p_outcome
  ), cut as (select * from page order by is_current desc, started_at desc, id limit p_limit offset p_offset)
  select (select count(*) from page),
         coalesce((select jsonb_agg(to_jsonb(cut) order by cut.is_current desc, cut.started_at desc, cut.id) from cut), '[]'::jsonb),
         (select jsonb_build_object(
            'all', count(*), 'new', count(*) filter (where is_new),
            'active', count(*) filter (where outcome = 'active'), 'canceling', count(*) filter (where outcome = 'canceling'),
            'pending', count(*) filter (where outcome = 'pending'), 'failed', count(*) filter (where outcome = 'failed'),
            'canceled', count(*) filter (where outcome = 'canceled'), 'expired', count(*) filter (where outcome = 'expired'),
            'complimentary', count(*) filter (where source = 'complimentary' and outcome = 'active'),
            'refunded', count(*) filter (where refunded))
            from searched)
    into v_total, v_rows, v_counts;
  return jsonb_build_object('total', v_total, 'rows', v_rows, 'counts', v_counts);
end;
$$;
revoke execute on function public.admin_list_subscription_history(text, text, text, integer, integer) from public, anon;
grant execute on function public.admin_list_subscription_history(text, text, text, integer, integer) to authenticated;

create or replace function public.get_my_subscription_history(p_tenant uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_tenant_owner(p_tenant) then raise exception 'Not found' using errcode = 'P0002'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', h.id, 'source', h.source, 'plan_id', h.plan_id, 'plan_name', pl.name, 'billing_interval', h.billing_interval,
             'outcome', public.subscription_outcome(h), 'started_at', h.started_at, 'ended_at', h.ended_at,
             'current_period_end', h.current_period_end,
             'payments', public.subscription_payment_summary(h.stripe_subscription_id)) order by h.started_at desc, h.id)
      from (select * from public.subscription_history where tenant_id = p_tenant order by started_at desc limit 50) h
      join public.plans pl on pl.id = h.plan_id), '[]'::jsonb);
end;
$$;
