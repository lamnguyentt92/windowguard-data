-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, batons, briefs, context_items, error_log, google_connections, icons, meetings, pomo_sessions, realtime.messages, storage.buckets, storage.objects CASCADE;














INSERT INTO public.meetings VALUES
	('a1b2c3d4-0000-0000-0000-000000000001', 'Q3 Roadmap Review', '2026-12-31 11:50:32.717343+07', 'Sarah K. (Product), John R. (Engineering), Mia T. (Design), Alex L. (Lead)', false, '2026-12-31 11:22:32.717343+07', NULL),
	('a1b2c3d4-0000-0000-0000-000000000002', 'Design System Sync', '2027-01-01 11:22:32.720164+07', 'Mia T. (Design), David C. (Frontend), Sarah K. (Product)', false, '2026-12-31 11:22:32.720164+07', NULL);






INSERT INTO public.context_items VALUES
	('6b8812da-2816-4f41-89a4-7446a8247820', 'a1b2c3d4-0000-0000-0000-000000000001', 'past_note', 'Sprint planning Sep 12: Auth service refactor deferred to Q4. API rate limiting assigned to John. Design system audit approved — Mia owns delivery by Sep 20.', 'Sarah K.', '2026-12-31 11:22:32.717839+07'),
	('94d2e47f-d489-4b4d-a06b-e262f68e4d7f', 'a1b2c3d4-0000-0000-0000-000000000001', 'open_task', 'API rate limiting endpoint implementation — in progress, 12 days open, overdue', 'John R.', '2026-12-31 11:22:32.717839+07'),
	('eb095db8-3321-49b6-9f6d-cb950bc1406a', 'a1b2c3d4-0000-0000-0000-000000000001', 'open_task', 'Design system component library — on track, due Sep 20', 'Mia T.', '2026-12-31 11:22:32.717839+07'),
	('da4113d4-fb24-45fd-b466-05e72e5552cb', 'a1b2c3d4-0000-0000-0000-000000000001', 'open_task', 'Finalize Q3 OKR documentation — blocked, waiting on stakeholder input', 'Sarah K.', '2026-12-31 11:22:32.717839+07'),
	('d419df72-7dc3-4baf-aaf3-812feb0144ab', 'a1b2c3d4-0000-0000-0000-000000000001', 'decision', 'Auth service refactor: deferred to Q4 (agreed Sep 12)', 'Alex L.', '2026-12-31 11:22:32.717839+07'),
	('18002d4e-dee1-4443-a0c9-ea812d322696', 'a1b2c3d4-0000-0000-0000-000000000001', 'discussion', 'Backend dependency questions for mobile redesign still unresolved — need a decision before next sprint Friday', 'Sarah K.', '2026-12-31 11:22:32.717839+07'),
	('1bc43aaf-b6e4-4682-9835-c8df986e5804', 'a1b2c3d4-0000-0000-0000-000000000002', 'past_note', 'Last sync Aug 28: agreed on token naming convention. Button variants still pending approval.', 'Mia T.', '2026-12-31 11:22:32.720304+07'),
	('05958c48-3057-4d7f-975f-591c486ec254', 'a1b2c3d4-0000-0000-0000-000000000002', 'open_task', 'Button and input component variants — design done, needs dev review', 'Mia T.', '2026-12-31 11:22:32.720304+07'),
	('aad18160-faf4-4a23-b3c2-1c5e9e754ec0', 'a1b2c3d4-0000-0000-0000-000000000002', 'discussion', 'David flagged that the current icon library (Heroicons) conflicts with existing Lucide usage — needs resolution', 'David C.', '2026-12-31 11:22:32.720304+07');


















INSERT INTO storage.buckets VALUES
	('icons', 'icons', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







