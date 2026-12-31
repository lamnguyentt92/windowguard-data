-- 0035: reinicio de conversaciones a medias, carrito limpio y mensajes viejos de la cola.
--
-- 1) get_or_create_session: una conversación con el pedido A MEDIAS (carrito, ubicación, dirección, notas, método de
--    pago) que lleva más de 1 hora sin que el cliente escriba se cierra y su carrito pasa a `abandoned`: el próximo
--    mensaje empieza una conversación nueva (saludo y menú). Antes solo vencía a las 24 h SIN escribir, así que una
--    conversación abandonada seguía en el mismo paso al día siguiente. Siguen igual: navegando (24 h) y esperando o
--    revisando un pago (7 días, para no perder el pedido).
-- 2) add_chat_cart_items: al EMPEZAR un pedido nuevo se limpian los datos del anterior (state_context: entrega, notas,
--    dirección) y, si el carrito estaba abandonado, se vacía antes de agregar (no se mezclan productos viejos).
-- 3) claim_webhook_events: ahora también devuelve cuándo llegó el evento (received_at). El procesador lo usa para NO
--    contestar mensajes que llevan más de 15 minutos esperando (p. ej. por una falla de WhatsApp): se guardan en el
--    chat pero no se responden, así no llega una ráfaga de respuestas viejas al cliente.

-- ───────── 1) Vencimiento de sesiones ─────────
create or replace function public.get_or_create_session(p_tenant uuid, p_customer uuid)
returns public.conversation_sessions
language plpgsql security definer set search_path = '' as $$
declare
  s public.conversation_sessions;
  v_max interval;
begin
  select * into s from public.conversation_sessions
   where tenant_id = p_tenant and customer_id = p_customer and closed_at is null for update;
  if found then
    v_max := case
      when s.state in ('awaiting_proof', 'awaiting_review') then interval '7 days'
      when s.state in ('building_cart', 'awaiting_cart_confirmation', 'awaiting_location', 'awaiting_address',
                       'awaiting_notes', 'awaiting_payment_method') then interval '1 hour'
      else interval '24 hours' end;
    if coalesce(s.last_inbound_at, s.created_at) < now() - v_max then
      update public.carts set status = 'abandoned' where session_id = s.id and status = 'active';
      update public.conversation_sessions set state = 'closed', closed_at = now() where id = s.id;
    else
      return s;
    end if;
  end if;

  insert into public.conversation_sessions (tenant_id, customer_id, last_inbound_at, window_expires_at, expires_at)
  values (p_tenant, p_customer, now(), now() + interval '24 hours', now() + interval '24 hours')
  on conflict (tenant_id, customer_id) where closed_at is null do nothing
  returning * into s;
  if s.id is null then
    select * into s from public.conversation_sessions
     where tenant_id = p_tenant and customer_id = p_customer and closed_at is null;
  end if;
  return s;
end;
$$;

