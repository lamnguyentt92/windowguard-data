-- 0033: registrar un mensaje entrante en UN solo viaje a la base.
--
-- Antes, cada mensaje de un cliente hacía 4 viajes seguidos (cliente → sesión → mensaje → actualizar sesión), y
-- cada viaje desde el servidor a la base cuesta lo que cuesta la distancia (~145 ms desde Venezuela). Ahora lo hace
-- esta función en una sola llamada:
--   1) cliente: se crea o se encuentra por teléfono; el nombre de perfil solo se actualiza si Meta lo mandó;
--   2) si el cliente pidió no recibir mensajes (opted_out) se corta aquí: no se crea sesión ni mensaje;
--   3) sesión abierta (get_or_create_session, que ya vence las viejas y abandona sus carritos);
--   4) mensaje entrante, idempotente por (tenant_id, wamid): un reintento no lo duplica y SIGUE adelante (así
--      un evento que falló después de guardar el mensaje puede terminar de responder);
--   5) actividad de la sesión: ventana de 24 h de WhatsApp.
-- Devuelve el cliente y la sesión ya actualizada (el motor de conversación trabaja con esa fila).
-- Solo service role (la usa el procesador de la cola de webhooks).
create function public.record_inbound_message(
  p_tenant uuid, p_phone text, p_profile_name text, p_wamid text,
  p_message_type public.message_type, p_body text, p_payload jsonb
) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_customer public.customers;
  v_session public.conversation_sessions;
  v_now timestamptz := now();
begin
  if p_wamid is null or char_length(p_wamid) > 200 then raise exception 'INVALID_WAMID'; end if;

  insert into public.customers (tenant_id, phone_e164, profile_name)
  values (p_tenant, p_phone, nullif(left(btrim(coalesce(p_profile_name, '')), 120), ''))
  on conflict (tenant_id, phone_e164) do update
    set profile_name = coalesce(excluded.profile_name, public.customers.profile_name)
  returning * into v_customer;

  if v_customer.opted_out then
    return jsonb_build_object('opted_out', true);
  end if;

  v_session := public.get_or_create_session(p_tenant, v_customer.id);

  insert into public.messages (tenant_id, customer_id, session_id, wamid, direction, sender_type, message_type, body, payload)
  values (p_tenant, v_customer.id, v_session.id, p_wamid, 'inbound', 'customer', p_message_type, left(p_body, 4096), coalesce(p_payload, '{}'::jsonb))
  on conflict (tenant_id, wamid) do nothing;

  update public.conversation_sessions
     set last_inbound_at = v_now, window_expires_at = v_now + interval '24 hours'
   where id = v_session.id
  returning * into v_session;

  return jsonb_build_object(
    'opted_out', false,
    'customer', jsonb_build_object('id', v_customer.id, 'profile_name', v_customer.profile_name),
    'session', to_jsonb(v_session)
  );
end;
$$;
revoke execute on function public.record_inbound_message(uuid, text, text, text, public.message_type, text, jsonb) from public, anon, authenticated;
grant execute on function public.record_inbound_message(uuid, text, text, text, public.message_type, text, jsonb) to service_role;
