-- 0030: la parte de Stripe del historial pasa a una función propia, upsert_stripe_history.
--   * El trigger de tenant_subscriptions (0029) la sigue usando para la suscripción actual del comercio.
--   * La sincronización con Stripe (lib/stripe/sync.ts) la llama DIRECTAMENTE cuando llega un aviso de una
--     suscripción ANTERIOR que ya terminó (p. ej. el "deleted" de la vieja llega después de que el dueño se
--     volvió a suscribir): así esa suscripción queda bien en el historial sin pisar la vigente.
-- Solo service role.

create function public.upsert_stripe_history(
  p_tenant uuid, p_subscription text, p_plan text, p_interval text, p_status public.subscription_status,
  p_started timestamptz, p_period_end timestamptz, p_cancel_at_period_end boolean, p_canceled_at timestamptz
) returns void
language plpgsql security definer set search_path = '' as $$
declare v_prev public.subscription_history; v_terminal boolean := p_status in ('canceled', 'incomplete_expired'); v_reason text;
begin
  select * into v_prev from public.subscription_history where stripe_subscription_id = p_subscription for update;
  if v_prev.id is not null and v_prev.tenant_id <> p_tenant then raise exception 'TENANT_MISMATCH'; end if;
  if v_terminal then
    -- Por qué terminó: se decide con el estado ANTERIOR de esa misma suscripción.
    if v_prev.id is not null and v_prev.ended_at is not null then v_reason := v_prev.end_reason;
    elsif p_status = 'incomplete_expired' then v_reason := 'payment_failed';
    elsif coalesce(v_prev.cancel_at_period_end, false) or p_cancel_at_period_end then v_reason := 'period_end';
    elsif v_prev.status in ('past_due', 'unpaid') then v_reason := 'payment_failed';
    else v_reason := 'canceled'; end if;
  end if;

  if v_prev.id is null then
    insert into public.subscription_history (tenant_id, source, stripe_subscription_id, plan_id, billing_interval, status,
                                             started_at, current_period_end, cancel_at_period_end, failed_at, ended_at, end_reason)
    values (p_tenant, 'stripe', p_subscription, p_plan, p_interval, p_status, coalesce(p_started, now()), p_period_end,
            coalesce(p_cancel_at_period_end, false),
            case when p_status in ('past_due', 'unpaid', 'incomplete_expired') then now() end,
            case when v_terminal then coalesce(p_canceled_at, now()) end, v_reason);
  else
    update public.subscription_history
       set plan_id = p_plan,
           billing_interval = coalesce(p_interval, billing_interval),
           status = p_status,
           current_period_end = coalesce(p_period_end, current_period_end),
           cancel_at_period_end = coalesce(p_cancel_at_period_end, false),
           failed_at = case when p_status in ('past_due', 'unpaid', 'incomplete_expired') then coalesce(failed_at, now()) else failed_at end,
           ended_at = case when v_terminal then coalesce(ended_at, now()) end,
           end_reason = case when v_terminal then v_reason end,
           updated_at = now()
     where id = v_prev.id;
  end if;
end;
$$;
revoke execute on function public.upsert_stripe_history(uuid, text, text, text, public.subscription_status, timestamptz, timestamptz, boolean, timestamptz) from public, anon, authenticated;
grant execute on function public.upsert_stripe_history(uuid, text, text, text, public.subscription_status, timestamptz, timestamptz, boolean, timestamptz) to service_role;

create or replace function public.track_subscription_history() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_prev public.subscription_history;
  v_old_stripe text := case when tg_op = 'UPDATE' then old.stripe_subscription_id end;
  v_old_comp timestamptz := case when tg_op = 'UPDATE' then old.comp_access_until end;
  v_old_plan text := case when tg_op = 'UPDATE' then old.plan_id end;
begin
  -- ── Suscripción de Stripe ──
  -- Si el comercio pasó a OTRA suscripción, la anterior queda cerrada (no se borra).
  if v_old_stripe is not null and v_old_stripe is distinct from new.stripe_subscription_id then
    update public.subscription_history
       set ended_at = coalesce(ended_at, now()), end_reason = coalesce(end_reason, 'replaced'), updated_at = now()
     where stripe_subscription_id = v_old_stripe;
  end if;
  if new.stripe_subscription_id is not null then
    perform public.upsert_stripe_history(new.tenant_id, new.stripe_subscription_id, new.plan_id, new.billing_interval, new.status,
                                         coalesce(new.billing_cycle_anchor, new.current_period_start), new.current_period_end,
                                         new.cancel_at_period_end, new.canceled_at);
  end if;

  -- ── Acceso de cortesía (asignado por el equipo de la plataforma) ──
  if tg_op = 'INSERT' and new.comp_access_until is null then return null; end if;
  if tg_op = 'UPDATE' and new.comp_access_until is not distinct from v_old_comp
     and (new.comp_access_until is null or new.plan_id is not distinct from v_old_plan or new.stripe_subscription_id is not null) then
    return null;
  end if;

  select * into v_prev from public.subscription_history
   where tenant_id = new.tenant_id and source = 'complimentary' and ended_at is null
   order by started_at desc limit 1 for update;

  if new.comp_access_until is null then
    -- Quitado: si ya había vencido, fue un vencimiento; si no, se revocó antes de tiempo.
    if v_prev.id is not null then
      update public.subscription_history
         set ended_at = least(now(), v_prev.comp_access_until),
             end_reason = case when v_prev.comp_access_until <= now() then 'period_end' else 'revoked' end,
             updated_at = now()
       where id = v_prev.id;
    end if;
  elsif v_prev.id is not null and v_prev.comp_access_until > now() then
    -- Cortesía vigente: se extiende o cambia de plan (misma cortesía).
    update public.subscription_history
       set plan_id = new.plan_id, comp_access_until = new.comp_access_until, current_period_end = new.comp_access_until, updated_at = now()
     where id = v_prev.id;
  else
    -- La anterior ya venció (queda como vencida) y empieza una nueva.
    if v_prev.id is not null then
      update public.subscription_history set ended_at = v_prev.comp_access_until, end_reason = 'period_end', updated_at = now() where id = v_prev.id;
    end if;
    insert into public.subscription_history (tenant_id, source, plan_id, status, started_at, current_period_end, comp_access_until)
    values (new.tenant_id, 'complimentary', new.plan_id, 'active', now(), new.comp_access_until, new.comp_access_until);
  end if;
  return null;
end;
$$;
revoke execute on function public.track_subscription_history() from public, anon, authenticated;
