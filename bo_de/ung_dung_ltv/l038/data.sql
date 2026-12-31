-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, email_tasks, employee_connectors, employees, events, knowledge_docs, manager_phone_numbers, memberships, org_connectors, organizations, rate_limits, realtime.messages, storage.buckets, storage.objects, users, webhook_events CASCADE;











INSERT INTO public.organizations VALUES
	('00000000-0000-0000-0000-000000000001', 'Acme Inc (demo)', 'free', '2026-12-31 11:22:19.651636+07');



INSERT INTO public.employees VALUES
	('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000001', 'Ava Chen', NULL, NULL, '{"name": "Ava Chen", "role": "Operations Lead", "avatar": "A calm, precise operations lead.", "manager": {"id": ""}, "persona": "Operations lead who keeps the team unblocked.", "slack_handle": "@ava", "email_address": "ava@demo.ate.ai", "scope_of_work": "Own inbound support triage and daily standup summaries.", "operating_rules": ["Never share customer PII externally"], "daily_responsibilities": ["Triage the shared inbox", "Post a standup summary", "Weekly metrics digest"]}', '2026-12-28 11:22:19.652131+07', '2026-12-31 11:22:19.652131+07', '2026-12-28 11:22:19.652131+07'),
	('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-000000000001', 'Rex Support', NULL, NULL, '{"name": "Rex Support", "role": "Support Representative", "avatar": "An eager frontline support rep.", "manager": {"id": ""}, "persona": "Frontline support agent, fast and friendly.", "slack_handle": "@rex", "email_address": "rex@demo.ate.ai", "scope_of_work": "Answer tier-1 support questions over email and Slack.", "operating_rules": ["Escalate refunds to Ava"], "daily_responsibilities": ["Answer support email", "Respond to Slack mentions"]}', '2026-12-29 11:22:19.652594+07', '2026-12-31 11:22:19.652594+07', '2026-12-29 11:22:19.652594+07');






INSERT INTO public.employee_connectors VALUES
	('b0842a82-db10-4484-ba59-2d4d3d8b152c', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'agentmail', 'ava@demo.ate.ai', NULL, '{}', 'active', '2026-12-31 11:22:19.652939+07'),
	('d355439d-4062-4599-8125-22acaf92981b', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a2', 'agentmail', 'rex@demo.ate.ai', NULL, '{}', 'active', '2026-12-31 11:22:19.652939+07');



INSERT INTO public.events VALUES
	('ea35d327-1156-49ac-98c9-dc9f8a9830e9', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a2', 'slack', 'message', '{"text": "Where is my order #1024?", "direction": "inbound"}', '2026-12-31 09:22:19.653304+07'),
	('8dd6b48e-c401-48d1-957d-2ad527bf8932', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a2', 'slack', 'message', '{"text": "Order #1024 shipped today; tracking is on the way.", "direction": "outbound"}', '2026-12-31 09:22:49.653304+07'),
	('f9a79b97-e1aa-41a4-8fd3-d669b12db4f3', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'email', 'message', '{"text": "Posted the daily standup summary.", "direction": "outbound"}', '2026-12-31 10:22:19.653304+07');















INSERT INTO public.org_connectors VALUES
	('8bc65dd0-2e1a-4f63-810e-867c6b6c1621', '00000000-0000-0000-0000-000000000001', 'agentmail', NULL, '{}', 'active', '2026-12-31 11:22:19.651636+07'),
	('d833de55-2965-4f12-899e-748ad0d2f185', '00000000-0000-0000-0000-000000000001', 'vapi', NULL, '{}', 'active', '2026-12-31 11:22:19.651636+07'),
	('60ff2f04-89d9-4f3f-9a32-05e9e3437103', '00000000-0000-0000-0000-000000000001', 'vapi_phone', NULL, '{}', 'active', '2026-12-31 11:22:19.651636+07'),
	('ee72370f-0888-4419-81ad-1d15222b80f1', '00000000-0000-0000-0000-000000000001', 'composio:all', NULL, '{}', 'active', '2026-12-31 11:22:19.651636+07'),
	('efa20ac5-042d-40cc-af35-3c09e198b704', '00000000-0000-0000-0000-000000000001', 'slack', NULL, '{}', 'active', '2026-12-31 11:22:19.652787+07');



















