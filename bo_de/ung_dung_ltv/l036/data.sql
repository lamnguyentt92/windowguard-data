-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE appointments, auth.identities, auth.users, business_members, businesses, hms_members, hms_workspaces, leads, platform_admins, realtime.messages, sales, sheet_sync_jobs, storage.buckets, storage.objects, whatsapp_connections, whatsapp_messages CASCADE;











INSERT INTO public.businesses VALUES
	('11111111-1111-4111-8111-111111111111', 'Northstar Studio', 'America/New_York', 'GHS', '2026-12-31 11:22:11.691895+07', 'leadsync', NULL, NULL),
	('22222222-2222-4222-8222-222222222222', 'Fieldwork Co.', 'Europe/London', 'GHS', '2026-12-31 11:22:11.691895+07', 'leadsync', NULL, NULL),
	('33333333-3333-4333-8333-333333333333', 'Harbor Clinic', 'Africa/Accra', 'GHS', '2026-12-31 11:22:11.691895+07', 'hms', NULL, NULL);












INSERT INTO public.hms_workspaces VALUES
	('44444444-4444-4444-8444-444444444444', '33333333-3333-4333-8333-333333333333', '{"name": "Harbor Clinic", "audit": [], "staff": [], "visits": [], "charges": [], "version": 1, "insurers": [], "patients": [], "companies": [], "folderFee": 0, "appointments": []}', 0, '2026-12-31 11:22:11.692198+07');






























SELECT pg_catalog.setval('public.sheet_sync_jobs_id_seq', 1, false);




