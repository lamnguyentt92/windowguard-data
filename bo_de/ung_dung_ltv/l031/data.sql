-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, movements, products, realtime.messages, storage.buckets, storage.objects CASCADE;











INSERT INTO public.products VALUES
	('fb3d518d-a67b-4d2d-852b-e3a29db280cf', 'ABA-ARZ-001', 'Arroz Súper Extra 1kg', 'Abarrotes', 'pza', 28.5, 120, 40, '2026-12-31 11:22:14.265918+07'),
	('c51b0d50-7d63-466b-9918-937b69dea98a', 'ABA-FRJ-002', 'Frijol Negro 1kg', 'Abarrotes', 'pza', 34.0, 18, 30, '2026-12-31 11:22:14.265918+07'),
	('618230e2-48e5-4494-9ac5-5a7565009148', 'ABA-AZU-003', 'Azúcar Estándar 1kg', 'Abarrotes', 'pza', 26.9, 64, 25, '2026-12-31 11:22:14.265918+07'),
	('e90a5524-6a9a-42e3-abee-7b352971d629', 'ABA-ACE-004', 'Aceite Vegetal 900ml', 'Abarrotes', 'pza', 42.5, 33, 30, '2026-12-31 11:22:14.265918+07'),
	('08126043-7def-491d-a291-b35751f304a9', 'BEB-AGU-005', 'Agua Natural 1.5L', 'Bebidas', 'pza', 14.0, 240, 80, '2026-12-31 11:22:14.265918+07'),
	('6a5ab109-1de2-4d2f-8fa0-58ea0a78b873', 'BEB-REF-006', 'Refresco Cola 600ml', 'Bebidas', 'pza', 18.5, 9, 60, '2026-12-31 11:22:14.265918+07'),
	('2d00081f-e31c-482e-9ae6-4291e4c1c8c6', 'BEB-JUG-007', 'Jugo de Naranja 1L', 'Bebidas', 'pza', 24.9, 52, 20, '2026-12-31 11:22:14.265918+07'),
	('7095d7b4-b3ff-45f2-8e81-6548d2e803aa', 'LIM-CLO-008', 'Cloro Multiusos 1L', 'Limpieza', 'pza', 21.0, 26, 24, '2026-12-31 11:22:14.265918+07'),
	('d837dc94-cf41-47ae-927a-1aa81874022e', 'LIM-DET-009', 'Detergente en Polvo 1kg', 'Limpieza', 'pza', 38.9, 71, 25, '2026-12-31 11:22:14.265918+07'),
	('3abf6390-add3-4bb3-8568-43abb363b056', 'FER-CLA-010', 'Clavo de Acero 2"', 'Ferretería', 'kg', 45.0, 4, 15, '2026-12-31 11:22:14.265918+07'),
	('65008c64-b6b2-4c44-b45b-8f696ebc2177', 'FER-CIN-011', 'Cinta de Aislar 18m', 'Ferretería', 'pza', 16.5, 88, 30, '2026-12-31 11:22:14.265918+07'),
	('d1940c03-8754-4c6a-bb0f-a308f1d6c490', 'OTR-FOC-012', 'Foco LED 9W', 'Otros', 'pza', 32.0, 12, 20, '2026-12-31 11:22:14.265918+07');



INSERT INTO public.movements VALUES
	('fa7a19ea-beda-4be7-8a5e-28fd7acbf0a4', 'fb3d518d-a67b-4d2d-852b-e3a29db280cf', 'in', 50, 'Recepción de proveedor', '2026-12-30 09:22:14.266302+07'),
	('5c36617d-ced1-4c23-a03e-cb8cf35fbfd6', 'c51b0d50-7d63-466b-9918-937b69dea98a', 'out', 12, 'Venta mayoreo', '2026-12-31 10:12:14.266302+07'),
	('59962cd1-46af-4928-9fab-9802d0ba213e', '618230e2-48e5-4494-9ac5-5a7565009148', 'out', 10, 'Venta mostrador', '2026-12-31 11:14:14.266302+07'),
	('9ccd6f4f-aa2a-41a4-840b-083f0d11ae12', '08126043-7def-491d-a291-b35751f304a9', 'in', 120, 'Pedido semanal', '2026-12-31 05:22:14.266302+07'),
	('3fafd006-59ed-4353-9db3-4e4f0985134c', '6a5ab109-1de2-4d2f-8fa0-58ea0a78b873', 'out', 36, 'Venta mostrador', '2026-12-30 15:22:14.266302+07'),
	('fc8579c1-53c1-4bab-9e37-9462aca27c27', 'd837dc94-cf41-47ae-927a-1aa81874022e', 'in', 24, 'Reabasto', '2026-12-31 10:37:14.266302+07'),
	('bf692c5e-eb10-4a68-9665-b9be6567b70e', '3abf6390-add3-4bb3-8568-43abb363b056', 'out', 8, 'Salida a obra', '2026-12-31 09:52:14.266302+07'),
	('af74ede8-4bef-4002-893a-c4d77fc94bf8', 'd1940c03-8754-4c6a-bb0f-a308f1d6c490', 'out', 6, 'Venta mostrador', '2026-12-31 11:02:14.266302+07');













