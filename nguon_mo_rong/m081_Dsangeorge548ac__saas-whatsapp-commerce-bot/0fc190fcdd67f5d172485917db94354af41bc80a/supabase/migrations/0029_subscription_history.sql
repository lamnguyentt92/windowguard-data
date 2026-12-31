-- 0029: historial de suscripciones.
--
-- tenant_subscriptions guarda UNA fila por comercio (el estado actual) y se sobrescribía: al cancelar y volver a
-- suscribirse se perdía la anterior. Ahora subscription_history guarda UNA FILA POR SUSCRIPCIÓN (cada
-- suscripción de Stripe y cada acceso de cortesía), y nunca se borra al cambiar de suscripción.
--
-- La mantiene un trigger sobre tenant_subscriptions, así cubre TODOS los caminos que escriben ahí (webhook y
-- sincronización de Stripe, cortesía asignada o quitada por el equipo) sin tocar el código de la app.
--
-- Resultado visible de cada suscripción (subscription_outcome):
--   active     vigente                         canceling  vigente, se cancela al final del periodo
--   pending    esperando el primer pago        failed     pago fallido (en curso o terminó por impago)
--   canceled   cancelada antes de tiempo       expired    vencida: terminó su periodo sin renovarse
-- Lectura: el dueño ve las de su comercio (get_my_subscription_history); el staff de plataforma ve todas
-- (admin_list_subscription_history). Nadie escribe desde el navegador.

create table public.subscription_history (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants (id) on delete cascade,
  source text not null check (source in ('stripe', 'complimentary')),
  stripe_subscription_id text unique,
  plan_id text not null references public.plans (id),
  billing_interval text check (billing_interval in ('monthly', 'yearly')),
  status public.subscription_status not null,
  started_at timestamptz not null default now(),
  current_period_end timestamptz,
  cancel_at_period_end boolean not null default false,
  comp_access_until timestamptz,
  failed_at timestamptz,                      -- primera vez que falló un pago
  ended_at timestamptz,                       -- cuándo dejó de estar vigente (null = sigue)
  end_reason text check (end_reason in ('period_end', 'canceled', 'payment_failed', 'revoked', 'replaced')),
  updated_at timestamptz not null default now(),
  check ((source = 'stripe') = (stripe_subscription_id is not null))
);
create index subscription_history_tenant_idx on public.subscription_history (tenant_id, started_at desc);
create index subscription_history_started_idx on public.subscription_history (started_at desc, id);
create index subscription_history_plan_idx on public.subscription_history (plan_id);

alter table public.subscription_history enable row level security;
revoke all on public.subscription_history from anon, authenticated;
-- Sin políticas: solo se lee por las funciones de abajo (que comprueban dueño o staff).

-- ───────── Resultado visible ─────────
create function public.subscription_outcome(h public.subscription_history) returns text
language sql stable set search_path = '' as $$
  select case
    when h.ended_at is not null then
      case h.end_reason when 'period_end' then 'expired' when 'payment_failed' then 'failed' else 'canceled' end
    when h.source = 'complimentary' then case when h.comp_access_until <= now() then 'expired' else 'active' end
    when h.status in ('past_due', 'unpaid', 'incomplete_expired') then 'failed'
    when h.status in ('active', 'trialing') then case when h.cancel_at_period_end then 'canceling' else 'active' end
    else 'pending' end;
$$;

-- ───────── Trigger: mantiene el historial ─────────
create function public.track_subscription_history() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_prev public.subscription_history;
  v_terminal boolean;
  v_reason text;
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
    select * into v_prev from public.subscription_history where stripe_subscription_id = new.stripe_subscription_id for update;
    v_terminal := new.status in ('canceled', 'incomplete_expired');
    if v_terminal then
      -- Por qué terminó: se decide con el estado ANTERIOR de esa misma suscripción.
      if v_prev.id is not null and v_prev.ended_at is not null then v_reason := v_prev.end_reason;
      elsif new.status = 'incomplete_expired' then v_reason := 'payment_failed';
      elsif coalesce(v_prev.cancel_at_period_end, false) or new.cancel_at_period_end then v_reason := 'period_end';
      elsif v_prev.status in ('past_due', 'unpaid') then v_reason := 'payment_failed';
      else v_reason := 'canceled'; end if;
    end if;

    if v_prev.id is null then
      insert into public.subscription_history (tenant_id, source, stripe_subscription_id, plan_id, billing_interval, status,
                                               started_at, current_period_end, cancel_at_period_end, failed_at, ended_at, end_reason)
      values (new.tenant_id, 'stripe', new.stripe_subscription_id, new.plan_id, new.billing_interval, new.status,
              coalesce(new.billing_cycle_anchor, new.current_period_start, now()), new.current_period_end, new.cancel_at_period_end,
              case when new.status in ('past_due', 'unpaid', 'incomplete_expired') then now() end,
              case when v_terminal then coalesce(new.canceled_at, now()) end, v_reason);
    else
      update public.subscription_history
         set plan_id = new.plan_id,
             billing_interval = coalesce(new.billing_interval, billing_interval),
             status = new.status,
             current_period_end = coalesce(new.current_period_end, current_period_end),
             cancel_at_period_end = new.cancel_at_period_end,
             failed_at = case when new.status in ('past_due', 'unpaid', 'incomplete_expired') then coalesce(failed_at, now()) else failed_at end,
             ended_at = case when v_terminal then coalesce(ended_at, now()) end,
             end_reason = case when v_terminal then v_reason end,
             updated_at = now()
       where id = v_prev.id;
    end if;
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

