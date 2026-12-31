-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, enquiries, prescription_request_events, prescription_requests, product_categories, products, realtime.messages, signups, staff_members, storage.buckets, storage.objects CASCADE;











INSERT INTO public.product_categories OVERRIDING SYSTEM VALUE VALUES
	(1, 'pain-and-fever', 'Pain and fever', 10),
	(2, 'cough-cold-and-flu', 'Cough, cold and flu', 20),
	(3, 'stomach-and-digestion', 'Stomach and digestion', 30),
	(4, 'vitamins-and-supplements', 'Vitamins and supplements', 40),
	(5, 'mother-and-baby', 'Mother and baby', 50),
	(6, 'skin-and-personal-care', 'Skin and personal care', 60),
	(7, 'first-aid', 'First aid', 70),
	(8, 'health-devices', 'Health devices', 80);



INSERT INTO public.products VALUES
	('6a87bc63-4a64-400f-8a1c-2ae3eafad9ab', 'paracetamol-500mg', 'Paracetamol 500mg tablets', 1, 'For mild to moderate pain and fever. Ask a pharmacist about the right dose for children.', 'Pack of 16', NULL, false, true, true, NULL, '2026-12-31 11:22:35.236936+07', '2026-12-31 11:22:35.236936+07'),
	('b43989db-7493-4da3-84ce-29504c2bfbe7', 'oral-rehydration-salts', 'Oral rehydration salts', 3, 'Replaces fluids and salts lost through diarrhoea or vomiting.', 'Box of 10 sachets', NULL, false, true, true, NULL, '2026-12-31 11:22:35.236936+07', '2026-12-31 11:22:35.236936+07'),
	('19dab112-39f0-46fb-92d7-b93f660693b0', 'vitamin-c-1000mg', 'Vitamin C 1000mg', 4, 'Effervescent vitamin C tablets.', 'Tube of 20', NULL, false, true, true, NULL, '2026-12-31 11:22:35.236936+07', '2026-12-31 11:22:35.236936+07'),
	('791b79d6-7c4b-462f-a2b9-d2dafd57a3c4', 'digital-bp-monitor', 'Digital blood pressure monitor', 8, 'Upper-arm monitor for checking your blood pressure at home. We''ll show you how to use it.', NULL, NULL, false, false, true, NULL, '2026-12-31 11:22:35.236936+07', '2026-12-31 11:22:35.236936+07');





















INSERT INTO storage.buckets VALUES
	('product-images', 'product-images', NULL, true, false, 2097152, '{image/jpeg,image/png,image/webp}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('prescriptions', 'prescriptions', NULL, false, false, 10485760, '{image/jpeg,image/png,image/webp,image/heic,image/heif,application/pdf}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.prescription_request_events_id_seq', 1, false);



SELECT pg_catalog.setval('public.product_categories_id_seq', 8, true);




