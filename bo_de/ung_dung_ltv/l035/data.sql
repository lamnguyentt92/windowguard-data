-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE app_settings, auth.identities, auth.users, print_job_events, print_jobs, printer_settings, profiles, realtime.messages, scan_jobs, sso_connection, storage.buckets, storage.objects CASCADE;





INSERT INTO auth.identities VALUES
	('b0c6ad2f-8848-4d09-86c2-feb96ca7f342', '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '{"sub": "11111111-1111-1111-1111-111111111111", "email": "authorized@printhub.local", "email_verified": true}', 'email', '2026-12-31 11:22:46.182941+07', '2026-12-31 11:22:46.182941+07', '2026-12-31 11:22:46.182941+07', NULL),
	('e058da3f-54fa-4a3b-873d-665cab07002e', '22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '{"sub": "22222222-2222-2222-2222-222222222222", "email": "denied@printhub.local", "email_verified": true}', 'email', '2026-12-31 11:22:46.182941+07', '2026-12-31 11:22:46.182941+07', '2026-12-31 11:22:46.182941+07', NULL);



INSERT INTO auth.users VALUES
	('11111111-1111-1111-1111-111111111111', 'authorized@printhub.local', '{"full_name": "Ava Authorized", "is_print_auditor": true, "has_printer_app_access": true}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:46.172512+07', '2026-12-31 11:22:46.172512+07', NULL, '2026-12-31 11:22:46.172512+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$T/r4w1ZHe5zsiQcwb7P7POH1WhJ6hvs3P1yIjf4ECSB5ZIRM5K7dW', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('22222222-2222-2222-2222-222222222222', 'denied@printhub.local', '{"full_name": "Dan Denied", "has_printer_app_access": false}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:46.176432+07', '2026-12-31 11:22:46.176432+07', NULL, '2026-12-31 11:22:46.176432+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$FmlAtF6hKwka.bv13jAIceVBw0hjWaeJQLbwDa7XL4pLj9PxUGNH2', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);



INSERT INTO public.app_settings VALUES
	(true, 'Network Print Hub', 'Acme Internal', 'https://identity.internal.example.com', NULL, true, 90, 25, true, '2026-12-31 11:22:46.183286+07', NULL);












INSERT INTO public.profiles VALUES
	('11111111-1111-1111-1111-111111111111', 'authorized@printhub.local', 'Ava Authorized', NULL, true, true, '2026-12-31 11:22:46.172512+07', '2026-12-31 11:22:46.172512+07'),
	('22222222-2222-2222-2222-222222222222', 'denied@printhub.local', 'Dan Denied', NULL, false, false, '2026-12-31 11:22:46.176432+07', '2026-12-31 11:22:46.176432+07');












INSERT INTO storage.buckets VALUES
	('print-files', 'print-files', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('scanned-files', 'scanned-files', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







