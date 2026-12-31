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
	('5375afec-07f5-44bb-bff3-e8ea7c596ddb', 'ABA-ARZ-001', 'Arroz Súper Extra 1kg', 'Abarrotes', 'pza', 28.5, 120, 40, '2026-12-31 11:22:38.405772+07'),
	('0f30fe05-141f-4d47-aaf9-4fe6e2ab5338', 'ABA-FRJ-002', 'Frijol Negro 1kg', 'Abarrotes', 'pza', 34.0, 18, 30, '2026-12-31 11:22:38.405772+07'),
	('4fca3813-cc93-47ac-a5e0-24bcd1ea549c', 'ABA-AZU-003', 'Azúcar Estándar 1kg', 'Abarrotes', 'pza', 26.9, 64, 25, '2026-12-31 11:22:38.405772+07'),
	('f22ed031-f77b-43cf-83df-05b35ec17a23', 'ABA-ACE-004', 'Aceite Vegetal 900ml', 'Abarrotes', 'pza', 42.5, 33, 30, '2026-12-31 11:22:38.405772+07'),
	('eade5c0e-264e-42a9-9c55-b5b30938ea3c', 'BEB-AGU-005', 'Agua Natural 1.5L', 'Bebidas', 'pza', 14.0, 240, 80, '2026-12-31 11:22:38.405772+07'),
	('64717901-664b-4f5b-9ba2-127288be5cf4', 'BEB-REF-006', 'Refresco Cola 600ml', 'Bebidas', 'pza', 18.5, 9, 60, '2026-12-31 11:22:38.405772+07'),
	('7165596b-b54a-4a6e-a131-ea4c03dea939', 'BEB-JUG-007', 'Jugo de Naranja 1L', 'Bebidas', 'pza', 24.9, 52, 20, '2026-12-31 11:22:38.405772+07'),
	('d49d3813-c9f2-41be-80a2-5f00ab238bf5', 'LIM-CLO-008', 'Cloro Multiusos 1L', 'Limpieza', 'pza', 21.0, 26, 24, '2026-12-31 11:22:38.405772+07'),
	('fce5a6d1-1ae6-493f-8241-ddfedd516a00', 'LIM-DET-009', 'Detergente en Polvo 1kg', 'Limpieza', 'pza', 38.9, 71, 25, '2026-12-31 11:22:38.405772+07'),
	('d05c456a-395a-4016-a46a-b262338adea4', 'FER-CLA-010', 'Clavo de Acero 2"', 'Ferretería', 'kg', 45.0, 4, 15, '2026-12-31 11:22:38.405772+07'),
	('97375bb0-6da8-4f6a-8da0-d4845ea4217f', 'FER-CIN-011', 'Cinta de Aislar 18m', 'Ferretería', 'pza', 16.5, 88, 30, '2026-12-31 11:22:38.405772+07'),
	('a93502e2-951d-460a-bc70-5f32ad609ddd', 'OTR-FOC-012', 'Foco LED 9W', 'Otros', 'pza', 32.0, 12, 20, '2026-12-31 11:22:38.405772+07');



INSERT INTO public.movements VALUES
	('34c3d7b3-b6b5-4b34-b942-6abacbb7c56a', '5375afec-07f5-44bb-bff3-e8ea7c596ddb', 'in', 50, 'Recepción de proveedor', '2026-12-30 09:22:38.406174+07'),
	('b31000b9-17ba-47f8-8f10-258d33144ecf', '0f30fe05-141f-4d47-aaf9-4fe6e2ab5338', 'out', 12, 'Venta mayoreo', '2026-12-31 10:12:38.406174+07'),
	('15b74e79-515f-4030-8929-59d197a3e648', '4fca3813-cc93-47ac-a5e0-24bcd1ea549c', 'out', 10, 'Venta mostrador', '2026-12-31 11:14:38.406174+07'),
	('e9499c25-d85d-4f76-95a4-f04c97feb9bc', 'eade5c0e-264e-42a9-9c55-b5b30938ea3c', 'in', 120, 'Pedido semanal', '2026-12-31 05:22:38.406174+07'),
	('4f4037d4-f493-45b5-9cdb-07b43003ccf0', '64717901-664b-4f5b-9ba2-127288be5cf4', 'out', 36, 'Venta mostrador', '2026-12-30 15:22:38.406174+07'),
	('7aff4149-0fd8-4002-a241-28b8bfd0af1c', 'fce5a6d1-1ae6-493f-8241-ddfedd516a00', 'in', 24, 'Reabasto', '2026-12-31 10:37:38.406174+07'),
	('db07301f-0610-42bf-a821-08feea770518', 'd05c456a-395a-4016-a46a-b262338adea4', 'out', 8, 'Salida a obra', '2026-12-31 09:52:38.406174+07'),
	('c9321f4b-fc3c-4677-ad6c-c62732083596', 'a93502e2-951d-460a-bc70-5f32ad609ddd', 'out', 6, 'Venta mostrador', '2026-12-31 11:02:38.406174+07');













