-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, cms_documents, form_drafts, leads, marketing_plans, marketing_schedule_rows, marketing_team_members, marketing_testimonials, member_checkins, member_commerce_customers, member_import_batches, member_import_rows, member_measurements, member_notes, member_payments, member_plan_snapshots, member_profiles, member_routine_exercise_feedback, member_routine_feedback, membership_payment_entries, membership_plans, membership_qr_scan_events, membership_request_annotations, membership_request_notes, membership_requests, memberships, pickup_request, pickup_request_annotations, pickup_request_payment_entries, products, realtime.messages, routine_assignments, routine_template_blocks, routine_template_exercises, routine_templates, site_settings, storage.buckets, storage.objects, store_categories, system_modules, trainer_profiles, training_zones, user_roles CASCADE;











INSERT INTO public.cms_documents VALUES
	('legal-cookies', 'legal', 'cookies', 'Politica de cookies', 'Informacion clara sobre las cookies basicas que usamos para el funcionamiento del sitio.', '# Que son las cookies
Las cookies son pequenos archivos que el navegador guarda para recordar informacion tecnica o de preferencia.

# Cookies usadas en este MVP
- Cookies tecnicas necesarias para sesiones, carrito y funcionamiento basico.
- Cookie local de preferencia para recordar tu decision sobre el banner.

# Gestion del consentimiento
Puedes aceptar o rechazar las cookies no esenciales desde el banner. Tambien puedes borrar cookies desde la configuracion de tu navegador.

# Mas informacion
Si tienes dudas sobre el uso de cookies en este sitio, escribe a hola@novaforza.pe.', 'Volver al inicio', '/', 'Politica de cookies | Nova Forza', 'Revisa que cookies utiliza Nova Forza para el funcionamiento del sitio y como puedes gestionarlas.', true, '2026-12-31 04:22:13.674688+07'),
	('legal-privacy', 'legal', 'privacidad', 'Politica de privacidad', 'Como tratamos tus datos cuando nos escribes, compras o interactuas con el gimnasio.', '# Responsable del tratamiento
Nova Forza Gym es responsable del tratamiento de los datos personales recogidos desde esta web.

# Que datos tratamos
- Datos de contacto que facilitas en formularios o procesos de compra.
- Datos operativos relacionados con pedidos pickup y atencion comercial.
- Datos tecnicos basicos para seguridad y funcionamiento del sitio.

# Para que usamos tus datos
- Responder consultas y gestionar altas de interes comercial.
- Preparar pedidos, pagos y recogidas en el club.
- Cumplir obligaciones legales, fiscales y de atencion al cliente.

# Conservacion
Conservamos los datos el tiempo necesario para la relacion comercial o mientras exista una obligacion legal aplicable.

# Derechos
Puedes solicitar acceso, rectificacion, supresion, oposicion o limitacion escribiendo a hola@novaforza.pe.', 'Contactar con el gimnasio', 'mailto:hola@novaforza.pe', 'Politica de privacidad | Nova Forza', 'Consulta como Nova Forza trata los datos personales recogidos desde la web, la tienda y los formularios.', true, '2026-12-31 04:22:13.674688+07'),
	('legal-terms', 'legal', 'terminos', 'Terminos y condiciones', 'Condiciones generales de uso de la web, del catalogo y de la operativa de pedidos pickup.', '# Uso del sitio
Esta web ofrece informacion comercial del gimnasio y un mini ecommerce con recogida local.

# Precios y catalogo
Los precios visibles se muestran en la moneda configurada por la tienda. En el checkout PayPal puede mostrarse un importe estimado en USD para el cobro.

# Pedidos pickup
- Los productos se recogen en el club.
- El usuario debe facilitar un email valido para recibir confirmaciones.
- Nova Forza puede contactar al cliente si necesita validar stock o recogida.

# Disponibilidad
La disponibilidad puede cambiar entre la navegacion y la confirmacion final del pedido.

# Responsabilidad
Nova Forza no responde de interrupciones temporales del servicio ajenas a su control razonable.', 'Ver tienda', '/tienda', 'Terminos y condiciones | Nova Forza', 'Condiciones generales de uso de la web y de la operativa pickup de Nova Forza.', true, '2026-12-31 04:22:13.674688+07'),
	('legal-withdrawal', 'legal', 'desistimiento', 'Politica de desistimiento', 'Condiciones para cancelaciones, desistimiento y gestion de incidencias en pedidos pickup.', '# Cancelaciones
Si necesitas cancelar un pedido, contacta con el gimnasio lo antes posible indicando el numero de referencia.

# Derecho de desistimiento
Cuando la normativa aplicable reconozca derecho de desistimiento, el cliente podra ejercerlo dentro del plazo legal, siempre que el producto no este excluido por su naturaleza o uso.

# Productos excluidos o condicionados
- Productos abiertos, desprecintados o con riesgo higienico pueden no admitir devolucion.
- Suplementos o alimentos manipulados no se aceptaran si su estado ya no garantiza seguridad.

# Como solicitarlo
Escribe a hola@novaforza.pe indicando pedido, motivo y estado del producto.', 'Escribir al soporte', 'mailto:hola@novaforza.pe', 'Politica de desistimiento | Nova Forza', 'Consulta las condiciones de cancelacion y desistimiento aplicables a los pedidos pickup de Nova Forza.', true, '2026-12-31 04:22:13.674688+07'),
	('legal-notice', 'legal', 'aviso-legal', 'Aviso legal', 'Identificacion del titular del sitio y reglas basicas de uso del contenido publicado.', '# Titular del sitio
Nova Forza Gym es el titular de esta web y de los contenidos publicados en ella.

# Propiedad intelectual
Los textos, imagenes, marcas y elementos visuales del sitio no pueden reutilizarse sin autorizacion expresa.

# Uso adecuado
El usuario se compromete a utilizar el sitio de forma licita, sin alterar servicios, formularios o procesos de compra.

# Contacto
Para cuestiones legales o de contenido, escribe a hola@novaforza.pe.', 'Contactar', 'mailto:hola@novaforza.pe', 'Aviso legal | Nova Forza', 'Datos identificativos y condiciones legales basicas de uso del sitio de Nova Forza.', true, '2026-12-31 04:22:13.674688+07'),
	('system-cookie-banner', 'system', 'banner-cookies', 'Cookies y preferencias del sitio', 'Usamos cookies tecnicas para que la web funcione y una preferencia local para recordar tu decision.', 'Puedes aceptar o rechazar las cookies no esenciales. Si continuas, seguiremos usando solo las necesarias para sesion, carrito y funcionamiento basico.', 'Ver politica de cookies', '/cookies', 'Banner de cookies | Nova Forza', 'Texto operativo del banner de cookies del sitio de Nova Forza.', true, '2026-12-31 04:22:13.674688+07'),
	('system-error-generic', 'system', 'error-general', 'Algo no ha salido como esperabamos', 'La pagina ha encontrado un problema temporal y estamos trabajando para estabilizarla.', 'Puedes reintentar en unos segundos o volver al inicio para seguir navegando sin perder el contexto principal.', 'Volver al inicio', '/', 'Error general del sitio | Nova Forza', 'Copia generica para incidencias temporales del sitio publico.', true, '2026-12-31 04:22:13.674688+07'),
	('system-error-catalog', 'system', 'error-catalogo', 'No pudimos cargar la tienda', 'El catalogo no esta disponible en este momento.', 'La tienda funciona con el catalogo operativo conectado. Reintenta en unos instantes o vuelve al inicio mientras el servicio se recupera.', 'Volver al inicio', '/', 'Error de catalogo | Nova Forza', 'Copia generica para el estado de error de la tienda y del catalogo.', true, '2026-12-31 04:22:13.674688+07'),
	('system-error-not-found', 'system', 'error-no-encontrado', 'No encontramos esa pagina', 'La ruta que buscas ya no existe o nunca estuvo disponible.', 'Vuelve al inicio, revisa la tienda o usa el menu principal para seguir navegando.', 'Ir al inicio', '/', 'Pagina no encontrada | Nova Forza', 'Copia generica para estados 404 en la web publica.', true, '2026-12-31 04:22:13.674688+07'),
	('system-error-access', 'system', 'error-acceso', 'Acceso restringido', 'No tienes permisos para ver este contenido o la sesion requerida ya no es valida.', 'Si crees que esto es un error, vuelve a iniciar sesion o contacta con el gimnasio para recibir ayuda.', 'Ir a acceso', '/acceso', 'Acceso restringido | Nova Forza', 'Copia generica para estados de acceso no autorizado o restringido.', true, '2026-12-31 04:22:13.674688+07');






INSERT INTO public.leads VALUES
	('eebfa672-268a-44f1-8268-a3d5c212fa84', 'Lucia Romero', 'lucia@example.com', '+51 999 112 233', 'Quiero reservar una prueba y saber que plan me conviene si busco bajar grasa.', 'seed', 'new', '{"demo": true, "interest": "prueba"}', '2026-12-31 04:22:13.675031+07', NULL, NULL, NULL, 'Responder hoy con los planes iniciales y ofrecer una prueba guiada.'),
	('2e6fcd03-de52-46f2-a7e8-e346e7dcfe77', 'Diego Flores', 'diego@example.com', '+51 988 445 566', 'Me interesa el plan Progreso para entrenar fuerza antes de ir a trabajar.', 'seed', 'contacted', '{"demo": true, "interest": "plan progreso"}', '2026-12-31 04:22:13.675031+07', '2026-12-30 08:22:13.675031+07', 'WhatsApp', 'Pidio precios y horarios antes de agendar visita.', 'Enviar comparativa de horarios y confirmar visita esta semana.'),
	('13bc0883-ab07-4513-ad5a-fe2bd6b00243', 'Paola Rivas', 'paola@example.com', NULL, 'Ya hice la visita guiada y quiero volver para cerrar mi inscripcion este fin de semana.', 'seed', 'closed', '{"demo": true, "interest": "inscripcion"}', '2026-12-31 04:22:13.675031+07', '2026-12-29 08:22:13.675031+07', 'Visita guiada', 'Inscripcion cerrada tras visita y seguimiento final.', NULL);



INSERT INTO public.site_settings VALUES
	(1, 'Nova Forza', 'Fuerza, disciplina y progreso real para quienes entrenan en serio.', 'Entrenamiento premium en Lima', 'El poder de tu progreso comienza aqui', 'Entrenamiento de fuerza de elite con asesoria personalizada en un ambiente disenado para resultados reales en Lima.', 'Reserva tu prueba', 'Ver planes', '/video/video.mp4', true, 'promotion', 'Matricula gratis por tiempo limitado para nuevos socios.', 'Reserva tu prueba', '#contacto', '2027-01-30 04:22:13.673511+07', 'Planes claros para empezar, progresar y sostener resultados.', 'Entrenadores que corrigen, acompanan y hacen seguimiento real.', 'Sala premium local con horarios amplios y recogida en tienda.', 'hola@novaforza.pe', 'pedidos@novaforza.pe', 'pedidos@novaforza.pe', '+34 654 19 47 88', 'https://wa.me/34654194788', 'Av. Progreso 245, zona comercial local', 'Lunes a viernes de 6:00 a 22:00. Sabados de 8:00 a 14:00.', 'Nova Forza | Gimnasio premium de fuerza y progreso real', 'Web comercial de Nova Forza: planes claros, horarios amplios, asesoria cercana y una experiencia premium para entrenar con seriedad.', '{"gimnasio premium",fuerza,"planes de gimnasio","entrenamiento personalizado","nova forza"}', 'https://novaforza.pe', NULL, 'Nova Forza es un gimnasio local orientado a fuerza, progreso real y una experiencia seria y cercana.', '2026-12-31 04:22:13.673511+07', NULL, NULL, '#d71920', '#111111', NULL, '{"font": "Inter", "colors": {"accent": "#f3f4f6", "primary": "#d71920", "secondary": "#111111", "background": "#f5f5f0"}, "radius": "0rem"}', '/* Define tus reglas CSS aqui */
:root {
  --brand-primary: #d71920;
  --radius-base: 0px;
}');



INSERT INTO public.marketing_plans VALUES
	('11111111-1111-1111-1111-111111111111', 1, 'Basico Forza', NULL, 'S/150', '/mes', NULL, '[{"label": "Acceso zona pesas libre", "included": true}, {"label": "Horarios limitados", "included": false}, {"label": "Sin asesoria nutricional", "included": false}]', false, 0, true, '2026-12-31 04:22:13.537877+07', '2026-12-31 04:22:13.67383+07'),
	('22222222-2222-2222-2222-222222222222', 1, 'Elite Mensual', NULL, 'S/280', '/mes', 'Recomendado', '[{"label": "Acceso total 24/7", "included": true}, {"label": "Evaluacion nutricional", "included": true}, {"label": "1 Sesion PT mensual", "included": true}, {"label": "Acceso a clases grupales", "included": true}]', true, 1, true, '2026-12-31 04:22:13.537877+07', '2026-12-31 04:22:13.67383+07'),
	('33333333-3333-3333-3333-333333333333', 1, 'Plan Anual Pro', NULL, 'S/2500', '/ano', NULL, '[{"label": "Todo lo del plan Elite", "included": true}, {"label": "2 Sesiones PT/mes", "included": true}, {"label": "Kit Nova Forza de bienvenida", "included": true}, {"label": "Invitado mensual gratuito", "included": true}]', false, 2, true, '2026-12-31 04:22:13.537877+07', '2026-12-31 04:22:13.67383+07');



INSERT INTO public.marketing_schedule_rows VALUES
	('44444444-4444-4444-4444-444444444444', 1, 'Lunes - Viernes', NULL, '05:00 AM', '11:00 PM', 0, true, '2026-12-31 04:22:13.538346+07', '2026-12-31 04:22:13.674013+07'),
	('55555555-5555-5555-5555-555555555555', 1, 'Sabados', NULL, '07:00 AM', '08:00 PM', 1, true, '2026-12-31 04:22:13.538346+07', '2026-12-31 04:22:13.674013+07'),
	('66666666-6666-6666-6666-666666666666', 1, 'Domingos y Feriados', NULL, '08:00 AM', '04:00 PM', 2, true, '2026-12-31 04:22:13.538346+07', '2026-12-31 04:22:13.674013+07');



INSERT INTO public.marketing_team_members VALUES
	('77777777-7777-7777-7777-777777777771', 1, 'Carlos Mendoza', 'Powerlifting & Hipertrofia', 'Ex-competidor nacional enfocado en mecanicas de levantamiento pesado y prevencion de lesiones.', '/images/trainers/trainer-1.png', 0, true, '2026-12-31 04:22:13.674155+07', '2026-12-31 04:22:13.674155+07'),
	('77777777-7777-7777-7777-777777777772', 1, 'Elena Vargas', 'Entrenamiento Funcional', 'Especialista en movilidad y acondicionamiento metabolico. Certificacion NASM.', '/images/trainers/trainer-2.png', 1, true, '2026-12-31 04:22:13.674155+07', '2026-12-31 04:22:13.674155+07'),
	('77777777-7777-7777-7777-777777777773', 1, 'Ricardo Diaz', 'Nutricion Deportiva', 'Experto en recomposicion corporal y diseno de planes alimenticios personalizados para atletas.', '/images/trainers/trainer-3.png', 2, true, '2026-12-31 04:22:13.674155+07', '2026-12-31 04:22:13.674155+07');



INSERT INTO public.membership_plans VALUES
	('fd0d666c-685d-4706-9a6f-791e675bba73', 'base-30d', 'Membresia Base', 'Acceso general al club y seguimiento operativo basico para socios que pagan de forma flexible.', 120.00, 'PEN', '30 dias', 30, true, true, 10, 'Plan inicial para operacion manual del gym.', '2026-12-31 04:22:13.578078+07', '2026-12-31 11:22:13.658762+07', NULL, NULL, 'pending', NULL, NULL, 'PM-1M', false, 0, 0),
	('7632692a-9b0e-4e30-a7f6-e84dad638a1d', 'elite-30d', 'Membresia Elite', 'Plan premium para clientes con seguimiento mas cercano, pagos fraccionados y control de vigencia manual.', 260.00, 'PEN', '30 dias', 30, true, false, 30, 'Usar como base mientras se cierra el catalogo definitivo.', '2026-12-31 04:22:13.578078+07', '2026-12-31 11:22:13.658762+07', NULL, NULL, 'pending', NULL, NULL, 'PE-1M', false, 0, 0),
	('77b80ed1-49a8-4f81-91ba-73ea64514987', 'fuerza-30d', 'Membresia Fuerza', 'Pensada para alumnos en fase activa de entrenamiento con acompanamiento y renovacion mensual.', 180.00, 'PEN', '30 dias', 30, true, false, 20, 'Incluye espacio para asignacion de coach responsable.', '2026-12-31 04:22:13.578078+07', '2026-12-31 11:22:13.658762+07', NULL, NULL, 'pending', NULL, NULL, 'PF-1M', false, 0, 0);














































































INSERT INTO public.store_categories VALUES
	('af16ca01-6e40-4aba-a1dd-fdc32c1c70c9', NULL, 'suplementos', 'Suplementos', 'Base principal para nutricion y suplementacion.', NULL, 1, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('85680827-c1ec-4d8e-9f30-b5cd24aef5d7', NULL, 'accesorios', 'Accesorios', 'Apoyos funcionales para entrenamiento y sala.', NULL, 2, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('a8f83a79-398d-4a33-94d9-d819429a47a0', NULL, 'merchandising', 'Merchandising', 'Prendas y objetos con identidad Nova Forza.', NULL, 3, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('b61892c6-3e1c-46f7-85b6-a5710795baec', NULL, 'proteinas', 'Proteinas', 'Proteinas y aislados pensados para recuperacion y rendimiento.', NULL, 1, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('a06abcca-7fe8-4925-8024-22b78cec75e8', NULL, 'creatinas', 'Creatinas', 'Soporte diario para fuerza y potencia.', NULL, 2, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('b1a4ac44-5f2a-470f-9d69-996a8ccbfb84', NULL, 'shakers', 'Shakers', 'Mezcla y transporte para suplementacion diaria.', NULL, 1, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('314a360c-0919-4913-b5d3-0aa38f746096', NULL, 'agarre', 'Agarre', 'Accesorios para tirones pesados y proteccion de manos.', NULL, 2, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('fea43d99-743e-4f31-91d1-efddbe1095d9', NULL, 'hidratacion', 'Hidratacion', 'Botellas y piezas para entrenar con comodidad.', NULL, 3, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('c9ffa6aa-3882-452e-bad3-6f48126897f0', NULL, 'ropa-tecnica', 'Ropa tecnica', 'Prendas funcionales con estetica Nova Forza.', NULL, 1, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07'),
	('c077a9b3-04da-46bc-8f9a-00cc3122225a', NULL, 'movilidad', 'Movilidad', 'Accesorios para activacion y trabajo complementario.', NULL, 4, true, '2026-12-31 11:22:13.676111+07', '2026-12-31 11:22:13.676111+07');



INSERT INTO public.products VALUES
	('9711bc9f-0c09-4a28-aa92-f2b4f0da75df', 'creatina-monohidratada-300g', 'Creatina Monohidratada 300 g', 'suplementos', 'Soporte diario para fuerza, potencia y mejor recuperacion entre sesiones exigentes.', 'Creatina monohidratada micronizada, facil de disolver y pensada para quien entrena con constancia. Una opcion simple y efectiva para acompanar fases de fuerza, hipertrofia o rendimiento general sin formulas innecesarias.', 99.90, 'PEN', 'in_stock', true, true, 'Recogida rapida en recepcion durante el horario del club.', '{/images/products/nova-creatina.webp}', '{Fuerza,Recuperacion,"Uso diario"}', '{"300 g de creatina monohidratada micronizada.","Formato comodo para ciclos largos o mantenimiento.","Facil de combinar con tu rutina postentrenamiento."}', 'Disponible en tienda', true, 1, '2026-12-31 11:22:13.515611+07', '2026-12-31 11:22:13.676777+07', 'Base de rendimiento', NULL, NULL, 'Recogida en Nova Forza Gym', 'Tu bote estara listo en recepcion en menos de 24 horas laborables.', '{"Mejora la potencia en esfuerzos repetidos.","Ayuda a sostener fases de fuerza e hipertrofia.","Formato simple y facil de integrar a diario."}', '{"Mezcla una toma diaria con agua o batido.","Tomala de forma constante para notar mejores resultados."}', '[{"label": "Peso neto", "value": "300 g"}, {"label": "Servicios", "value": "60 aprox."}, {"label": "Formato", "value": "Monohidratada micronizada"}]', 'a06abcca-7fe8-4925-8024-22b78cec75e8', NULL),
	('407725b4-ce0b-4bac-8f0d-54415ba9e350', 'shaker-premium-nova-forza', 'Shaker Premium Nova Forza', 'accesorios', 'Shaker robusto de 700 ml con cierre seguro y diseno limpio para el dia a dia.', 'Un basico bien resuelto para llevar proteina, creatina o bebida isotonica sin fugas ni piezas incomodas. Tiene cuerpo solido, tapa firme y una presencia alineada con la estetica de Nova Forza.', 59.90, 'PEN', 'in_stock', false, true, 'Disponible para recogida inmediata en el club.', '{/images/products/nova-shaker.webp}', '{Hidratacion,Entreno,"Nova Forza"}', '{"Capacidad de 700 ml.","Cierre seguro para mochila o taquilla.","Acabado limpio y facil de lavar."}', 'Disponible en tienda', true, 3, '2026-12-31 11:22:13.516695+07', '2026-12-31 11:22:13.677156+07', NULL, NULL, NULL, NULL, NULL, '{}', '{}', '[]', 'b1a4ac44-5f2a-470f-9d69-996a8ccbfb84', NULL),
	('47184f92-aa99-4a0b-b2cd-e96618922546', 'guantes-entrenamiento-nova', 'Guantes de Entrenamiento Nova', 'accesorios', 'Proteccion y agarre superior con materiales transpirables y refuerzo en palma.', 'Guantes tecnicos para sesiones de alto volumen. Protegen la mano sin sacrificar la movilidad ni el tacto con la barra. Ajuste ergonomico y durabilidad industrial.', 19.90, 'EUR', 'in_stock', false, true, 'Disponibles en varias tallas en el club.', '{/images/products/nova-guantes.webp}', '{Proteccion,Entreno,Accesorios}', '{"Material transpirable de alta calidad.","Refuerzo acolchado en zonas de mayor presion.","Cierre de velcro ajustable."}', 'Disponible en tienda', true, 5, '2026-12-31 11:22:13.675428+07', '2026-12-31 11:22:13.677283+07', NULL, NULL, NULL, 'Recogida en Nova Forza Gym', 'Puebatelos y llevatelos hoy mismo.', '{}', '{}', '[]', '314a360c-0919-4913-b5d3-0aa38f746096', NULL),
	('32c929ff-5f35-4b50-9285-49f2e3a75008', 'whey-protein-isolate-2kg', 'Nova Forza Isolate Whey Protein', 'suplementos', 'Proteina aislada de digestion ligera para cubrir la ingesta diaria sin complicaciones.', 'Maximiza tu recuperacion con nuestra formula de rapida absorcion. Disenada para atletas que buscan pureza absoluta: 25 g de proteina, 0 g de azucar y un perfil completo de aminoacidos para alimentar tu fuerza.', 189.90, 'PEN', 'low_stock', true, true, 'Ultimas unidades disponibles esta semana en el mostrador de Nova Forza.', '{/images/products/nova-whey.webp}', '{Recuperacion,Proteina,Postentreno}', '{"25 g de proteina por servicio.","0 g de azucar y digestion comoda.","Perfil premium para volumen o definicion."}', 'Reservar para recogida', true, 2, '2026-12-31 11:22:13.516186+07', '2026-12-31 11:22:13.677013+07', 'Suplemento de elite', 219.90, 'Ahorra 15%', 'Recogida en Nova Forza Gym', 'Tu producto estara listo en recepcion en menos de 24 horas laborables. Presenta tu email de confirmacion.', '{"Sintesis muscular acelerada.","Pureza del 90% de proteina aislada.","Facil digestion sin hinchazon."}', '{"Mezcla un servicio (30 g) con 250 ml de agua o leche fria.","Agitar durante 30 segundos. Consumir preferiblemente despues del entrenamiento o entre comidas para mantener el anabolismo."}', '[{"label": "Peso neto", "value": "2 kg / 4.4 lbs"}, {"label": "Servicios", "value": "66 aprox."}, {"label": "Origen", "value": "Suiza"}]', 'b61892c6-3e1c-46f7-85b6-a5710795baec', NULL),
	('f886f800-1b94-454b-b482-ef267678411e', 'straps-de-levantamiento-pro', 'Straps de Levantamiento Pro', 'accesorios', 'Agarre extra para series pesadas de peso muerto, remos y tirones controlados.', 'Straps disenados para entrenamientos serios donde el agarre limita antes que la espalda o la cadena posterior. Construccion resistente, ajuste comodo y una sensacion firme para cargas altas.', 64.90, 'PEN', 'in_stock', true, true, 'Recogelos en recepcion y pruebalo el mismo dia en sala.', '{/images/products/nova-straps.webp}', '{Fuerza,Powerlifting,Agarre}', '{"Tejido resistente con tacto firme.","Pensados para tirones pesados y trabajo de espalda.","Faciles de guardar en mochila o cinturon."}', 'Reservar en local', true, 4, '2026-12-31 11:22:13.517017+07', '2026-12-31 11:22:13.677283+07', NULL, NULL, NULL, 'Recogida en Nova Forza Gym', 'Tu par de straps estara listo en recepcion en menos de 24h.', '{}', '{}', '[]', '314a360c-0919-4913-b5d3-0aa38f746096', NULL),
	('ab980e66-8fef-4e66-8f91-10c225265dde', 'polo-tecnico-nova-forza', 'Polo Tecnico Nova Forza', 'merchandising', 'Prenda ligera de corte deportivo con identidad limpia y presencia premium.', 'Polo tecnico desarrollado para entrenar, moverse por el club o llevar fuera del gimnasio sin caer en una estetica de merch generica. Patronaje comodo, tejido ligero y grafica sobria.', 120.00, 'PEN', 'in_stock', true, true, 'Disponible en varias tallas.', '{/images/products/nova-polo.webp}', '{Merch,"Nova Forza",Performance}', '{"Tejido tecnico ligero.","Corte limpio para entreno o uso casual.","Disponible en tallas S, M, L y XL."}', 'Reservar en local', true, 6, '2026-12-31 11:22:13.517432+07', '2026-12-31 11:22:13.677516+07', NULL, NULL, NULL, 'Recogida en Nova Forza Gym', 'Recogida inmediata según stock.', '{}', '{}', '[]', 'c9ffa6aa-3882-452e-bad3-6f48126897f0', NULL),
	('36c51841-bedb-471d-8b80-9539f01ea1e2', 'botella-termica-nova', 'Botella Termica Nova', 'accesorios', 'Mantiene la temperatura durante todo el entreno con un diseño industrial elegante.', 'Botella de acero inoxidable con doble pared. Resistente, sobria y diseñada para durar años. El complemento perfecto para mantenerte hidratado con estilo.', 22.50, 'EUR', 'in_stock', false, true, 'Recogida en el club.', '{/images/products/nova-botella.webp}', '{Hidratacion,Premium,Accesorios}', '{"Acero inoxidable de grado alimenticio.","Aislamiento térmico de larga duración.","Acabado negro mate anti-deslizante."}', 'Disponible en tienda', true, 7, '2026-12-31 11:22:13.675428+07', '2026-12-31 11:22:13.677659+07', NULL, NULL, NULL, 'Recogida en Nova Forza Gym', NULL, '{}', '{}', '[]', 'fea43d99-743e-4f31-91d1-efddbe1095d9', NULL),
	('6514ebfd-ae0e-4df0-a3a6-3a952cc964a1', 'banda-elastica-tela-nova', 'Banda Elastica de Tela Nova', 'accesorios', 'Resistencia premium sin deslizamientos, ideal para glúteo y pierna.', 'Banda de resistencia fabricada en tela técnica de alta durabilidad. A diferencia del látex, no se enrolla ni pellizca. Nivel de resistencia medio-alto.', 49.90, 'PEN', 'in_stock', false, true, 'Ideal para sala.', '{/images/products/nova-banda.webp}', '{Entrenamiento,Pierna,Accesorios}', '{"Tejido suave que no irrita la piel.","Agarre interno de silicona antideslizante.","Lavable y extremadamente resistente."}', 'Disponible en tienda', true, 8, '2026-12-31 11:22:13.675428+07', '2026-12-31 11:22:13.677767+07', NULL, NULL, NULL, 'Recogida en Nova Forza Gym', NULL, '{}', '{}', '[]', 'c077a9b3-04da-46bc-8f9a-00cc3122225a', NULL);



INSERT INTO public.system_modules OVERRIDING SYSTEM VALUE VALUES
	(1, 'tienda', true, 'Controla tienda publica, carrito pickup y dashboard commerce.', '2026-12-31 04:22:13.637315+07'),
	(2, 'rutinas', true, 'Controla editor y gestion de rutinas desde dashboard.', '2026-12-31 04:22:13.637315+07'),
	(3, 'leads', true, 'Controla bandeja comercial y widgets de captacion.', '2026-12-31 04:22:13.637315+07'),
	(4, 'marketing', true, 'Controla modulo operativo de marketing en dashboard.', '2026-12-31 04:22:13.637315+07'),
	(5, 'cms', true, 'Controla editor ligero de textos legales y sistema.', '2026-12-31 04:22:13.637315+07'),
	(6, 'mobile', true, 'Controla shell mobile, APIs /api/mobile y dashboard mobile.', '2026-12-31 04:22:13.641717+07');






INSERT INTO public.training_zones VALUES
	('00000000-0000-4000-8000-000000000001', 'peso-libre', 'Zona de peso libre', 'Fuerza', 'Racks, barras olimpicas y mancuernas para meterle en serio.', 'El espacio clave para construir fuerza real con libertad de movimiento, buena tecnica y progresion bien medida.', 'dumbbell', '/video/train/peso_libre.mp4', '/video/train/posters/peso_libre.jpg', 'Ver planes', '#planes', 1, true, '2026-12-31 04:22:13.677889+07', '2026-12-31 04:22:13.677889+07'),
	('00000000-0000-4000-8000-000000000002', 'alta-intensidad', 'Alta intensidad', 'HIIT', 'Sesiones explosivas para subir pulsaciones y sostener ritmo.', 'Bloques dinamicos para quienes quieren salir drenados, trabajar fuerte y llevar su resistencia a otro nivel.', 'flame', '/video/train/alta_intensidad.mp4', '/video/train/posters/alta_intensidad.jpg', 'Reservar prueba', '#contacto', 2, false, '2026-12-31 04:22:13.677889+07', '2026-12-31 04:22:13.677889+07'),
	('00000000-0000-4000-8000-000000000003', 'cardio', 'Acondicionamiento cardio', 'Cardio', 'Base aerobia y capacidad para complementar cualquier objetivo.', 'Cintas, remos y estaciones de trabajo para quemar, mejorar fondo fisico y sumar condicion sin perder foco.', 'heart-pulse', '/video/train/cardio.mp4', '/video/train/posters/cardio.jpg', 'Ver horarios', '#horarios', 3, false, '2026-12-31 04:22:13.677889+07', '2026-12-31 04:22:13.677889+07'),
	('00000000-0000-4000-8000-000000000004', 'actividades-dirigidas', 'Actividades dirigidas', 'Clases', 'Energia compartida, guia clara y sesiones con buen ritmo.', 'Entrena en grupo con sesiones guiadas que te ayudan a mantener constancia, tecnica y motivacion sin perder calidad.', 'users', '/video/train/actividades_dirigidas.mp4', '/video/train/posters/actividades_dirigidas.jpg', 'Hablar con un asesor', '#contacto', 4, false, '2026-12-31 04:22:13.677889+07', '2026-12-31 04:22:13.677889+07'),
	('00000000-0000-4000-8000-000000000005', 'ciclo-indoor', 'Ciclo indoor', 'Ciclo', 'Trabajo intenso con musica, ritmo y una sala que empuja.', 'Una experiencia inmersiva para quienes quieren quemar calorias, sumar resistencia y salir con la cabeza limpia.', 'bike', '/video/train/ciclo.mp4', '/video/train/posters/ciclo.jpg', 'Agendar visita', '#contacto', 5, false, '2026-12-31 04:22:13.677889+07', '2026-12-31 04:22:13.677889+07');









INSERT INTO storage.buckets VALUES
	('routine-assets', 'routine-assets', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('product-images', 'product-images', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('medusa-media', 'medusa-media', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('branding', 'branding', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('media', 'media', NULL, true, false, NULL, '{video/mp4,video/webm,video/quicktime}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.system_modules_id_seq', 6, true);




