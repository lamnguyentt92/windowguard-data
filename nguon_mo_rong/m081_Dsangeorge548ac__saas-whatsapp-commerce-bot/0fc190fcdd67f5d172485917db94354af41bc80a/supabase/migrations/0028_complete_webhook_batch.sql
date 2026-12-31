-- 0028: completar un LOTE de eventos de la cola en un solo viaje a la base.
-- El trabajador (features/whatsapp/queue.ts) procesa hasta N eventos en paralelo y al final los marca todos
-- como procesados con una sola llamada, en vez de una por evento: la mitad de peticiones por mensaje y muchas
-- menos conexiones simultáneas bajo carga. Devuelve cuántos marcó. Solo service role.
create function public.complete_webhook_events(p_ids uuid[]) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_count integer;
begin
  if p_ids is null or cardinality(p_ids) = 0 then return 0; end if;
  if cardinality(p_ids) > 200 then raise exception 'TOO_MANY_EVENTS'; end if;
  update public.webhook_events
     set status = 'processed', processed_at = now(), last_error = null, locked_until = null
   where id = any(p_ids) and status <> 'processed';
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
revoke execute on function public.complete_webhook_events(uuid[]) from public, anon, authenticated;
grant execute on function public.complete_webhook_events(uuid[]) to service_role;
