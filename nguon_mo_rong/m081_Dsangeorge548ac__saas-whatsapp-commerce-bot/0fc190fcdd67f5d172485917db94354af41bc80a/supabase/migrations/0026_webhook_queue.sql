-- 0026: cola durable para los eventos del webhook de WhatsApp.
--
-- Antes: el webhook guardaba el evento y lo procesaba con after() en la misma función; si la función se cortaba,
-- el evento quedaba en 'received' para siempre y los fallidos no se reintentaban nunca.
-- Ahora webhook_events ES la cola:
--   1) ingest_webhook_events   → el webhook guarda TODOS los eventos de una petición en un solo viaje a la base
--                                (resuelve el comercio por phone_number_id e ignora duplicados por event_key).
--   2) claim_webhook_events    → un trabajador "toma" un lote con FOR UPDATE SKIP LOCKED: dos trabajadores nunca
--                                toman el mismo evento. Orden por conversación: solo se entrega el evento MÁS
--                                ANTIGUO pendiente de cada ordering_key (comercio + cliente), así los mensajes de un
--                                mismo cliente se procesan en orden y nunca en paralelo.
--   3) complete/fail           → éxito, o reintento con espera exponencial (5 s, 10 s, 20 s… máx. 10 min). Después
--                                de p_max intentos queda como "dead letter" (next_attempt_at = infinity) y deja de
--                                bloquear al resto de mensajes de ese cliente.
--   4) cleanup_webhook_events  → borra en lotes los eventos procesados viejos (retención).
--   5) webhook_queue_stats     → métricas para monitoreo (sin datos de clientes).
-- Si un trabajador muere a mitad de un evento, su bloqueo (locked_until) caduca y otro lo retoma.
-- Todo es solo service role (el webhook y el trabajador de la cola usan lib/supabase/admin.ts).

alter table public.webhook_events
  add column seq bigint generated always as identity,
  add column ordering_key text,
  add column next_attempt_at timestamptz not null default now(),
  add column locked_until timestamptz;

update public.webhook_events set ordering_key = coalesce(tenant_id::text, '') || ':' || event_key where ordering_key is null;
alter table public.webhook_events alter column ordering_key set not null;
alter table public.webhook_events add constraint webhook_events_ordering_key_len check (char_length(ordering_key) <= 200);

-- Índices de la cola (parciales: solo lo pendiente, que es poco aunque la tabla crezca).
drop index if exists public.webhook_events_pending_idx;
create index webhook_events_ready_idx on public.webhook_events (next_attempt_at, seq) where status <> 'processed';
create index webhook_events_ordering_idx on public.webhook_events (ordering_key, seq) where status <> 'processed';
create index webhook_events_received_idx on public.webhook_events (received_at);
create index webhook_events_tenant_idx on public.webhook_events (tenant_id);

-- ───────── 1) Ingesta ─────────
-- p_events: [{ "phone_number_id": "...", "event_key": "...", "payload": {...} }, ...]
-- ordering_key: mensajes → comercio + teléfono del cliente; estados → comercio + wamid (no bloquean a los mensajes).
-- Devuelve cuántos eventos nuevos se guardaron (0 si eran reintentos de Meta o números desconocidos).
create function public.ingest_webhook_events(p_events jsonb) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_count integer;
begin
  if jsonb_typeof(p_events) <> 'array' then raise exception 'INVALID_EVENTS'; end if;
  if jsonb_array_length(p_events) > 500 then raise exception 'TOO_MANY_EVENTS'; end if;

  with input as (
    select e->>'phone_number_id' as phone_number_id, e->>'event_key' as event_key, e->'payload' as payload, e_ord
    from jsonb_array_elements(p_events) with ordinality as x(e, e_ord)
  ), resolved as (
    select i.e_ord, a.tenant_id, i.event_key, i.payload,
           a.tenant_id::text || ':' || case when i.payload->>'kind' = 'message'
                                            then 'c:' || coalesce(i.payload->>'from', i.event_key)
                                            else 's:' || coalesce(i.payload->>'wamid', i.event_key) end as ordering_key
    from input i
    join public.tenant_whatsapp_accounts a on a.phone_number_id = i.phone_number_id
    where i.event_key is not null and char_length(i.event_key) <= 200 and i.payload is not null
  ), ins as (
    insert into public.webhook_events (tenant_id, event_key, payload, ordering_key)
    -- En el orden en que Meta los mandó (seq define el orden de procesamiento de cada cliente).
    select tenant_id, event_key, payload, left(ordering_key, 200) from resolved order by e_ord
    on conflict (event_key) do nothing
    returning 1
  )
  select count(*) into v_count from ins;
  return v_count;
end;
$$;

