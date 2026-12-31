-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, realtime.messages, sc_comments, storage.buckets, storage.objects CASCADE;





INSERT INTO auth.identities VALUES
	('b37c8f70-e6d1-4be4-988e-7f70801d26fe', '5ae7a8ed-9636-4abe-a25e-ac795e070285', '5ae7a8ed-9636-4abe-a25e-ac795e070285', '{"sub": "5ae7a8ed-9636-4abe-a25e-ac795e070285", "email": "test@test.test", "email_verified": false, "phone_verified": false}', 'email', '2023-12-15 07:09:04.566504+07', '2023-12-15 07:09:04.566538+07', '2023-12-15 07:09:04.566538+07', NULL);



INSERT INTO auth.users VALUES
	('5ae7a8ed-9636-4abe-a25e-ac795e070285', 'test@test.test', '{"name": "Test Name"}', '{"provider": "email", "providers": ["email"]}', '2023-12-15 07:09:04.563458+07', '2023-12-15 07:09:04.571233+07', NULL, '2023-12-15 07:09:04.571078+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$a4iJeerLoDRDFi4ZfAVJ3uP1xYJG8ZMiQMVXl4CiXfXWJiWSvKjpu', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', 0, NULL, '', NULL, false, NULL);



INSERT INTO public.sc_comments VALUES
	('00000001-0000-0000-0000-000000000001', '2026-12-31 11:22:11.468691+07', 'Single Topic', 'This is the main root comment for the Single Topic.', '5ae7a8ed-9636-4abe-a25e-ac795e070285', NULL),
	('00000001-0000-0000-0000-000000000003', '2026-12-31 11:22:11.468691+07', 'Single Topic', 'another another comment', '5ae7a8ed-9636-4abe-a25e-ac795e070285', NULL),
	('00000001-0000-0000-0000-000000000002', '2026-12-31 11:22:11.468691+07', 'Single Topic', 'another comment', '5ae7a8ed-9636-4abe-a25e-ac795e070285', NULL),
	('00000002-0000-0000-0000-000000000001', '2026-12-31 11:22:11.469071+07', 'Single Topic', 'This is the first nested comment under the main root comment.', '5ae7a8ed-9636-4abe-a25e-ac795e070285', '00000001-0000-0000-0000-000000000001'),
	('00000002-0000-0000-0000-000000000002', '2026-12-31 11:22:11.469071+07', 'Single Topic', 'This is the second nested comment under the main root comment.', '5ae7a8ed-9636-4abe-a25e-ac795e070285', '00000001-0000-0000-0000-000000000001'),
	('00000003-0000-0000-0000-000000000001', '2026-12-31 11:22:11.469252+07', 'Single Topic', 'This is a second-level nested comment under the first nested comment.', '5ae7a8ed-9636-4abe-a25e-ac795e070285', '00000002-0000-0000-0000-000000000001');













