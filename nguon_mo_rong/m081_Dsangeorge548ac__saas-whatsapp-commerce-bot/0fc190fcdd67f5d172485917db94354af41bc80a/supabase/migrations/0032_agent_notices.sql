-- 0032: avisos al cliente cuando un asesor toma y cuando devuelve la conversación al bot.
--   agent_joined: se envía al cliente cuando un asesor TOMA la conversación (claimChat).
--   agent_left:   se envía cuando el asesor la CIERRA/devuelve al bot (releaseChat); justo después el bot le muestra
--                 el menú principal. Así el cliente sabe quién le responde y cuándo vuelve el menú.
-- Son mensajes estándar editables por el dueño (Settings → Messages, grupo "agent"). Sin datos del cliente ni del
-- asesor: solo {business_name}. Solo datos (filas), sin tablas ni funciones nuevas.
insert into public.message_template_defaults (key, business_type, stage, description, body, allowed_placeholders, required_placeholders, sort_order) values
 ('agent_joined','all','agent','Se envía cuando un asesor toma la conversación.',
  E'👋 Ahora te atiende un asesor de {business_name}. Cuéntanos en qué te podemos ayudar.','{business_name}','{}',171),
 ('agent_left','all','agent','Se envía cuando el asesor cierra la conversación; enseguida el bot muestra el menú.',
  E'Gracias por escribirnos. El asesor terminó esta conversación. Si necesitas algo más, aquí tienes el menú principal 👇','{business_name}','{}',172)
on conflict (key, business_type, locale) do nothing;
