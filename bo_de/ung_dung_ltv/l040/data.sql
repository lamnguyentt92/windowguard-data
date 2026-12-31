-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE absences, attendance, audit_log, auth.identities, auth.users, branch_calendar_days, branches, disputes, employees, hr_branch_assignments, leave_requests, notifications, private.rate_limit, realtime.messages, storage.buckets, storage.objects CASCADE;














INSERT INTO public.branches VALUES
	('9cb59dfb-d9e1-4ecd-96ce-f925bd75f36b', 'Model Town Branch', 30.241748, 71.502687, 100, '9f87470d8bd20a73ab5140fbe4a4169f8a7619e47fd6564a5f223284718d3369', 1, '2026-12-31 11:21:48.630567+07', '{0}', NULL, NULL, NULL),
	('a8259ee5-ead6-4442-9b9b-c2e22a4d0623', 'Chase Up Branch', 30.229234, 71.478875, 100, 'de07ada3fd0a66c1a4bdf69745630c6d73adb865d1ab9b82cc5420775c4c8bf7', 1, '2026-12-31 11:21:48.630567+07', '{0}', NULL, NULL, NULL),
	('66fe7c13-3942-4d22-b439-fc96345badf5', 'DHA Main Branch', 30.291061, 71.510482, 100, '1349f9137826fbd323940d6f5b517073aace9af1c0bcf9543e0c6c7e757c5a56', 1, '2026-12-31 11:21:48.630567+07', '{0}', NULL, NULL, NULL);








































