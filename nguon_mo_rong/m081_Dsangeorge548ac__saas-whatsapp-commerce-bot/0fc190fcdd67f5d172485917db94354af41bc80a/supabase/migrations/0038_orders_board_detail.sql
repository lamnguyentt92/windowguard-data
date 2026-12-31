-- 0038: el tablero de pedidos y el detalle de un pedido en UN solo viaje a la base cada uno.
--
-- Antes el tablero hacía 3 rondas seguidas (5 columnas → renglones y comprobantes) y el detalle 4 (pedido → renglones,
-- comprobantes e historial → nombres). Cada ronda cuesta la distancia hasta la base (~145 ms desde Venezuela), así que
-- el Kanban se sentía lento. Estas funciones lo arman todo dentro de Postgres y devuelven jsonb.
--
-- SECURITY INVOKER a propósito: se ejecutan con la sesión del usuario, así que la RLS de siempre aplica (solo su comercio;
-- los operadores necesitan suscripción vigente; el dueño siempre puede leer). Además filtran por p_tenant. Sin sesión
-- (anon) no pueden ejecutarse.
--
-- get_orders_board: columnas pending / approved / on_the_way (las más antiguas primero), delivered (entregados de los
--   últimos 7 días, los más recientes primero) y awaiting_payment (bandeja de sin pagar). Cada una con su total real y
--   hasta p_limit tarjetas (cantidad de productos y estado del último comprobante incluidos).
-- get_order_detail: el pedido, sus renglones, comprobantes e historial (con el nombre de quien hizo cada cambio). null
--   si no existe o no es de ese comercio.

create function public.get_orders_board(p_tenant uuid, p_limit integer default 25) returns jsonb
language sql stable security invoker set search_path = '' as $$
  with base as (
    select o.id, o.order_number, o.status, o.fulfillment, o.customer_name_snapshot, o.customer_phone_snapshot,
           o.total, o.currency, o.placed_at, o.updated_at
      from public.orders o
     where o.tenant_id = p_tenant
       and o.status in ('pending', 'approved', 'on_the_way', 'delivered', 'awaiting_payment')
       and (o.status <> 'delivered' or o.updated_at >= now() - interval '7 days')
  ), ranked as (
    select b.*,
           count(*) over (partition by b.status) as col_total,
           row_number() over (
             partition by b.status
             order by case when b.status in ('delivered', 'awaiting_payment') then b.updated_at end desc nulls last,
                      case when b.status in ('pending', 'approved', 'on_the_way') then b.placed_at end asc nulls last,
                      -- Desempate por número de pedido (también si dos tienen exactamente la misma hora).
                      case when b.status in ('delivered', 'awaiting_payment') then -b.order_number else b.order_number end) as rn
      from base b
  ), cards as (
    select r.status, r.col_total, r.rn,
           jsonb_build_object(
             'id', r.id, 'order_number', r.order_number, 'status', r.status, 'fulfillment', r.fulfillment,
             'customer_name_snapshot', r.customer_name_snapshot, 'customer_phone_snapshot', r.customer_phone_snapshot,
             'total', r.total, 'currency', r.currency, 'placed_at', r.placed_at, 'updated_at', r.updated_at,
             'item_count', coalesce((select sum(i.quantity) from public.order_items i where i.order_id = r.id), 0),
             'proof', (select p.status from public.payment_proofs p where p.order_id = r.id order by p.created_at desc limit 1)
           ) as card
      from ranked r
     where r.rn <= greatest(1, least(coalesce(p_limit, 25), 100))
  )
  select coalesce(jsonb_object_agg(g.status, jsonb_build_object('total', g.col_total, 'cards', g.cards)), '{}'::jsonb)
    from (select c.status, max(c.col_total) as col_total, jsonb_agg(c.card order by c.rn) as cards from cards c group by c.status) g;
$$;

create function public.get_order_detail(p_tenant uuid, p_order uuid) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select jsonb_build_object(
    'order', jsonb_build_object(
      'id', o.id, 'order_number', o.order_number, 'status', o.status, 'fulfillment', o.fulfillment,
      'customer_name_snapshot', o.customer_name_snapshot, 'customer_phone_snapshot', o.customer_phone_snapshot,
      'delivery_address_text', o.delivery_address_text, 'delivery_notes', o.delivery_notes,
      'delivery_lat', o.delivery_lat, 'delivery_lng', o.delivery_lng, 'currency', o.currency, 'subtotal', o.subtotal,
      'delivery_fee', o.delivery_fee, 'total', o.total, 'payment_method_type', o.payment_method_type,
      'payment_details_snapshot', o.payment_details_snapshot, 'placed_at', o.placed_at),
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'product_name_snapshot', i.product_name_snapshot,
                'unit_price', i.unit_price, 'quantity', i.quantity, 'line_total', i.line_total) order by i.product_name_snapshot)
               from public.order_items i where i.order_id = o.id), '[]'::jsonb),
    'proofs', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'storage_path', p.storage_path, 'reference_number', p.reference_number,
                'status', p.status, 'rejection_reason', p.rejection_reason, 'created_at', p.created_at, 'reviewed_at', p.reviewed_at)
                order by p.created_at desc)
               from public.payment_proofs p where p.order_id = o.id), '[]'::jsonb),
    'history', coalesce((select jsonb_agg(jsonb_build_object('id', h.id, 'from_status', h.from_status, 'to_status', h.to_status,
                'actor_type', h.actor_type, 'actor_user_id', h.actor_user_id, 'reason', h.reason, 'created_at', h.created_at,
                'actor_name', nullif(btrim(coalesce(pr.first_name, '') || ' ' || coalesce(pr.last_name, '')), '')) order by h.created_at)
               from public.order_status_history h left join public.profiles pr on pr.id = h.actor_user_id
              where h.order_id = o.id), '[]'::jsonb))
  from public.orders o
 where o.id = p_order and o.tenant_id = p_tenant;
$$;

revoke execute on function public.get_orders_board(uuid, integer) from public, anon;
revoke execute on function public.get_order_detail(uuid, uuid) from public, anon;
grant execute on function public.get_orders_board(uuid, integer) to authenticated;
grant execute on function public.get_order_detail(uuid, uuid) to authenticated;
