-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE adjunto, antecedente, aplicacion, audit_log, auth.identities, auth.users, aviso_hallazgo, bloqueo_agenda, campana, campana_envio, comprobante, configuracion_clinica, consentimiento, consulta, contacto_tutor, conversacion, disponibilidad, especialidad, intento_publico, invitacion_tutor, lote, mascota, mascota_token_qr, mascota_tutor, medicacion_en_curso, mensaje, movimiento_caja, movimiento_stock, notificacion_log, orden, orden_item, pago, perfil, peso_registro, politica_privacidad, preferencia_notificacion, producto, profesional, promocion, push_subscription, realtime.messages, receta, receta_item, recordatorio, reserva_stock, solicitud_reposicion, storage.buckets, storage.objects, turno, turno_caja CASCADE;





INSERT INTO auth.identities VALUES
	('04ac61b1-6bc0-43a6-9428-c3950bba58ef', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', '{"sub": "00000000-0000-0000-0000-000000000001", "email": "admin@ojosdecielo.test", "email_verified": true}', 'email', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL),
	('13cc595e-b4db-494d-9b65-f3bc094e3fda', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000002', '{"sub": "00000000-0000-0000-0000-000000000002", "email": "vet@ojosdecielo.test", "email_verified": true}', 'email', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL),
	('f5f0a006-2a4c-482b-bc04-44c283737764', '00000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000003', '{"sub": "00000000-0000-0000-0000-000000000003", "email": "recepcion@ojosdecielo.test", "email_verified": true}', 'email', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL),
	('8cb49cd0-6a8c-4668-b125-b9d98adb1d9c', '00000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000004', '{"sub": "00000000-0000-0000-0000-000000000004", "email": "ana@ejemplo.test", "email_verified": true}', 'email', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL),
	('fac9b94e-13ed-49f9-b245-6b071153ba74', '00000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-000000000005', '{"sub": "00000000-0000-0000-0000-000000000005", "email": "bruno@ejemplo.test", "email_verified": true}', 'email', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL),
	('7a94fb8f-9277-49d8-85c0-34ff4a78fd86', '00000000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-000000000006', '{"sub": "00000000-0000-0000-0000-000000000006", "email": "clara@ejemplo.test", "email_verified": true}', 'email', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL);



INSERT INTO auth.users VALUES
	('00000000-0000-0000-0000-000000000001', 'admin@ojosdecielo.test', '{"nombre": "Lucía", "apellido": "Fernández"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL, '2026-12-31 11:21:57.98897+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$84mAgBWijTGKe/Hs7fMeUuJ6eRmBaT4xA9Lxcd9wbYzWK3WQZGJO2', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('00000000-0000-0000-0000-000000000002', 'vet@ojosdecielo.test', '{"nombre": "Martín", "apellido": "Gómez"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL, '2026-12-31 11:21:57.98897+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$2nrHU6IpmC4XTYecDZTWZuuX4E4Uy2mL3vPw4fdW7af4y8I9lRdiu', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('00000000-0000-0000-0000-000000000003', 'recepcion@ojosdecielo.test', '{"nombre": "Carla", "apellido": "Ruiz"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL, '2026-12-31 11:21:57.98897+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$J/d/iSz1SytqOLE7RpZx1u04qoTtTN2o1SVMc/fZMSpHXRtD11AlS', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('00000000-0000-0000-0000-000000000004', 'ana@ejemplo.test', '{"nombre": "Ana", "apellido": "Molina"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL, '2026-12-31 11:21:57.98897+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$ucxpB9uF0uVnG2NFCO.Psum5ExCNGgAfcxw5SfwMYugZXZozOTcWG', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('00000000-0000-0000-0000-000000000005', 'bruno@ejemplo.test', '{"nombre": "Bruno", "apellido": "Molina"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL, '2026-12-31 11:21:57.98897+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$AmndoHHB6jiKjnUylOEwkuCkP5MAvQY.vG2GBu7JzUqTIVR.kMReG', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('00000000-0000-0000-0000-000000000006', 'clara@ejemplo.test', '{"nombre": "Clara", "apellido": "Sosa"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', NULL, '2026-12-31 11:21:57.98897+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$8Gtgoq3Ge59H6IxmqFGp2uN/lq5Sxjn5eV0gtDxAbguyqhXofXBoq', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);






INSERT INTO public.perfil VALUES
	('00000000-0000-0000-0000-000000000004', 'Ana', 'Molina', NULL, NULL, 'ana@ejemplo.test', true, NULL, '2026-12-31 11:21:57.98897+07', NULL, '{cliente}'),
	('00000000-0000-0000-0000-000000000005', 'Bruno', 'Molina', NULL, NULL, 'bruno@ejemplo.test', true, NULL, '2026-12-31 11:21:57.98897+07', NULL, '{cliente}'),
	('00000000-0000-0000-0000-000000000006', 'Clara', 'Sosa', NULL, NULL, 'clara@ejemplo.test', true, NULL, '2026-12-31 11:21:57.98897+07', NULL, '{cliente}'),
	('00000000-0000-0000-0000-000000000001', 'Lucía', 'Fernández', NULL, NULL, 'admin@ojosdecielo.test', true, NULL, '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '{administrador}'),
	('00000000-0000-0000-0000-000000000002', 'Martín', 'Gómez', NULL, NULL, 'vet@ojosdecielo.test', true, NULL, '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '{veterinario}'),
	('00000000-0000-0000-0000-000000000003', 'Carla', 'Ruiz', NULL, NULL, 'recepcion@ojosdecielo.test', true, NULL, '2026-12-31 11:21:57.98897+07', '2026-12-31 11:21:57.98897+07', '{recepcionista}');















INSERT INTO public.audit_log VALUES
	(1, NULL, 'perfil', '00000000-0000-0000-0000-000000000001', 'INSERT', NULL, '{"id": "00000000-0000-0000-0000-000000000001", "dni": null, "email": "admin@ojosdecielo.test", "roles": ["cliente"], "activo": true, "nombre": "Lucía", "apellido": "Fernández", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '2026-12-31 11:21:57.98897+07'),
	(2, NULL, 'perfil', '00000000-0000-0000-0000-000000000002', 'INSERT', NULL, '{"id": "00000000-0000-0000-0000-000000000002", "dni": null, "email": "vet@ojosdecielo.test", "roles": ["cliente"], "activo": true, "nombre": "Martín", "apellido": "Gómez", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '2026-12-31 11:21:57.98897+07'),
	(3, NULL, 'perfil', '00000000-0000-0000-0000-000000000003', 'INSERT', NULL, '{"id": "00000000-0000-0000-0000-000000000003", "dni": null, "email": "recepcion@ojosdecielo.test", "roles": ["cliente"], "activo": true, "nombre": "Carla", "apellido": "Ruiz", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '2026-12-31 11:21:57.98897+07'),
	(4, NULL, 'perfil', '00000000-0000-0000-0000-000000000004', 'INSERT', NULL, '{"id": "00000000-0000-0000-0000-000000000004", "dni": null, "email": "ana@ejemplo.test", "roles": ["cliente"], "activo": true, "nombre": "Ana", "apellido": "Molina", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '2026-12-31 11:21:57.98897+07'),
	(5, NULL, 'perfil', '00000000-0000-0000-0000-000000000005', 'INSERT', NULL, '{"id": "00000000-0000-0000-0000-000000000005", "dni": null, "email": "bruno@ejemplo.test", "roles": ["cliente"], "activo": true, "nombre": "Bruno", "apellido": "Molina", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '2026-12-31 11:21:57.98897+07'),
	(6, NULL, 'perfil', '00000000-0000-0000-0000-000000000006', 'INSERT', NULL, '{"id": "00000000-0000-0000-0000-000000000006", "dni": null, "email": "clara@ejemplo.test", "roles": ["cliente"], "activo": true, "nombre": "Clara", "apellido": "Sosa", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '2026-12-31 11:21:57.98897+07'),
	(7, NULL, 'perfil', '00000000-0000-0000-0000-000000000001', 'UPDATE', '{"id": "00000000-0000-0000-0000-000000000001", "dni": null, "email": "admin@ojosdecielo.test", "roles": ["cliente"], "activo": true, "nombre": "Lucía", "apellido": "Fernández", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '{"id": "00000000-0000-0000-0000-000000000001", "dni": null, "email": "admin@ojosdecielo.test", "roles": ["administrador"], "activo": true, "nombre": "Lucía", "apellido": "Fernández", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": "2026-12-31T11:21:57.98897+07:00"}', '2026-12-31 11:21:57.98897+07'),
	(8, NULL, 'perfil', '00000000-0000-0000-0000-000000000002', 'UPDATE', '{"id": "00000000-0000-0000-0000-000000000002", "dni": null, "email": "vet@ojosdecielo.test", "roles": ["cliente"], "activo": true, "nombre": "Martín", "apellido": "Gómez", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '{"id": "00000000-0000-0000-0000-000000000002", "dni": null, "email": "vet@ojosdecielo.test", "roles": ["veterinario"], "activo": true, "nombre": "Martín", "apellido": "Gómez", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": "2026-12-31T11:21:57.98897+07:00"}', '2026-12-31 11:21:57.98897+07'),
	(9, NULL, 'perfil', '00000000-0000-0000-0000-000000000003', 'UPDATE', '{"id": "00000000-0000-0000-0000-000000000003", "dni": null, "email": "recepcion@ojosdecielo.test", "roles": ["cliente"], "activo": true, "nombre": "Carla", "apellido": "Ruiz", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": null}', '{"id": "00000000-0000-0000-0000-000000000003", "dni": null, "email": "recepcion@ojosdecielo.test", "roles": ["recepcionista"], "activo": true, "nombre": "Carla", "apellido": "Ruiz", "telefono": null, "creado_en": "2026-12-31T11:21:57.98897+07:00", "archivado_en": null, "actualizado_en": "2026-12-31T11:21:57.98897+07:00"}', '2026-12-31 11:21:57.98897+07');






INSERT INTO public.profesional VALUES
	('8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', '00000000-0000-0000-0000-000000000002', 'MP 12345', '#2563eb', true, '2026-12-31 11:21:58.017766+07');





















INSERT INTO public.configuracion_clinica VALUES
	(1, 'Ojos de Cielo', NULL, 'Av. Siempreviva 742', 'Buenos Aires', '+54 11 5555-5555', 'contacto@ojosdecielo.test', '{"sab": "09:00-13:00", "lun_vie": "09:00-19:00"}', '#2563eb', 24, '{}', '2026-12-31 11:21:57.739744+07', '2026-12-31 11:21:57.98897+07');



INSERT INTO public.politica_privacidad VALUES
	('0.1-borrador', '
# Política de privacidad

**Versión 0.1 — borrador pendiente de revisión legal.**

## Quién es responsable de tus datos

La clínica veterinaria que opera esta aplicación. Sus datos de contacto figuran
en la sección "La clínica" de la app y al pie de cada receta.

## Qué datos tomamos y para qué

**Tuyos:** nombre, apellido, email y teléfono. Los usamos para identificarte,
avisarte de los turnos y recordatorios de tu mascota, y para que la clínica
pueda comunicarse con vos. El email y la contraseña son necesarios para tener
cuenta; el teléfono es opcional, pero sin él la clínica no puede llamarte si
encuentran a tu mascota perdida.

**De tu mascota:** especie, raza, fecha de nacimiento, peso, vacunas,
antecedentes, medicación, consultas y estudios. Los datos de salud de un animal
no son datos personales sensibles en los términos de la Ley 25.326: esa
categoría aplica a personas.

**De uso:** si activás las notificaciones, guardamos un identificador del
navegador de tu celular para poder enviarlas. Podés desactivarlas cuando
quieras y lo borramos.

## Con quién los compartimos

- **Los otros tutores de tu mascota.** Si compartís el cuidado, ven la misma
  ficha que vos. Lo autorizás vos al invitarlos y podés revocarlo.
- **El personal de la clínica.** Ven tus datos de contacto y la ficha de tus
  mascotas para poder atenderlas.
- **Supabase**, que aloja la base de datos y los archivos, como proveedor de
  infraestructura.
- **MercadoPago**, si pagás por la app. Los datos de tu tarjeta no pasan por
  esta aplicación en ningún momento: los ingresás en el sitio de MercadoPago.

No vendemos ni cedemos tus datos a terceros con fines publicitarios.

## Las páginas públicas

Dos partes de la aplicación se pueden ver sin cuenta:

- **El QR de tu mascota.** Quien lo escanee ve su nombre, especie, raza y foto.
  Tu nombre de pila y tu teléfono aparecen **sólo si vos la marcaste como
  perdida**, y dejan de aparecer cuando la marcás como encontrada.
- **La verificación de recetas.** Con el código de una receta se puede ver qué
  contiene, quién la emitió y si está vigente. No muestra ningún dato tuyo.

## Publicidad y campañas

La clínica puede mandarte avisos sobre campañas de vacunación u ofertas. Podés
desactivarlos desde Recordatorios sin perder los avisos de salud de tu mascota,
que son otra cosa. También podés pedir que te den de baja escribiéndole a la
clínica.

## Tus derechos

Podés pedir en cualquier momento acceder a tus datos, corregirlos o que los
borremos, escribiéndole a la clínica por los medios de contacto de la app. La
Ley 25.326 te da derecho a una respuesta gratuita cada seis meses.

La **Agencia de Acceso a la Información Pública** es el organismo de control y
atiende las denuncias por incumplimiento.

## Cuánto tiempo los guardamos

Mientras tengas cuenta. Si pedís que borremos tus datos, se eliminan tus datos
personales. La historia clínica de tu mascota puede conservarse anonimizada
cuando la clínica tenga obligación profesional de hacerlo.

## Cambios

Si cambiamos esta política te vamos a pedir que aceptes la versión nueva.
Guardamos qué versión aceptaste y cuándo.
', true, '2026-12-31 11:21:57.963201+07');












INSERT INTO public.disponibilidad VALUES
	('48051f9f-8b9b-492d-b692-a04037ff103c', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 1, '09:00:00', '13:00:00', '2026-12-31', NULL),
	('5a210540-87a7-4735-b0ac-3cd7c4c76ed4', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 1, '16:00:00', '20:00:00', '2026-12-31', NULL),
	('ba1755f4-6615-473a-91fe-f2b813a8b864', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 2, '09:00:00', '13:00:00', '2026-12-31', NULL),
	('b07d226e-7b6e-489e-abdb-86771dc72f1e', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 2, '16:00:00', '20:00:00', '2026-12-31', NULL),
	('2d0732c5-99a7-496e-b790-116ca1107061', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 3, '09:00:00', '13:00:00', '2026-12-31', NULL),
	('894c3a27-21fc-4a79-a1e4-805acac01d31', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 3, '16:00:00', '20:00:00', '2026-12-31', NULL),
	('2cc75fe9-0208-4213-8a9d-ac64a6640cda', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 4, '09:00:00', '13:00:00', '2026-12-31', NULL),
	('b2542b41-c5ca-4bae-bd45-ad80a30e2dbd', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 4, '16:00:00', '20:00:00', '2026-12-31', NULL),
	('4ba3c08f-88c4-4176-8d07-64b4b0650728', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 5, '09:00:00', '13:00:00', '2026-12-31', NULL),
	('a4465ae8-f4f0-462b-b39a-a8c748bc8081', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 5, '16:00:00', '20:00:00', '2026-12-31', NULL),
	('bc534fc2-3d0a-4270-988b-fd8a340e9232', '8e17fa68-459d-4ec3-ba5e-0f6bfd65244a', 6, '09:00:00', '13:00:00', '2026-12-31', NULL);



INSERT INTO public.especialidad VALUES
	('b11caf11-6455-42f8-a3d0-88390f2af8dc', 'Consulta general', 30, false, NULL, true, '2026-12-31 11:21:58.017766+07'),
	('9759f398-f3e6-49e8-ae9b-50244c894aa7', 'Vacunación', 15, false, NULL, true, '2026-12-31 11:21:58.017766+07'),
	('7c746e89-4ec0-454c-b9d8-4027c02f3d4c', 'Cirugía', 90, false, NULL, true, '2026-12-31 11:21:58.017766+07');











































































INSERT INTO storage.buckets VALUES
	('mascotas', 'mascotas', NULL, false, false, 5242880, '{image/jpeg,image/png,image/webp,image/heic}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('estudios', 'estudios', NULL, false, false, 20971520, '{image/jpeg,image/png,image/webp,image/tiff,application/pdf,application/dicom}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('productos', 'productos', NULL, true, false, 5242880, '{image/jpeg,image/png,image/webp,image/heic}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.audit_log_id_seq', 13, true);



SELECT pg_catalog.setval('public.campana_envio_id_seq', 1, false);



SELECT pg_catalog.setval('public.consentimiento_id_seq', 1, false);



SELECT pg_catalog.setval('public.intento_publico_id_seq', 1, false);



SELECT pg_catalog.setval('public.notificacion_log_id_seq', 1, false);




