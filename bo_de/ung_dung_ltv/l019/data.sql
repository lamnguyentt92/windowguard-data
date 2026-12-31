-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE applicants, auth.identities, auth.users, landlord_criteria, landlord_properties, landlords, notifications, realtime.messages, storage.buckets, storage.objects, tenant_issues, viewing_bookings, viewing_schedule CASCADE;





INSERT INTO auth.identities VALUES
	('8eee9eaa-ebfd-4786-94d3-fc277dc423a8', 'dev@fairkamer.test', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', '{"sub": "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11", "email": "dev@fairkamer.test"}', 'email', '2026-12-31 11:22:19.204985+07', '2026-12-31 11:22:19.204985+07', '2026-12-31 11:22:19.204985+07', NULL);



INSERT INTO auth.users VALUES
	('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'dev@fairkamer.test', '{"full_name": "Jan de Vries"}', NULL, '2026-12-31 11:22:19.204985+07', '2026-12-31 11:22:19.204985+07', NULL, '2026-12-31 11:22:19.204985+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$0.MfRHRStTkR.oZ1uH0Q1.rRHu5S7WUTbSb8j999HTAXQ3/jvpL3G', NULL, '', NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);



INSERT INTO public.landlords VALUES
	('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'Jan de Vries', 'dev@fairkamer.test', '+31 6 1234 5678', '2-5', '2026-12-31 11:22:19.204985+07', NULL);



INSERT INTO public.landlord_properties VALUES
	('b1000000-0000-0000-0000-000000000001', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'Laan van Meerdervoort 250', '2563 AH', 'Den Haag', 58, 1922, 'C', 1150, NULL, 'independent', 148, 1050, false, true, NULL, NULL, NULL, NULL, '2026-12-31 11:22:19.204985+07', 'seeking', '[]', 'Unfurnished', 3, '2026-05-01', '12 months', 'Vrije sector', '{}', NULL, NULL, NULL, NULL, NULL, NULL, '8dacb761-ec94-4880-8a3f-1ca43af83200', 'c33c2e81-9830-45b6-a58a-d045883e93fc', NULL),
	('b1000000-0000-0000-0000-000000000003', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'Nieuwe Schoolstraat 30', '2514 HZ', 'Den Haag', 45, 1905, 'D', 950, NULL, 'independent', 118, 900, false, false, NULL, NULL, NULL, NULL, '2026-12-31 11:22:19.204985+07', 'seeking', '[]', 'Unfurnished', 2, '2026-04-15', '6 months', 'Middenhuur', '{}', NULL, NULL, NULL, NULL, NULL, NULL, 'da65b72f-66d8-484c-961d-694422d0f7c6', '2ec5468c-22bd-4c60-874f-6f0e0aadd78d', NULL),
	('b1000000-0000-0000-0000-000000000002', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'Fahrenheitstraat 143', '2561 EN', 'Den Haag', 72, 1968, 'B', 1350, NULL, 'independent', 172, 1300, false, true, 'Lisa van den Berg', '2025-09-01', 1350, 2700, '2026-12-31 11:22:19.204985+07', 'rented', '[]', 'Gestoffeerd (semi)', 4, NULL, '12 months', 'Vrije sector', '{}', NULL, '+31 6 8765 4321', 'lisa.vandenberg@gmail.com', NULL, NULL, NULL, '18f71147-25d6-4b96-a298-628ff46d42c1', '4c2477ed-54fe-4c72-9e1f-ef5fbca6a59a', NULL);



INSERT INTO public.applicants VALUES
	('e3b9a599-da80-40c1-89b3-04faa5bbe506', 'b1000000-0000-0000-0000-000000000001', 'tg_101', 'Daan Hartman', NULL, NULL, NULL, NULL, NULL, 4200, false, NULL, '{"pets": "None", "smoking": "No", "income_range": "3500-5000"}', NULL, NULL, 8.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'Next month', 'Employed', '12 months', 'Clean', true, NULL, NULL, NULL, NULL, 'Strong match', false, NULL, 100001, NULL, 'nl', 0, 0, NULL, '218058c8-8b82-4bcf-aa84-4f396e304e29', '{}', NULL, NULL, NULL, NULL),
	('7e8df0bb-5708-4bf6-afa9-01ebf511044e', 'b1000000-0000-0000-0000-000000000001', 'tg_102', 'Emma Visser', NULL, NULL, NULL, NULL, NULL, 3800, false, NULL, '{"pets": "Cat", "smoking": "No", "income_range": "3500-5000"}', NULL, NULL, 6.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'ASAP', 'ZZP', 'As long as possible', 'Clean', true, NULL, NULL, NULL, NULL, 'Good match', false, NULL, 100002, NULL, 'nl', 0, 0, NULL, '07d816e1-7307-48ba-944d-000decab377c', '{}', NULL, NULL, NULL, NULL),
	('7790f0fc-a62f-41c5-bb92-9d6db625ecc2', 'b1000000-0000-0000-0000-000000000001', 'tg_103', 'Pieter van Dijk', NULL, NULL, NULL, NULL, NULL, 2800, false, NULL, '{"pets": "None", "smoking": "No", "income_range": "2500-3500"}', NULL, NULL, 4.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', '2', 'Next month', 'Employed', '12 months', 'Clean', true, NULL, NULL, NULL, NULL, 'Moderate match', false, NULL, 100003, NULL, 'nl', 0, 0, NULL, 'd40ec398-226a-4d03-b0cd-4c0b59998a52', '{}', NULL, NULL, NULL, NULL),
	('1f5e5f98-0668-4cc9-bacf-765fd9cc5fe5', 'b1000000-0000-0000-0000-000000000002', 'tg_201', 'Noor Bakker', NULL, NULL, NULL, NULL, NULL, 5200, false, NULL, '{"pets": "None", "smoking": "No", "income_range": "5000+"}', NULL, NULL, 9.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', '2', 'ASAP', 'Employed', '24 months', 'Clean', true, NULL, NULL, NULL, NULL, 'Strong match', false, NULL, 200001, NULL, 'nl', 0, 0, NULL, '19cb1391-2ea3-4dc6-974c-e7b8d11b1509', '{}', NULL, NULL, NULL, NULL),
	('3ec73c5f-237d-4623-8bfc-3955950e7e23', 'b1000000-0000-0000-0000-000000000002', 'tg_202', 'Thomas de Jong', NULL, NULL, NULL, NULL, NULL, 4800, false, NULL, '{"pets": "Dog", "smoking": "Outside only", "income_range": "3500-5000"}', NULL, NULL, 7.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'Next month', 'Employed', 'As long as possible', 'Clean', true, NULL, NULL, NULL, NULL, 'Good match', false, NULL, 200002, NULL, 'en', 0, 0, NULL, '97d30ead-a89a-4109-9fd4-6e8a0f32d716', '{}', NULL, NULL, NULL, NULL),
	('5a4c8076-5c0d-4079-a99a-409e3ecc452c', 'b1000000-0000-0000-0000-000000000002', 'tg_203', 'Sarah Willems', NULL, NULL, NULL, NULL, NULL, 1200, false, NULL, '{"pets": "None", "smoking": "Yes", "income_range": "<1500"}', NULL, NULL, 0.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'ASAP', 'Benefits', '12 months', 'Has issues to explain', true, NULL, NULL, NULL, NULL, 'Disqualified', true, NULL, 200003, NULL, 'nl', 0, 0, NULL, '43b012e3-4db3-4acc-b608-0e3d55b4316e', '{}', NULL, NULL, NULL, NULL),
	('5799dc8a-88df-41c2-9188-873d5e82e07d', 'b1000000-0000-0000-0000-000000000003', 'tg_301', 'Sanne Smit', NULL, NULL, NULL, NULL, NULL, 1100, false, NULL, '{"pets": "None", "smoking": "No", "income_range": "<1500"}', NULL, NULL, 5.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'Next month', 'Student', '12 months', 'Clean', true, NULL, NULL, NULL, NULL, 'Moderate match', false, NULL, 300001, NULL, 'nl', 0, 0, NULL, 'd58a8f2c-beb9-4014-bfe2-7b854bb7015f', '{}', NULL, NULL, NULL, NULL),
	('a8035bc7-456b-47e0-a527-cc505a590759', 'b1000000-0000-0000-0000-000000000003', 'tg_302', 'Mohamed El Amine', NULL, NULL, NULL, NULL, NULL, 3100, false, NULL, '{"pets": "None", "smoking": "No", "income_range": "2500-3500"}', NULL, NULL, 8.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'ASAP', 'Employed', '12 months', 'Clean', true, NULL, NULL, NULL, NULL, 'Strong match', false, NULL, 300002, NULL, 'en', 0, 0, NULL, 'eb58424f-04a8-4a34-9fb6-0510b7a9773c', '{}', NULL, NULL, NULL, NULL),
	('344ed4f6-8416-4ac0-870a-453dd36405c3', 'b1000000-0000-0000-0000-000000000003', 'tg_303', 'Julia Koopman', NULL, NULL, NULL, NULL, NULL, 2900, false, NULL, '{"pets": "Cat", "smoking": "No", "income_range": "2500-3500"}', NULL, NULL, 6.0, NULL, NULL, 'completed', '2026-12-31 11:22:19.204985+07', 'Just me', 'Flexible', 'Employed', '6 months', 'Clean', true, NULL, NULL, NULL, NULL, 'Good match', false, NULL, 300003, NULL, 'nl', 0, 0, NULL, '5b5fc1e5-58fe-410a-9469-0874dec9462e', '{}', NULL, NULL, NULL, NULL);



INSERT INTO public.landlord_criteria VALUES
	('54df69e2-1eff-47e0-9dbd-43d4347a640a', 'b1000000-0000-0000-0000-000000000001', NULL, NULL, NULL, NULL, NULL, 3.0, NULL, 'No', 'No', 2, '["Working professional", "ZZP"]', true, 3450),
	('31d7090f-00e9-4eac-be60-dbf3c46f4f3b', 'b1000000-0000-0000-0000-000000000002', NULL, NULL, NULL, NULL, NULL, 3.0, NULL, 'Outside only', 'Negotiable', 3, '["Working professional", "Family", "ZZP"]', false, 4050),
	('5e36ac15-bd43-4e70-b4c7-fdbcaf76d4d5', 'b1000000-0000-0000-0000-000000000003', NULL, NULL, NULL, NULL, NULL, 3.0, NULL, 'No', 'No', 1, '["Working professional", "Student"]', false, 2850);


















INSERT INTO storage.buckets VALUES
	('id-documents', 'id-documents', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('property-docs', 'property-docs', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