-- ───────── 2) Tomar un lote ─────────
create function public.claim_webhook_events(p_limit integer default 20, p_lock_seconds integer default 60, p_max integer default 6)
returns table (id uuid, tenant_id uuid, payload jsonb, attempts integer)
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
begin
  if p_limit < 1 or p_limit > 200 or p_lock_seconds < 5 or p_lock_seconds > 900 then raise exception 'INVALID_ARGS'; end if;

  -- Eventos cuyo trabajador murió después de agotar los intentos: pasan a dead letter.
  update public.webhook_events w
     set status = 'failed', next_attempt_at = 'infinity', locked_until = null,
         last_error = coalesce(w.last_error, 'LOCK_EXPIRED')
   where w.status <> 'processed' and w.attempts >= p_max and w.next_attempt_at <> 'infinity'
     and w.locked_until is not null and w.locked_until < now();

  return query
  with picked as (
    select w.id
      from public.webhook_events w
     where w.status <> 'processed'
       and w.tenant_id is not null
       and w.next_attempt_at <= now()
       and (w.locked_until is null or w.locked_until < now())
       and w.attempts < p_max
       -- Orden por conversación: si hay uno anterior pendiente (en curso, esperando reintento) del mismo
       -- cliente, este espera. Los dead letter ya no bloquean.
       and not exists (
         select 1 from public.webhook_events p
          where p.ordering_key = w.ordering_key and p.seq < w.seq
            and p.status <> 'processed' and p.next_attempt_at <> 'infinity'
       )
     order by w.seq
     limit p_limit
     for update skip locked
  )
  update public.webhook_events w
     set attempts = w.attempts + 1,
         locked_until = now() + make_interval(secs => p_lock_seconds)
    from picked
   where w.id = picked.id
  returning w.id, w.tenant_id, w.payload, w.attempts;
end;
$$;

-- ───────── 3) Resultado ─────────
create function public.complete_webhook_event(p_id uuid) returns void
language sql security definer set search_path = '' as $$
  update public.webhook_events
     set status = 'processed', processed_at = now(), last_error = null, locked_until = null
   where id = p_id;
$$;

-- Reintento con espera exponencial; al llegar a p_max queda como dead letter. Devuelve true si es dead letter.
-- p_error es solo un código corto (nunca datos del cliente ni tokens).
create function public.fail_webhook_event(p_id uuid, p_error text, p_max integer default 6) returns boolean
language plpgsql security definer set search_path = '' as $$
declare v_attempts integer;
begin
  update public.webhook_events w
     set status = 'failed',
         last_error = left(coalesce(p_error, 'UNKNOWN'), 500),
         locked_until = null,
         next_attempt_at = case when w.attempts >= p_max then 'infinity'::timestamptz
                                else now() + make_interval(secs => least(power(2, greatest(w.attempts - 1, 0))::integer * 5, 600)) end
   where w.id = p_id
  returning w.attempts into v_attempts;
  return coalesce(v_attempts >= p_max, false);
end;
$$;

-- Vuelve a encolar los dead letters (para soporte, después de corregir la causa). Devuelve cuántos.
create function public.requeue_dead_webhook_events(p_limit integer default 500) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_count integer;
begin
  with dead as (
    select id from public.webhook_events
     where status = 'failed' and next_attempt_at = 'infinity'
     order by seq limit least(greatest(p_limit, 1), 5000)
     for update skip locked
  )
  update public.webhook_events w set attempts = 0, next_attempt_at = now(), locked_until = null
    from dead where w.id = dead.id;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- ───────── 4) Retención ─────────
-- Borra en lotes (sin bloquear la tabla mucho tiempo) los procesados y los dead letters viejos.
create function public.cleanup_webhook_events(p_days integer default 30, p_batch integer default 5000) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_count integer;
begin
  with old as (
    select id from public.webhook_events
     where received_at < now() - make_interval(days => greatest(p_days, 1))
       and (status = 'processed' or next_attempt_at = 'infinity')
     limit least(greatest(p_batch, 1), 50000)
  )
  delete from public.webhook_events w using old where w.id = old.id;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- ───────── 5) Métricas ─────────
create function public.webhook_queue_stats()
returns table (ready bigint, in_progress bigint, retrying bigint, dead bigint, oldest_ready_seconds integer)
language sql stable security definer set search_path = '' as $$
  select
    count(*) filter (where next_attempt_at <= now() and (locked_until is null or locked_until < now()) and next_attempt_at <> 'infinity'),
    count(*) filter (where locked_until >= now()),
    count(*) filter (where status = 'failed' and next_attempt_at > now() and next_attempt_at <> 'infinity'),
    count(*) filter (where next_attempt_at = 'infinity'),
    coalesce(extract(epoch from now() - min(received_at) filter (where next_attempt_at <= now()))::integer, 0)
  from public.webhook_events
  where status <> 'processed';
$$;

revoke execute on function public.ingest_webhook_events(jsonb) from public, anon, authenticated;
revoke execute on function public.claim_webhook_events(integer, integer, integer) from public, anon, authenticated;
revoke execute on function public.complete_webhook_event(uuid) from public, anon, authenticated;
revoke execute on function public.fail_webhook_event(uuid, text, integer) from public, anon, authenticated;
revoke execute on function public.requeue_dead_webhook_events(integer) from public, anon, authenticated;
revoke execute on function public.cleanup_webhook_events(integer, integer) from public, anon, authenticated;
revoke execute on function public.webhook_queue_stats() from public, anon, authenticated;
grant execute on function public.ingest_webhook_events(jsonb) to service_role;
grant execute on function public.claim_webhook_events(integer, integer, integer) to service_role;
grant execute on function public.complete_webhook_event(uuid) to service_role;
grant execute on function public.fail_webhook_event(uuid, text, integer) to service_role;
grant execute on function public.requeue_dead_webhook_events(integer) to service_role;
grant execute on function public.cleanup_webhook_events(integer, integer) to service_role;
grant execute on function public.webhook_queue_stats() to service_role;
