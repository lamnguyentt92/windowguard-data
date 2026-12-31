-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE agent_events, appointments, auth.identities, auth.users, calls, function_calls, leads, realtime.messages, storage.buckets, storage.objects, tenants, transcripts CASCADE;











INSERT INTO public.tenants VALUES
	('cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Nestriq AI', 'elevenlabs', 'Real Estate', NULL, '2026-12-31 11:21:54.09672+07');



INSERT INTO public.calls VALUES
	('ae77320b-0313-488d-913a-48751057a64f', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'seed-call-1', 'John Carter', 182, 'completed', '2026-12-31 11:21:54.097504+07', '2026-12-31 11:21:54.097504+07'),
	('34a77dec-812b-4aff-92cb-cc3236cca30c', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'seed-call-2', 'Sarah Johnson', 240, 'completed', '2026-12-31 11:21:54.097504+07', '2026-12-31 11:21:54.097504+07');






INSERT INTO public.leads VALUES
	('82dc7ffc-afca-42f6-88ed-61959f8b6dce', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'John Carter', 'john.carter@example.com', '555-0101', 'Real Estate', 88, 'qualified', '2026-12-31 11:21:54.09672+07'),
	('0b09cac1-2a00-41ee-ba11-9b58d8f1947a', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Maria Lopez', 'maria.lopez@example.com', '555-0102', 'Real Estate', 72, 'new', '2026-12-31 11:21:54.09672+07'),
	('a28bbd3d-6b84-4eea-9797-a680faf02fcf', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'David Kim', 'david.kim@example.com', '555-0103', 'Real Estate', 65, 'qualifying', '2026-12-31 11:21:54.09672+07'),
	('97c3e15e-cfe6-444a-864e-d35fc226f040', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Sarah Johnson', 'sarah.johnson@example.com', '555-0104', 'Real Estate', 95, 'qualified', '2026-12-31 11:21:54.09672+07'),
	('d0df7286-89d4-4ece-b801-a9ddc44087cd', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Mike Brown', 'mike.brown@example.com', '555-0105', 'Real Estate', 40, 'new', '2026-12-31 11:21:54.09672+07'),
	('7fd68cf9-78e9-4c8f-a834-7b870475f8fd', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Emily Davis', 'emily.davis@example.com', '555-0106', 'Real Estate', 81, 'qualified', '2026-12-31 11:21:54.09672+07'),
	('9cfb4a32-75a4-417c-b1ae-645d562524e6', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Robert Wilson', 'robert.wilson@example.com', '555-0107', 'Real Estate', 55, 'qualifying', '2026-12-31 11:21:54.09672+07'),
	('c03e22a1-1219-4d17-a04b-5f5e19726523', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', 'nestriq', 'Linda Martinez', 'linda.martinez@example.com', '555-0108', 'Real Estate', 30, 'unqualified', '2026-12-31 11:21:54.09672+07');



INSERT INTO public.appointments VALUES
	('1b688555-ded0-4f99-9bf5-de77cf69fc73', 'cd66ef8d-6719-4a4e-b56a-1bed5658fc35', '97c3e15e-cfe6-444a-864e-d35fc226f040', '2027-01-03', '14:00', 'booked', '2026-12-31 11:21:54.097918+07');



