-- ───────── 2) Carrito del chat: empezar de cero cuando corresponde ─────────
create or replace function public.add_chat_cart_items(p_session uuid, p_items jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_s public.conversation_sessions;
  v_set public.tenant_settings;
  v_cart uuid;
  v_cart_status public.cart_status;
  v_n integer;
  v_found integer;
  v_total integer;
  v_distinct integer;
begin
  select * into v_s from public.conversation_sessions where id = p_session for update;
  if not found then raise exception 'SESSION_NOT_FOUND'; end if;
  if v_s.closed_at is not null then raise exception 'SESSION_CLOSED'; end if;
  if v_s.mode = 'human' then raise exception 'SESSION_WITH_AGENT'; end if;
  if not public.tenant_is_billable(v_s.tenant_id) then raise exception 'TENANT_NOT_BILLABLE'; end if;
  select * into v_set from public.tenant_settings where tenant_id = v_s.tenant_id;
  if not v_set.bot_enabled then raise exception 'BOT_DISABLED'; end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' then raise exception 'ITEMS_INVALID'; end if;
  v_n := jsonb_array_length(p_items);
  if v_n < 1 or v_n > 60 then raise exception 'ITEMS_INVALID'; end if;
  if exists (with items as (select sum((i ->> 'quantity')::integer) as q from jsonb_array_elements(p_items) i group by i ->> 'product_id')
             select 1 from items where q < 1 or q > 999) then
    raise exception 'ITEMS_INVALID';
  end if;

  select count(*) into v_total from (select 1 from jsonb_array_elements(p_items) i group by i ->> 'product_id') x;
  with items as (select (i ->> 'product_id')::uuid as pid from jsonb_array_elements(p_items) i group by 1)
  select count(*) into v_found from items w
    join public.products p on p.id = w.pid and p.tenant_id = v_s.tenant_id
   where p.is_available and p.price_visible;
  if v_found <> v_total then raise exception 'PRODUCT_UNAVAILABLE'; end if;

  select id, status into v_cart, v_cart_status from public.carts where session_id = v_s.id for update;
  if v_cart is null then
    insert into public.carts (tenant_id, session_id) values (v_s.tenant_id, v_s.id) returning id into v_cart;
  elsif v_cart_status = 'converted' then
    raise exception 'SESSION_COMPLETED';
  else
    -- Un carrito abandonado (el cliente reinició la conversación) empieza vacío: no se mezclan productos viejos.
    if v_cart_status = 'abandoned' then delete from public.cart_items where cart_id = v_cart; end if;
    update public.carts set status = 'active' where id = v_cart;
  end if;

  with items as (select (i ->> 'product_id')::uuid as pid, sum((i ->> 'quantity')::integer) as q
                   from jsonb_array_elements(p_items) i group by 1)
  insert into public.cart_items (tenant_id, cart_id, product_id, quantity, unit_price_snapshot)
  select v_s.tenant_id, v_cart, w.pid, w.q, p.price from items w join public.products p on p.id = w.pid
  on conflict (cart_id, product_id) do update
    set quantity = least(999, public.cart_items.quantity + excluded.quantity),
        unit_price_snapshot = excluded.unit_price_snapshot;

  select count(*) into v_distinct from public.cart_items where cart_id = v_cart;
  if v_distinct > 60 then raise exception 'ITEMS_INVALID'; end if;

  -- La máquina de estados exige pasar por building_cart antes de awaiting_cart_confirmation. Al empezar un pedido
  -- se limpian los datos del anterior (entrega, notas, dirección).
  if v_s.state <> 'awaiting_cart_confirmation' then
    update public.conversation_sessions set state = 'building_cart', state_context = '{}'::jsonb where id = v_s.id and state <> 'building_cart';
    update public.conversation_sessions set state = 'awaiting_cart_confirmation', state_context = '{}'::jsonb where id = v_s.id;
  end if;
  select * into v_s from public.conversation_sessions where id = p_session;

  return jsonb_build_object('cart_id', v_cart, 'session', to_jsonb(v_s));
end;
$$;

-- ───────── 3) La cola informa cuándo llegó cada evento ─────────
drop function public.claim_webhook_events(integer, integer, integer);
create function public.claim_webhook_events(p_limit integer default 20, p_lock_seconds integer default 60, p_max integer default 6)
returns table (id uuid, tenant_id uuid, payload jsonb, attempts integer, received_at timestamptz)
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
begin
  if p_limit < 1 or p_limit > 200 or p_lock_seconds < 5 or p_lock_seconds > 900 then raise exception 'INVALID_ARGS'; end if;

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
  returning w.id, w.tenant_id, w.payload, w.attempts, w.received_at;
end;
$$;
revoke execute on function public.claim_webhook_events(integer, integer, integer) from public, anon, authenticated;
grant execute on function public.claim_webhook_events(integer, integer, integer) to service_role;