create trigger tenant_subscriptions_history
  after insert or update on public.tenant_subscriptions
  for each row execute function public.track_subscription_history();

-- ───────── Lo que ya existía entra al historial ─────────
insert into public.subscription_history (tenant_id, source, stripe_subscription_id, plan_id, billing_interval, status, started_at,
                                         current_period_end, cancel_at_period_end, failed_at, ended_at, end_reason)
select s.tenant_id, 'stripe', s.stripe_subscription_id, s.plan_id, s.billing_interval, s.status,
       coalesce(s.billing_cycle_anchor, s.activated_at, s.current_period_start, s.updated_at), s.current_period_end, s.cancel_at_period_end,
       case when s.status in ('past_due', 'unpaid', 'incomplete_expired') then coalesce(s.past_due_since, s.updated_at) end,
       case when s.status in ('canceled', 'incomplete_expired') then coalesce(s.canceled_at, s.updated_at) end,
       case when s.status = 'incomplete_expired' then 'payment_failed'
            when s.status = 'canceled' and s.cancel_at_period_end then 'period_end'
            when s.status = 'canceled' then 'canceled' end
  from public.tenant_subscriptions s
 where s.stripe_subscription_id is not null
on conflict (stripe_subscription_id) do nothing;

insert into public.subscription_history (tenant_id, source, plan_id, status, started_at, current_period_end, comp_access_until)
select s.tenant_id, 'complimentary', s.plan_id, 'active', s.updated_at, s.comp_access_until, s.comp_access_until
  from public.tenant_subscriptions s
 where s.comp_access_until is not null;

-- ───────── Lectura: dueño del comercio ─────────
create function public.get_my_subscription_history(p_tenant uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_tenant_owner(p_tenant) then raise exception 'Not found' using errcode = 'P0002'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', h.id, 'source', h.source, 'plan_id', h.plan_id, 'plan_name', pl.name, 'billing_interval', h.billing_interval,
             'outcome', public.subscription_outcome(h), 'started_at', h.started_at, 'ended_at', h.ended_at,
             'current_period_end', h.current_period_end) order by h.started_at desc, h.id)
      from (select * from public.subscription_history where tenant_id = p_tenant order by started_at desc limit 50) h
      join public.plans pl on pl.id = h.plan_id), '[]'::jsonb);
end;
$$;
revoke execute on function public.get_my_subscription_history(uuid) from public, anon;
grant execute on function public.get_my_subscription_history(uuid) to authenticated;

-- ───────── Lectura: staff de plataforma (todas, con filtros y paginación en la base) ─────────
create function public.admin_list_subscription_history(p_search text, p_outcome text, p_plan text, p_limit integer, p_offset integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_search text := nullif(btrim(coalesce(p_search, '')), ''); v_total bigint; v_rows jsonb; v_counts jsonb;
begin
  if not public.is_platform_admin() then raise exception 'FORBIDDEN' using errcode = '42501'; end if;
  if p_outcome not in ('all', 'new', 'active', 'canceling', 'pending', 'failed', 'canceled', 'expired') then raise exception 'INVALID_FILTER'; end if;
  if p_plan not in ('all', 'starter', 'pro', 'business') then raise exception 'INVALID_FILTER'; end if;
  p_limit := least(greatest(coalesce(p_limit, 20), 1), 100);
  p_offset := greatest(coalesce(p_offset, 0), 0);
  if v_search is not null then
    v_search := '%' || replace(replace(replace(v_search, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  end if;

  with base as (
    select h.id, h.tenant_id, t.name as tenant_name, h.source, h.plan_id, pl.name as plan_name, h.billing_interval,
           public.subscription_outcome(h) as outcome, h.started_at >= now() - interval '30 days' as is_new,
           h.started_at, h.ended_at, h.current_period_end, h.failed_at,
           o.id as owner_id, o.first_name || ' ' || o.last_name as owner_name, o.email::text as owner_email
      from public.subscription_history h
      join public.tenants t on t.id = h.tenant_id
      join public.plans pl on pl.id = h.plan_id
      left join lateral (select p.* from public.tenant_members m join public.profiles p on p.id = m.user_id
                          where m.tenant_id = h.tenant_id and m.role = 'owner' order by m.created_at limit 1) o on true
  ), searched as (
    select * from base
     where (v_search is null or tenant_name ilike v_search or owner_name ilike v_search or owner_email ilike v_search)
       and (p_plan = 'all' or plan_id = p_plan)
  ), page as (
    select * from searched where p_outcome = 'all' or (p_outcome = 'new' and is_new) or outcome = p_outcome
  ), cut as (select * from page order by started_at desc, id limit p_limit offset p_offset)
  select (select count(*) from page),
         coalesce((select jsonb_agg(to_jsonb(cut) order by cut.started_at desc, cut.id) from cut), '[]'::jsonb),
         (select jsonb_build_object(
            'all', count(*), 'new', count(*) filter (where is_new),
            'active', count(*) filter (where outcome = 'active'), 'canceling', count(*) filter (where outcome = 'canceling'),
            'pending', count(*) filter (where outcome = 'pending'), 'failed', count(*) filter (where outcome = 'failed'),
            'canceled', count(*) filter (where outcome = 'canceled'), 'expired', count(*) filter (where outcome = 'expired'))
            from searched)
    into v_total, v_rows, v_counts;
  return jsonb_build_object('total', v_total, 'rows', v_rows, 'counts', v_counts);
end;
$$;
revoke execute on function public.admin_list_subscription_history(text, text, text, integer, integer) from public, anon;
grant execute on function public.admin_list_subscription_history(text, text, text, integer, integer) to authenticated;
