-- 0027: rendimiento bajo carga alta y tareas programadas.
--
-- 1) Índices para las llaves foráneas que se usan al leer pedidos, chats, carritos y menús (y al borrar en
--    cascada). Sin ellos, cada JOIN o borrado recorre la tabla hija completa; con millones de mensajes eso es
--    lo primero que se cae. Los de usuarios son parciales (casi siempre null).
-- 2) Las políticas "FOR ALL" de escritura del dueño se dividen en INSERT/UPDATE/DELETE: ya no se evalúan dos
--    políticas en cada SELECT (aviso multiple_permissive_policies). Mismas reglas: lee el equipo, escribe el dueño.
-- 3) Tareas programadas con pg_cron (corren dentro de Supabase, no dependen del plan de Vercel):
--      - cada 10 min: vencer pedidos sin comprobante de más de 24 h (expire_unpaid_orders, ya existía sin cron);
--      - cada día:    borrar eventos del webhook procesados de más de 30 días y contadores de intentos viejos;
--      - cada minuto: si la cola tiene trabajo pendiente, llamar al trabajador /api/jobs/webhooks con pg_net.
--        Queda INACTIVO hasta guardar en Supabase Vault la URL de la app y el CRON_SECRET (docs/escalabilidad.md).

-- ───────── 1) Índices ─────────
create index if not exists messages_session_idx on public.messages (tenant_id, session_id);
create index if not exists messages_sender_user_idx on public.messages (sender_user_id) where sender_user_id is not null;
create index if not exists orders_session_idx on public.orders (tenant_id, session_id);
create index if not exists order_items_order_idx on public.order_items (tenant_id, order_id);
create index if not exists order_items_product_idx on public.order_items (tenant_id, product_id);
create index if not exists order_status_history_order_idx on public.order_status_history (tenant_id, order_id);
create index if not exists order_status_history_actor_idx on public.order_status_history (actor_user_id) where actor_user_id is not null;
create index if not exists payment_proofs_order_idx on public.payment_proofs (tenant_id, order_id);
create index if not exists payment_proofs_reviewer_idx on public.payment_proofs (reviewed_by) where reviewed_by is not null;
create index if not exists carts_session_idx on public.carts (tenant_id, session_id);
create index if not exists cart_items_cart_idx on public.cart_items (tenant_id, cart_id);
create index if not exists cart_items_product_idx on public.cart_items (tenant_id, product_id);
create index if not exists customer_addresses_customer_idx on public.customer_addresses (tenant_id, customer_id);
create index if not exists conversation_sessions_assigned_idx on public.conversation_sessions (assigned_to) where assigned_to is not null;
create index if not exists bot_menu_items_menu_idx on public.bot_menu_items (tenant_id, menu_id);
create index if not exists bot_menu_items_product_idx on public.bot_menu_items (tenant_id, product_id);
create index if not exists bot_menu_items_category_idx on public.bot_menu_items (tenant_id, category_id);
create index if not exists bot_menu_items_target_idx on public.bot_menu_items (tenant_id, target_menu_id);
create index if not exists catalog_publication_items_pub_idx on public.catalog_publication_items (tenant_id, publication_id);
create index if not exists catalog_publication_items_product_idx on public.catalog_publication_items (tenant_id, product_id);
create index if not exists web_order_links_session_idx on public.web_order_links (tenant_id, session_id);
create index if not exists web_order_links_publication_idx on public.web_order_links (tenant_id, publication_id);
create index if not exists notifications_tenant_idx on public.notifications (tenant_id);
create index if not exists tenant_subscriptions_plan_idx on public.tenant_subscriptions (plan_id);
create index if not exists auth_rate_limits_window_idx on public.auth_rate_limits (window_started_at);

-- ───────── 2) Políticas de escritura separadas ─────────
do $$
declare t text;
begin
  foreach t in array array['bot_menu_items', 'bot_menus', 'catalog_publication_items', 'catalog_publications',
                           'categories', 'products', 'tenant_messages', 'tenant_payment_methods'] loop
    execute format('drop policy if exists %I on public.%I', t || '_write', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (public.is_tenant_owner(tenant_id))', t || '_insert', t);
    execute format('create policy %I on public.%I for update to authenticated using (public.is_tenant_owner(tenant_id)) with check (public.is_tenant_owner(tenant_id))', t || '_update', t);
    execute format('create policy %I on public.%I for delete to authenticated using (public.is_tenant_owner(tenant_id))', t || '_delete', t);
  end loop;
end $$;

-- ───────── 3) Tareas programadas ─────────
create extension if not exists pg_cron;
create extension if not exists pg_net;

-- Limpieza diaria (lotes acotados; si queda más, sigue al día siguiente).
create function public.run_daily_maintenance() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_events integer; v_attempts integer;
begin
  v_events := public.cleanup_webhook_events(30, 50000);
  delete from public.auth_rate_limits where window_started_at < now() - interval '2 days';
  get diagnostics v_attempts = row_count;
  return jsonb_build_object('webhook_events', v_events, 'rate_limits', v_attempts);
end;
$$;

-- Despierta al trabajador de la cola SOLO si hay eventos listos (o que lo estarán en el próximo minuto).
-- Lee la URL de la app y el secreto de Vault; sin ellos no hace nada. La llamada es asíncrona (pg_net).
create function public.kick_webhook_worker() returns boolean
language plpgsql security definer set search_path = '' as $$
declare v_url text; v_secret text;
begin
  if not exists (
    select 1 from public.webhook_events
     where status <> 'processed' and next_attempt_at <> 'infinity'
       and next_attempt_at <= now() + interval '1 minute'
       and (locked_until is null or locked_until < now())
  ) then
    return false;
  end if;
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'astra_app_url';
  select decrypted_secret into v_secret from vault.decrypted_secrets where name = 'astra_cron_secret';
  if v_url is null or v_secret is null then return false; end if;
  perform net.http_post(
    url := rtrim(v_url, '/') || '/api/jobs/webhooks',
    headers := jsonb_build_object('Authorization', 'Bearer ' || v_secret, 'Content-Type', 'application/json'),
    body := '{}'::jsonb,
    timeout_milliseconds := 55000
  );
  return true;
end;
$$;

revoke execute on function public.run_daily_maintenance() from public, anon, authenticated;
revoke execute on function public.kick_webhook_worker() from public, anon, authenticated;
grant execute on function public.run_daily_maintenance() to service_role;
grant execute on function public.kick_webhook_worker() to service_role;

select cron.schedule('astra-expire-unpaid-orders', '*/10 * * * *', $$select public.expire_unpaid_orders(24)$$);
select cron.schedule('astra-daily-maintenance', '30 4 * * *', $$select public.run_daily_maintenance()$$);
select cron.schedule('astra-webhook-worker', '* * * * *', $$select public.kick_webhook_worker()$$);
