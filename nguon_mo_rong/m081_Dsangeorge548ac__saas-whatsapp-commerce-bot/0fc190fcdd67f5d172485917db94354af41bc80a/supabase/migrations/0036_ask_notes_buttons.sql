-- 0036: la pregunta de notas del pedido ahora lleva dos botones ("Sí, agregar nota" / "No, continuar"), así que el texto
-- por defecto ya no le pide al cliente que escriba "No". Solo cambia el texto por defecto: los comercios que
-- personalizaron este mensaje (tenant_messages) conservan el suyo. Mejor práctica de UX: tocar un botón en vez de teclear.
update public.message_template_defaults
   set description = 'Pregunta si el cliente quiere agregar una nota. Se envía con dos botones: Sí / No.',
       body = '¿Quieres agregar alguna nota a tu pedido? Por ejemplo: «sin cebolla» o una referencia para la entrega.'
 where key = 'ask_notes' and business_type = 'all' and locale = 'es';
