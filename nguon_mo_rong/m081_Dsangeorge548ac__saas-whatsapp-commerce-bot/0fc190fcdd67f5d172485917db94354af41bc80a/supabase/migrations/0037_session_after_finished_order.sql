-- 0037: una conversación cuyo pedido ya terminó empieza de cero en el próximo mensaje.
--
-- Problema: el carrito es único por conversación (carts.session_id) y al crear el pedido queda 'converted'. Si el cliente
-- ya recibió su pedido (entregado) o se canceló, pero la conversación seguía abierta (se renueva con cada mensaje), el
-- siguiente pedido fallaba con "ya tienes un pedido en curso" y tampoco había bienvenida (solo llega en conversaciones nuevas).
--
-- get_or_create_session ahora cierra la conversación si su pedido ya TERMINÓ: tiene un carrito convertido y ningún
-- pedido en curso (awaiting_payment, pending, approved, on_the_way). El mensaje que llegó empieza una conversación
-- nueva (estado idle: saludo, menú y carrito vacío). Con un pedido todavía en curso se conserva la conversación: el
-- cliente sigue enviando su comprobante y recibiendo avisos del pedido.
create or replace function public.get_or_create_session(p_tenant uuid, p_customer uuid)
returns public.conversation_sessions
language plpgsql security definer set search_path = '' as $$
declare
  s public.conversation_sessions;
  v_max interval;
  v_finished boolean;
begin
  select * into s from public.conversation_sessions
   where tenant_id = p_tenant and customer_id = p_customer and closed_at is null for update;
  if found then
    v_finished := exists (select 1 from public.carts c where c.session_id = s.id and c.status = 'converted')
              and not exists (select 1 from public.orders o where o.session_id = s.id
                               and o.status in ('awaiting_payment', 'pending', 'approved', 'on_the_way'));
    v_max := case
      when s.state in ('awaiting_proof', 'awaiting_review') then interval '7 days'
      when s.state in ('building_cart', 'awaiting_cart_confirmation', 'awaiting_location', 'awaiting_address',
                       'awaiting_notes', 'awaiting_payment_method') then interval '1 hour'
      else interval '24 hours' end;
    if v_finished or coalesce(s.last_inbound_at, s.created_at) < now() - v_max then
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
