-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE app_remote_config, auth.identities, auth.users, book_series, daily_seed_prompts, idea_web_entries, idea_web_entry_revisions, idea_web_links, migration_versions, novels, profiles, push_subscriptions, realtime.messages, sandbox_braindump_sessions, sandbox_conversations, sandbox_daily_seed, sandbox_expansion_sessions, sandbox_gamification_events, sandbox_list_items, sandbox_lists, sandbox_map_edges, sandbox_map_nodes, sandbox_maps, sandbox_prompt_events, storage.buckets, storage.objects, user_daily_quotes, user_migrations, user_odyssey_badges, user_odyssey_points, user_preferences, user_quote_fingerprints, user_stats_daily, weekly_digests, writing_sessions CASCADE;





INSERT INTO auth.identities VALUES
	('00000000-0000-0000-0000-000000000001', 'demo@odinpad.dev', '00000000-0000-0000-0000-000000000001', '{"sub": "00000000-0000-0000-0000-000000000001", "email": "demo@odinpad.dev"}', 'email', '2026-12-31 11:22:25.268629+07', '2026-12-31 11:22:25.268629+07', '2026-12-31 11:22:25.268629+07', NULL);



INSERT INTO auth.users VALUES
	('00000000-0000-0000-0000-000000000001', 'demo@odinpad.dev', '{"display_name": "Demo Writer"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:25.257622+07', '2026-12-31 11:22:25.257622+07', NULL, '2026-12-31 11:22:25.257622+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$6Q3MhzwuEhd8/6EE7wvqSelcu2QAxgozQWog12MiqzJhwVS42p6QK', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);



INSERT INTO public.app_remote_config VALUES
	('ai_groq_editorial', 'true', '2026-12-31 11:22:25.223585+07'),
	('ai_daily_quote_groq', 'true', '2026-12-31 11:22:25.223585+07'),
	('richer_book_creation', 'true', '2026-12-31 11:22:25.22447+07');
























INSERT INTO public.profiles VALUES
	('e2429fa8-0bf9-4b6d-947e-ec9f80cfc464', '00000000-0000-0000-0000-000000000001', 'demo', NULL, NULL, '2026-12-31 11:22:25.257622+07', '2026-12-31 11:22:25.257622+07');



















































INSERT INTO public.user_preferences VALUES
	('00000000-0000-0000-0000-000000000001', 'quiz', NULL, false, NULL, NULL, '{}', NULL, NULL, NULL, NULL, NULL, 'dark', 'Inter', 1, 1.75, false, 500, 3500, 25, false, true, 'weekly', false, false, false, false, NULL, NULL, '2026-12-31 11:22:25.257622+07', '2026-12-31 11:22:25.257622+07', '{}', false, false, false, NULL, true, true, true, false, NULL, '{}');


















INSERT INTO storage.buckets VALUES
	('novel-covers', 'novel-covers', NULL, true, false, 5242880, '{image/jpeg,image/png,image/webp,image/gif}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.migration_versions_id_seq', 1, false);




