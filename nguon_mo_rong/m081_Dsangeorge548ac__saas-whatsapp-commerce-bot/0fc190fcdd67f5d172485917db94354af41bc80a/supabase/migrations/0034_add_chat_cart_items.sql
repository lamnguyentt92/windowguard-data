-- 0034: armar el carrito desde la conversación de WhatsApp (pedidos escritos: "quiero 2 hamburguesas y un refresco").
--
-- Hasta ahora el carrito solo se armaba en la tienda web (submit_web_order, con un enlace de un solo uso). Esta función
-- hace lo mismo pero SUMANDO al carrito de la conversación, con las mismas reglas que el pedido web:
--   * comercio al día (tenant_is_billable) y bot activo; sesión abierta y atendida por el bot (no por un asesor);
--   * entre 1 y 60 productos distintos en el carrito; cada cantidad entre 1 y 999;
--   * cada producto es del comercio, está disponible y tiene precio visible (el precio se congela aquí y se vuelve
--     a validar al crear el pedido);
--   * una conversación cuyo pedido ya se creó (carrito 'converted') no admite más productos.
-- Si el producto ya estaba en el carrito, se suman las cantidades (tope 999). Deja la conversación en
-- awaiting_cart_confirmation (pasando por building_cart, como exige la máquina de estados) y devuelve la sesión ya
-- actualizada: el bot trabaja con optimismo de versión y necesita esa fila.
-- Solo service role (la usa el bot, que ya validó el mensaje del cliente).
create function public.add_chat_cart_items(p_session uuid, p_items jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_s public.conversation_sessions;
  v_set public.tenant_settings;
  v_cart uuid;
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

  select id into v_cart from public.carts where session_id = v_s.id for update;
  if v_cart is null then
    insert into public.carts (tenant_id, session_id) values (v_s.tenant_id, v_s.id) returning id into v_cart;
  elsif (select status from public.carts where id = v_cart) = 'converted' then
    raise exception 'SESSION_COMPLETED';
  else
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

  -- La máquina de estados exige pasar por building_cart antes de awaiting_cart_confirmation.
  if v_s.state <> 'awaiting_cart_confirmation' then
    update public.conversation_sessions set state = 'building_cart' where id = v_s.id and state <> 'building_cart';
    update public.conversation_sessions set state = 'awaiting_cart_confirmation' where id = v_s.id;
  end if;
  select * into v_s from public.conversation_sessions where id = p_session;

  return jsonb_build_object('cart_id', v_cart, 'session', to_jsonb(v_s));
end;
$$;
revoke execute on function public.add_chat_cart_items(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.add_chat_cart_items(uuid, jsonb) to service_role;
