-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE admin_audit_log, announcements, auth.identities, auth.users, author_analytics_events, author_claims, blog_posts, bookmarks, categories, collections, feedback, forum_replies, forum_threads, github_stats, inventory_items, maintainer_flags, newsletter_subscribers, playlist_items, playlists, profiles, realtime.messages, reblogs, reviews, storage.buckets, storage.objects, suggestions, tool_categories, tool_collections, tool_faqs, tool_media, tool_resources, tool_updates, tools, trending_posts CASCADE;

















INSERT INTO public.announcements VALUES
	('c4f8a61f-475f-4591-8781-697015afae24', '2OOls.dev is open for submissions', '/suggest', 'Submit a tool', true, '2026-12-31 11:22:44.151311+07', '2026-12-31 11:22:44.151311+07');



INSERT INTO public.tools VALUES
	('a5054f1a-3769-4bb8-94df-8c72bc376481', 'test-tool', 'Test Tool', 'The ultimate dummy tool for UI testing', 'This is a massive description simulating a long markdown body. It helps test layout constraints and typography settings.', 'Docker\nPython 3.10', NULL, 'https://2ools.dev', '2ools-dev', 'platform', 'published', NULL, false, '2026-12-31 11:22:44.172083+07', '2026-12-31 11:22:44.172083+07', false, NULL, NULL);















INSERT INTO public.categories VALUES
	('0d6fb39f-43a9-41b2-951e-a98d09d578a0', 'reconnaissance', 'Reconnaissance', NULL),
	('7c0205ec-78fd-4419-a263-db6919fd81e7', 'osint', 'OSINT', NULL),
	('67a5d40f-9b23-49a3-87f6-5e1548c3ff56', 'vulnerability-scanning', 'Vulnerability Scanning', NULL),
	('b3ca5281-b62c-4432-b607-9fac5bd3bfa4', 'exploitation-frameworks', 'Exploitation Frameworks', NULL),
	('1cd5ca29-8d05-4811-973e-3e0dac4e7073', 'web-app-security', 'Web App Security', NULL),
	('c6d70dab-bb6d-4b09-b5c8-8c0962a76d86', 'network-security', 'Network Security', NULL),
	('5aaa8418-6a6c-4805-8cee-77cfd36f6129', 'forensics-dfir', 'Forensics & DFIR', NULL),
	('51908ebb-6361-4af0-8fb6-3bdcb64cb05d', 'malware-analysis', 'Malware Analysis', NULL),
	('90c53464-e9c8-4699-9b10-92d7bb46db0a', 'cloud-security', 'Cloud Security', NULL),
	('5602510b-fe0e-43d3-a3af-37ccf9a6c2b1', 'password-credential-tools', 'Password/Credential Tools', NULL),
	('1b779ae6-94a3-4bda-bc32-cc109db6629e', 'red-team', 'Red Team', NULL),
	('3c12689e-d523-48eb-8dac-2727b5d8aae2', 'blue-team-soc', 'Blue Team/SOC', NULL),
	('155919ea-7e73-4e25-9e21-e56e071ec599', 'threat-intelligence', 'Threat Intelligence', NULL);















INSERT INTO public.github_stats VALUES
	('a5054f1a-3769-4bb8-94df-8c72bc376481', 1234, 56, 0, 0, '2026-12-29 11:22:44.172083+07', '2026-12-17 11:22:44.172083+07', '2026-12-31 09:22:44.172083+07');


























































