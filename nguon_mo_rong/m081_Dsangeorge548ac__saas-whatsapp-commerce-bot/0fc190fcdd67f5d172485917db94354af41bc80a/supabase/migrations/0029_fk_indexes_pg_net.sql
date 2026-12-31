-- 0029: corrige dos avisos del advisor después de 0026–0028.
--
-- 1) Cuatro índices de 0027 se saltaron en silencio: su nombre ya existía con otras columnas y
--    `create index if not exists` no los creó. Se crean con nombres únicos para cubrir las llaves foráneas
--    compuestas (tenant_id, …): las usa el borrado en cascada y los JOIN del tablero de pedidos, carritos y menús.
-- 2) pg_net quedó instalado en `public` (aviso extension_in_public). No se puede mover con ALTER EXTENSION, así que
--    se reinstala en el esquema `extensions`. Sus funciones siguen en el esquema `net` (net.http_post), que es lo
--    que usa kick_webhook_worker(); no hay solicitudes pendientes que perder (el trabajador está inactivo hasta
--    configurar los secretos en Vault).

create index if not exists bot_menu_items_tenant_menu_idx on public.bot_menu_items (tenant_id, menu_id);
create index if not exists catalog_publication_items_tenant_product_idx on public.catalog_publication_items (tenant_id, product_id);
create index if not exists order_items_tenant_order_idx on public.order_items (tenant_id, order_id);
create index if not exists web_order_links_tenant_session_idx on public.web_order_links (tenant_id, session_id);

drop extension if exists pg_net;
create extension pg_net with schema extensions;
