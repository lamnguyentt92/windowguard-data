-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE a2p_registrations, activity_log, admin_audit_log, affiliate_disclosure_templates, affiliate_networks, affiliate_offers, appointment_questions, appointment_reminders, appointments, article_authors, article_categories, article_revisions, auth.identities, auth.users, auth_events, blog_articles, calendar_availability, calendar_blocks, calendars, campaign_stats, canned_responses, channels, client_subscriptions, companies, consent_records, contact_custom_values, contact_duplicates, contact_imports, contact_notes, contact_tags, contact_tasks, contacts, content_batch_jobs, content_queue, content_schedules, content_scores, content_templates, conversations, credit_wallets, custom_fields, deal_files, deal_notes, deal_value_history, deals, email_campaigns, email_templates, feature_flag_overrides, feature_flags, form_submissions, form_views, forms, funnel_access, funnel_ai_generation_log, funnel_blueprints, funnel_job_runs, funnel_splits, funnel_steps, funnel_visits, funnels, gdpr_requests, generation_jobs, impersonation_sessions, integrations, invoice_counters, invoice_payments, invoices, jobs, keyword_lists, keyword_rankings, keywords, media_assets, media_folders, memberships, messages, notification_prefs, notifications, page_versions, pages, pipeline_stages, pipeline_targets, pipelines, plans, profiles, realtime.messages, rebilling_rules, roles, send_events, sender_identities, seo_audit_issues, seo_audits, seo_keyword_cache, sequence_enrollments, sequence_steps, sequences, site_brand_voice, site_domains, site_publish_log, site_templates, sites, smart_lists, storage.buckets, storage.objects, stripe_events, subscriptions_platform, suppressions, tags, tax_rates, tracked_keywords, usage_events, usage_meters, visitor_sessions, workflow_execution_steps, workflow_executions, workflow_templates, workflow_versions, workflows, workspace_invitations, workspaces CASCADE;








INSERT INTO auth.users VALUES
	('11111111-1111-1111-1111-111111111111', 'owner.a@aimindshare.test', '{"name": "Owner A"}', NULL, '2026-12-31 11:21:57.207908+07', '2026-12-31 11:21:57.207908+07', NULL, NULL, NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$Fr2XLKB1DApbX7BnO0h1we9ncz815geVtZvtncD1rMwmGGeHIgNn2', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('22222222-2222-2222-2222-222222222222', 'staff.a@aimindshare.test', '{"name": "Staff A"}', NULL, '2026-12-31 11:21:57.207908+07', '2026-12-31 11:21:57.207908+07', NULL, NULL, NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$/fuY1QknBl5xNn//v5Ehbe2lcCXlVcs9r/A5O0ZUjmGSMvl5MLT5m', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('33333333-3333-3333-3333-333333333333', 'owner.b@aimindshare.test', '{"name": "Owner B"}', NULL, '2026-12-31 11:21:57.207908+07', '2026-12-31 11:21:57.207908+07', NULL, NULL, NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$7LAmpK9O05CO48tM4jMGpuV09ahH4vwWbK.yG908hqf81v0vq8GYG', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('44444444-4444-4444-4444-444444444444', 'staff.b@aimindshare.test', '{"name": "Staff B"}', NULL, '2026-12-31 11:21:57.207908+07', '2026-12-31 11:21:57.207908+07', NULL, NULL, NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$zLaUlpiENOHtSP6vhSTOKepWPt//vsAMTB.s9/eC.kKJFZja9DVnS', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);



INSERT INTO public.workspaces VALUES
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', NULL, 'Acme Agency', 'acme', 'agency', NULL, '{}', '2026-12-31 11:21:57.222411+07', NULL, NULL, 'Marketing', 'America/Toronto', 'USD', 'en', 'active', '{}', NULL, 'active'),
	('cccccccc-cccc-cccc-cccc-cccccccccccc', '11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Acme Dental', 'acme-dental', 'free', NULL, '{}', '2026-12-31 11:21:57.222411+07', NULL, NULL, 'Dental', 'America/Toronto', 'USD', 'en', 'active', '{}', NULL, 'active'),
	('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '33333333-3333-3333-3333-333333333333', NULL, 'Beacon Media', 'beacon', 'pro', NULL, '{}', '2026-12-31 11:21:57.222411+07', NULL, NULL, NULL, 'America/Toronto', 'USD', 'en', 'active', '{}', NULL, 'active'),
	('dddddddd-dddd-dddd-dddd-dddddddddddd', '11111111-1111-1111-1111-111111111111', NULL, 'AiMindShare Content Network', 'content-network', 'agency', NULL, '{}', '2026-12-31 11:21:57.270822+07', NULL, NULL, 'Content', 'America/Toronto', 'USD', 'en', 'active', '{}', NULL, 'active');






INSERT INTO public.companies VALUES
	('c9000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Harbor Law', 'harborlaw.test', 'Legal', '11-50', '{}', '2026-12-31 11:21:57.231689+07', NULL, NULL),
	('c9000000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Cedar Dental Group', 'cedardental.test', 'Healthcare', '51-200', '{}', '2026-12-31 11:21:57.231689+07', NULL, NULL),
	('c9000000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Noor Interiors', 'noorinteriors.test', 'Design', '1-10', '{}', '2026-12-31 11:21:57.231689+07', NULL, NULL);



INSERT INTO public.contacts VALUES
	('c9300000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9000000-0000-0000-0000-000000000001', 'Marcus', 'Reed', 'marcus@harborlaw.test', '(415) 555-0142', 'form', NULL, NULL, NULL, 82, '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.233275+07', NULL, NULL),
	('c9300000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9000000-0000-0000-0000-000000000002', 'Yusuf', 'Karim', 'yusuf.karim@cedardental.test', '(628) 555-0199', 'referral', NULL, NULL, NULL, 67, '22222222-2222-2222-2222-222222222222', '2026-12-31 11:21:57.233275+07', NULL, NULL),
	('c9300000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9000000-0000-0000-0000-000000000003', 'Aisha', 'Rahman', 'aisha@noorinteriors.test', '(917) 555-0176', 'organic', NULL, NULL, NULL, 44, NULL, '2026-12-31 11:21:57.233275+07', NULL, NULL),
	('c9300000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'Omar', 'Farouk', 'omar.farouk@gmail.test', '(212) 555-0128', 'import', NULL, NULL, NULL, 23, NULL, '2026-12-31 11:21:57.233275+07', NULL, NULL),
	('c9300000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9000000-0000-0000-0000-000000000002', 'Layla', 'Haddad', 'layla@cedardental.test', '(628) 555-0200', 'referral', NULL, NULL, NULL, 58, '22222222-2222-2222-2222-222222222222', '2026-12-31 11:21:57.233275+07', NULL, NULL),
	('c9300000-0000-0000-0000-000000000006', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9000000-0000-0000-0000-000000000001', 'Marcus', 'Reed', 'MARCUS@harborlaw.test', '415-555-0142', 'manual', NULL, NULL, NULL, 0, NULL, '2026-12-31 11:21:57.233275+07', NULL, NULL);



INSERT INTO public.activity_log VALUES
	('f2df2346-2778-43cd-8924-719cc9f55d00', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'form', 'Submitted the Book a consult form', '{}', NULL, '2026-12-31 08:21:57.238199+07'),
	('9629eeaf-4c9f-44f3-a73b-ff341e590735', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'email', 'Sent welcome email', '{}', '11111111-1111-1111-1111-111111111111', '2026-12-31 09:21:57.238199+07'),
	('f97a8ce5-f1af-498a-a058-6c4242969f94', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'note', 'Added a note', '{}', '11111111-1111-1111-1111-111111111111', '2026-12-31 09:51:57.238199+07'),
	('9f0e9a10-8236-41fd-8777-34340ae906b1', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'call', 'Logged a 12-min discovery call', '{}', '22222222-2222-2222-2222-222222222222', '2026-12-30 11:21:57.238199+07'),
	('d3d894d2-b374-4a2e-b6c7-440b641b7932', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'sms', 'Salaam! Is the Ramadan brand refresh package still available?', '{"channel": "sms", "direction": "inbound", "message_id": "544d0c14-cad8-411a-b89e-83b02b69bce6", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000001"}', NULL, '2026-12-31 11:21:57.240961+07'),
	('de65ef16-6d75-44a7-9757-742f27e8b29a', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'sms', 'Wa alaikum assalam Marcus! Yes it is — I''d love to walk you through it. Are you free for a quick call this week?', '{"channel": "sms", "direction": "outbound", "message_id": "2c698bef-1079-4dd7-9f28-c408ac8802a4", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000001"}', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.240961+07'),
	('20f9c03a-1c45-4c67-b5e8-bed4022fb81d', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'sms', 'That would be great. Thursday works for me.', '{"channel": "sms", "direction": "inbound", "message_id": "28c264f3-d973-42b3-8081-2472014a960c", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000001"}', NULL, '2026-12-31 11:21:57.240961+07'),
	('28b56a3c-a6bb-4912-8744-fe2441670fa5', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'sms', 'Also — do you offer a non-profit discount on the booking?', '{"channel": "sms", "direction": "inbound", "message_id": "8a724c7f-aaa0-437b-b706-bd46704115ef", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000001"}', NULL, '2026-12-31 11:21:57.240961+07'),
	('7ce63dc3-9243-4d6c-b55d-9bc2e473571f', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'sms', 'Hi, following up on the growth plan proposal 🙏', '{"channel": "sms", "direction": "inbound", "message_id": "bcf8c73b-d935-4824-a992-a33b84fb5b12", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000002"}', NULL, '2026-12-31 11:21:57.244889+07'),
	('e55c9586-3c84-4dc8-a507-67c26d220352', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'sms', 'Hi Yusuf — sending the revised scope over today. Thanks for your patience!', '{"channel": "sms", "direction": "outbound", "message_id": "181e9a19-78d8-485d-8107-63399d47da27", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000002"}', '22222222-2222-2222-2222-222222222222', '2026-12-31 11:21:57.244889+07'),
	('aae9094f-f403-48ad-9e3e-09742b50bc5e', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000003', 'email', 'Could you send the partnership deck we discussed at the summit? Keen to share it internally.', '{"channel": "email", "direction": "inbound", "message_id": "65627dca-015c-4613-b920-5de9f94403fc", "ai_generated": false, "conversation_id": "c9700000-0000-0000-0000-000000000003"}', NULL, '2026-12-31 11:21:57.245676+07');



INSERT INTO public.admin_audit_log VALUES
	('ad440000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', NULL, NULL, 'flag.set', 'flag', 'ai.generation', '{"default_on": true}', '2026-12-31 11:13:57.256048+07'),
	('ad440000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', NULL, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'flag.override', 'flag', 'voice.rollout', '{"enabled": true}', '2026-12-31 11:01:57.256048+07'),
	('ad440000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'impersonate.start', 'user', '22222222-2222-2222-2222-222222222222', '{"reason": "debugging a failed import (ticket #482)"}', '2026-12-31 08:21:57.256048+07');












INSERT INTO public.calendars VALUES
	('ca140000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Intro Call', 'one_on_one', 'intro-call', NULL, 30, 0, 240, NULL, 1, 'America/New_York', false, '{}', '{}', true, '2026-12-31 11:21:57.253343+07', NULL);



INSERT INTO public.appointment_questions VALUES
	('a1400000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 'What would you like to cover?', 'textarea', true, 0),
	('a1400000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 'Company', 'text', false, 1);



INSERT INTO public.profiles VALUES
	('11111111-1111-1111-1111-111111111111', 'owner.a@aimindshare.test', 'Owner A', NULL, '2026-12-31 11:21:57.207908+07'),
	('22222222-2222-2222-2222-222222222222', 'staff.a@aimindshare.test', 'Staff A', NULL, '2026-12-31 11:21:57.207908+07'),
	('33333333-3333-3333-3333-333333333333', 'owner.b@aimindshare.test', 'Owner B', NULL, '2026-12-31 11:21:57.207908+07'),
	('44444444-4444-4444-4444-444444444444', 'staff.b@aimindshare.test', 'Staff B', NULL, '2026-12-31 11:21:57.207908+07');









INSERT INTO public.article_authors VALUES
	('22a00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'Amina Yusuf', 'Head of content at Acme Agency — writes about compounding growth.', NULL, '2026-12-31 11:21:57.266145+07');



INSERT INTO public.sites VALUES
	('19000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Acme Agency Site', 'acme', 'published', NULL, '{"fonts": {}, "colors": {"teal": "#0F766E"}}', '{"items": [{"label": "Home", "page_id": null}, {"label": "Pricing", "page_id": null}]}', '{"robots": "index,follow", "description": "Marketing that compounds — growth systems for ambitious brands."}', NULL, '2026-12-31 11:21:57.258694+07', NULL, NULL, false, NULL, 'cea05560779c4ecd900cb7e4a285786c', 'en'),
	('19000000-0000-0000-0000-000000000002', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'IslamicInfo.org', 'islamicinfo', 'published', NULL, '{"fonts": {}, "colors": {"emerald": "#0F6E4A"}}', '{"items": [{"label": "Home", "page_id": null}]}', '{"robots": "index,follow", "description": "Authentic Islamic knowledge, duas, and daily guidance."}', NULL, '2026-12-31 11:21:57.271001+07', NULL, 'islamic', false, NULL, 'a89140cd5b2c48d88b43ace058741ac4', 'en'),
	('19000000-0000-0000-0000-000000000003', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'TravellyAI.com', 'travellyai', 'published', NULL, '{"fonts": {}, "colors": {"sky": "#0284C7"}}', '{"items": [{"label": "Home", "page_id": null}]}', '{"robots": "index,follow", "description": "Travel deals, destination guides, and trip-planning tips."}', NULL, '2026-12-31 11:21:57.271001+07', NULL, 'bold', false, NULL, 'dfd81f71f49746a7bab09264a5259eef', 'en'),
	('19000000-0000-0000-0000-000000000004', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'GeniuslyAI.com', 'geniuslyai', 'published', NULL, '{"fonts": {}, "colors": {"violet": "#7C3AED"}}', '{"items": [{"label": "Home", "page_id": null}]}', '{"robots": "index,follow", "description": "Practical guides on AI tools, productivity, and learning."}', NULL, '2026-12-31 11:21:57.271001+07', NULL, 'minimal', false, NULL, 'b7015a5a0b0b466589daa073e7cb6bb4', 'en');



INSERT INTO public.article_categories VALUES
	('22c00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', 'Growth', 'growth', '2026-12-31 11:21:57.265798+07');



INSERT INTO public.blog_articles VALUES
	('22b00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', '22c00000-0000-0000-0000-000000000001', '22a00000-0000-0000-0000-000000000001', 'compounding growth', 'How Compounding Growth Beats Quick Wins', 'compounding-growth-beats-quick-wins', 'Small, consistent gains compound into an unfair advantage. Here is how to build a compounding growth system.', '<h2>Why compounding beats quick wins</h2><p>Compounding growth turns small, consistent gains into an unfair advantage over time. Chasing quick wins optimises for a spike; compounding optimises for a slope.</p><h3>Start with a system</h3><p>Pick one lever, measure it weekly, and let the gains stack. See our <a href="/blog/content-that-ranks">content that ranks</a> guide.</p>', 'How Compounding Growth Beats Quick Wins | Acme', 'Compounding growth turns small, consistent gains into an unfair advantage. Build a system that compounds.', NULL, '{growth,strategy}', '{"@type": "Article", "@context": "https://schema.org", "headline": "How Compounding Growth Beats Quick Wins"}', 84, 62, 96, 'published', NULL, NULL, NULL, '2026-06-28 16:00:00+07', '2026-06-27 19:00:00+07', '2026-06-28 16:00:00+07', NULL, NULL, NULL, NULL, NULL, false),
	('22b00000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', '22c00000-0000-0000-0000-000000000001', '22a00000-0000-0000-0000-000000000001', 'content that ranks', 'Content That Ranks: A Practical Checklist', 'content-that-ranks', 'A no-nonsense on-page checklist for content that actually ranks.', '<h2>The on-page checklist</h2><p>Ranking is not luck. Match intent, cover the topic, and earn internal links.</p>', 'Content That Ranks: A Practical Checklist', 'A practical on-page SEO checklist for content that ranks — intent, depth, internal links.', NULL, '{seo,content}', '{}', 71, 58, 42, 'scheduled', '2026-07-10 15:00:00+07', NULL, NULL, NULL, '2026-07-02 22:30:00+07', '2026-07-02 22:30:00+07', NULL, NULL, NULL, NULL, NULL, false),
	('22b00000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', '22c00000-0000-0000-0000-000000000001', '22a00000-0000-0000-0000-000000000001', 'lead magnets', 'Lead Magnets That Convert in 2026', 'lead-magnets-that-convert', 'The lead-magnet formats pulling the highest opt-in rates this year.', '<h2>Formats that convert</h2><p>Interactive tools and templated teardowns are outperforming static PDFs.</p>', 'Lead Magnets That Convert in 2026', 'The lead-magnet formats with the highest opt-in rates in 2026.', NULL, '{leadgen}', '{}', 66, 55, 31, 'in_review', NULL, NULL, NULL, NULL, '2026-07-03 17:00:00+07', '2026-07-03 17:00:00+07', NULL, NULL, NULL, NULL, NULL, false),
	('22b00000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', NULL, '22a00000-0000-0000-0000-000000000001', 'email cadence', 'The Right Email Cadence (Draft)', 'the-right-email-cadence', NULL, '<p>Draft — outline only.</p>', NULL, NULL, NULL, '{}', '{}', 12, 0, 4, 'draft', NULL, NULL, NULL, NULL, '2026-07-04 16:15:00+07', '2026-07-04 16:15:00+07', NULL, NULL, NULL, NULL, NULL, false);









INSERT INTO public.calendar_availability VALUES
	('9920999d-5897-40a2-8f87-1b8fad2c3ba7', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 1, '09:00:00', '17:00:00'),
	('1567303b-74c1-4e1d-8b8a-7a58c0b75b8e', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 2, '09:00:00', '17:00:00'),
	('6d4779c5-4530-4173-96db-6a8270548dbf', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 3, '09:00:00', '17:00:00'),
	('e94f5094-8140-4cb8-9b8c-1cf320f18dbc', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 4, '09:00:00', '17:00:00'),
	('595eb28d-49e6-4595-b830-10539b0ce9e4', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ca140000-0000-0000-0000-000000000001', 5, '09:00:00', '17:00:00');






INSERT INTO public.sender_identities VALUES
	('16440000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Acme Agency', 'hello@acme.example', 'support@acme.example', 'acme.example', true, true, true, true, '2026-12-31 11:21:57.257066+07');



INSERT INTO public.email_campaigns VALUES
	('16440000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Spring Newsletter', 'email', 'What''s new this month, {{first_name}}', NULL, 'A quick roundup from the Acme team', NULL, '{"blocks": [{"text": "Hi {{first_name}}, here is what''s new at {{company}}.", "type": "text"}, {"href": "https://acme.example/news", "type": "button", "label": "Read more"}]}', NULL, NULL, NULL, '16440000-0000-0000-0000-000000000001', 'draft', '{"type": "all"}', false, 10, 'opens', NULL, NULL, 'Acme Agency, 123 Market St, San Francisco CA 94105', NULL, NULL, NULL, '2026-12-31 11:21:57.257427+07', NULL);






INSERT INTO public.canned_responses VALUES
	('c9600000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'greeting', 'Warm greeting', 'Assalamu alaikum {{first_name}} — thanks so much for reaching out! How can we help today?', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.239922+07', NULL),
	('c9600000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'booking', 'Booking link', 'You can pick a time that suits you here: https://aimindshare.com/book/{{first_name}} — looking forward to it!', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.239922+07', NULL);



INSERT INTO public.channels VALUES
	('c9500000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'sms', 'Main line', '+14155550100', '{}', true, '2026-12-31 11:21:57.239615+07', NULL);



INSERT INTO public.client_subscriptions VALUES
	('d2830000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'SEO retainer', 150000, 'USD', 'month', NULL, 'active', '2027-01-11 11:21:57.25151+07', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.25151+07', NULL),
	('d2830000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'Care plan', 24000, 'USD', 'month', NULL, 'past_due', '2026-12-29 11:21:57.25151+07', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.25151+07', NULL);






INSERT INTO public.custom_fields VALUES
	('c9200000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Tier', 'dropdown', '["Bronze", "Silver", "Gold"]', '2026-12-31 11:21:57.232735+07'),
	('c9200000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Budget', 'number', '[]', '2026-12-31 11:21:57.232735+07');



INSERT INTO public.contact_custom_values VALUES
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'c9200000-0000-0000-0000-000000000001', 'Gold'),
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'c9200000-0000-0000-0000-000000000002', '24000');



INSERT INTO public.contact_duplicates VALUES
	('b7710e54-1b05-49ca-935c-95a598530822', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'c9300000-0000-0000-0000-000000000006', 1.0, 'email_exact', 'open', '2026-12-31 11:21:57.23916+07');






INSERT INTO public.contact_notes VALUES
	('1f7db302-aaca-470a-b233-412ea5ac111c', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'Wants a proposal by Friday. Budget approved by partner.', '2026-12-31 11:21:57.237161+07', NULL),
	('042ef86e-70bd-4855-9b67-9c7ac746ebf9', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222', 'Referred by the Cedar Dental office manager. Interested in the growth plan.', '2026-12-31 11:21:57.237161+07', NULL);



INSERT INTO public.tags VALUES
	('c9100000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'VIP', 'gold', '2026-12-31 11:21:57.232184+07'),
	('c9100000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Newsletter', 'teal', '2026-12-31 11:21:57.232184+07'),
	('c9100000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Hot lead', 'danger', '2026-12-31 11:21:57.232184+07');



INSERT INTO public.contact_tags VALUES
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'c9100000-0000-0000-0000-000000000001'),
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'c9100000-0000-0000-0000-000000000003'),
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'c9100000-0000-0000-0000-000000000002');



INSERT INTO public.contact_tasks VALUES
	('a5f6fff8-2bb0-4d13-a98f-2e995fc5bdf8', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'Send proposal', '2027-01-02', 'open', '2026-12-31 11:21:57.237654+07', NULL),
	('3fb83981-c291-4584-bbb0-d41f36aad93a', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222', 'Follow-up call', '2026-12-31', 'open', '2026-12-31 11:21:57.237654+07', NULL),
	('93fb7357-7532-4ef5-9d11-3e23f083a6d5', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000004', '22222222-2222-2222-2222-222222222222', 'Qualify lead', '2026-12-30', 'open', '2026-12-31 11:21:57.237654+07', NULL);












INSERT INTO public.keyword_lists VALUES
	('21100000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Finance — commercial', 'Bottom-funnel money terms', NULL, '2026-12-31 11:21:57.267476+07', '2026-12-31 11:21:57.267476+07'),
	('21100000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Ramadan content 2026', 'Seasonal informational', NULL, '2026-12-31 11:21:57.267476+07', '2026-12-31 11:21:57.267476+07');



INSERT INTO public.keywords VALUES
	('6507d104-9efd-4f37-bc4d-985500285dfd', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000001', 'islamic finance app', 8100, 4.35, 52, 'commercial', '[]', '2026-12-31 11:21:57.26782+07'),
	('23ac89b1-89bf-4be6-8961-329a4285cc4c', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000001', 'halal investment app', 5400, 5.10, 48, 'commercial', '[]', '2026-12-31 11:21:57.26782+07'),
	('828d782a-104f-4a48-9f22-96bfb1bfcf7a', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000001', 'sharia compliant investing', 2900, 6.20, 44, 'commercial', '[]', '2026-12-31 11:21:57.26782+07'),
	('bd8b4839-3876-40a4-9e7c-139a491201bf', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000002', 'how does islamic banking work', 2400, 0.00, 34, 'informational', '[]', '2026-12-31 11:21:57.26782+07'),
	('dd71eb65-e44e-4005-aced-166c13578acf', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000002', 'zakat calculator app', 3300, 1.80, 27, 'informational', '[]', '2026-12-31 11:21:57.26782+07');



INSERT INTO public.content_queue VALUES
	('0aacbd99-1341-4a70-ade8-d0c9ebc066fe', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'sharia compliant investing', 2, 'queued', NULL, 'seo', '2026-12-31 11:21:57.270145+07', NULL, NULL, NULL, 0, NULL, NULL, NULL, '{}', false, NULL),
	('ef7ae928-5207-4297-bf2d-9906372f74d7', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'zakat calculator app', 3, 'queued', NULL, 'seo', '2026-12-31 11:21:57.270145+07', NULL, NULL, NULL, 0, NULL, NULL, NULL, '{}', false, NULL);






INSERT INTO public.conversations VALUES
	('c9700000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'sms', 'open', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:09:57.240961+07', 'sms', 3, false, '2026-12-31 11:21:57.240256+07'),
	('c9700000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'sms', 'pending', '22222222-2222-2222-2222-222222222222', '2026-12-30 11:21:57.244889+07', 'sms', 1, false, '2026-12-31 11:21:57.240256+07'),
	('c9700000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000003', 'email', 'open', NULL, '2026-12-31 06:21:57.245676+07', 'email', 1, false, '2026-12-31 11:21:57.240256+07');



INSERT INTO public.credit_wallets VALUES
	('a7119e22-db7e-4bb5-b191-7862681ae854', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 500000.0000, 'USD', NULL, 'ai_tokens'),
	('9f7b38b6-46d5-4ca5-b5b0-fa48237e2d0f', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 1500.0000, 'USD', NULL, 'sms');





















INSERT INTO public.email_templates VALUES
	('ef146267-3d63-429e-832b-6e2145802d17', NULL, 'Welcome', 'onboarding', NULL, '{"blocks": [{"text": "Welcome to {{company}}, {{first_name}}!", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('6b793bd2-b7fc-48d1-94c1-68f97bba9696', NULL, 'Monthly Newsletter', 'newsletter', NULL, '{"blocks": [{"text": "This month at {{company}}", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('3ec0f86c-b0c9-4a20-bc25-5bc578f654a0', NULL, 'Product Launch', 'promo', NULL, '{"blocks": [{"text": "Introducing our newest offering", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('a06ced9b-927a-44d7-b79f-e006b581db96', NULL, 'Event Invitation', 'event', NULL, '{"blocks": [{"text": "You are invited, {{first_name}}", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('7fabbe1b-050e-4cda-aa6e-ede0cddf9d53', NULL, 'We Miss You', 're-engagement', NULL, '{"blocks": [{"text": "It has been a while, {{first_name}}", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('6e210218-abc6-4a70-9919-0f475458b7cb', NULL, 'Receipt', 'receipt', NULL, '{"blocks": [{"text": "Thanks for your purchase", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('99a16bbb-ccba-49df-887b-1087823b69f6', NULL, 'Big Announcement', 'announcement', NULL, '{"blocks": [{"text": "We have news to share", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('fc41d03e-a502-429e-84f8-437f79c5a542', NULL, 'Quick Survey', 'survey-invite', NULL, '{"blocks": [{"text": "Got a minute, {{first_name}}?", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('dc62000e-b9e6-4144-b115-23bf2078846a', NULL, 'You Left Something', 'abandoned-cart', NULL, '{"blocks": [{"text": "Your cart is waiting", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07'),
	('63094c4b-3ae6-49ad-baee-d36c3968eb72', NULL, 'Thank You', 'thank-you', NULL, '{"blocks": [{"text": "Thank you, {{first_name}}", "type": "text"}]}', true, '2026-12-31 11:21:57.066334+07');



INSERT INTO public.feature_flags VALUES
	('voice.rollout', false, 'M34 AI Voice Agents gated rollout', 'Beta', '2026-12-31 11:21:57.255483+07', NULL),
	('marketplace.enabled', false, 'M39 Marketplace surface', 'Beta', '2026-12-31 11:21:57.255483+07', NULL),
	('ai.generation', true, 'Master switch for all AI generation (incident kill-switch)', 'Kill-switch', '2026-12-31 11:21:57.255483+07', NULL);



INSERT INTO public.feature_flag_overrides VALUES
	('voice.rollout', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', true, '2026-12-31 11:21:57.255686+07');



INSERT INTO public.forms VALUES
	('15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Contact Us', 'form', 'published', '[{"key": "name", "type": "text", "label": "Your name", "map_to": "name", "required": true}, {"key": "email", "type": "email", "label": "Email", "map_to": "email", "required": true}, {"key": "message", "type": "textarea", "label": "How can we help?", "map_to": "message"}, {"key": "consent", "type": "consent", "label": "Keep me updated", "consent_text": "I agree to receive marketing emails."}, {"key": "website", "type": "text", "label": "Website", "hidden": true}]', '[]', '{"spam": {"min_ms": 1500, "honeypot": "website"}, "source_tag": "Website – Contact"}', '{}', NULL, 50, '15f00000-0000-0000-0000-0000000000f1', '2026-06-20 16:00:00+07', '2026-06-20 15:30:00+07', '2026-12-31 11:21:57.264242+07');



INSERT INTO public.form_submissions VALUES
	('15b00000-0000-0000-0000-000000000001', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', '{"name": "Marcus Reed", "email": "marcus@harborlaw.test", "consent": true, "message": "Following up on the proposal."}', NULL, NULL, '{"utm_medium": "email", "utm_source": "newsletter"}', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'A', 'complete', NULL, '2026-06-24 21:12:00+07'),
	('15b00000-0000-0000-0000-000000000002', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, '{"name": "Priya Nair", "email": "priya@brightpath.test", "consent": true, "message": "Interested in a demo for our clinic."}', NULL, NULL, '{"utm_medium": "cpc", "utm_source": "google", "utm_campaign": "dental-q3"}', '2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae', 'A', 'complete', NULL, '2026-06-27 17:41:00+07'),
	('15b00000-0000-0000-0000-000000000003', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, '{"name": "Tom Alvarez", "email": "tom@alvarezco.test", "consent": false, "message": "What is your pricing?"}', NULL, NULL, '{"utm_source": "direct"}', 'fcde2b2edba56bf408601fb721fe9b5c338d10ee429ea04fae5511b68fbf8fb9', 'B', 'complete', NULL, '2026-07-01 23:05:00+07'),
	('15b00000-0000-0000-0000-000000000004', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, '{"name": "Sara Ito", "email": "sara@itostudio.test", "consent": true}', NULL, NULL, '{"utm_medium": "email", "utm_source": "newsletter"}', '18ac3e7343f016890c510e93f935261169d9e3f565436429830faf0934f4f8e4', 'A', 'pending_confirmation', NULL, '2026-07-03 16:22:00+07');



INSERT INTO public.form_views VALUES
	('15e00000-0000-0000-0000-000000000001', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-001', 'A', 0, 'view', '2026-06-24 21:10:00+07'),
	('15e00000-0000-0000-0000-000000000002', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-001', 'A', 0, 'start', '2026-06-24 21:11:00+07'),
	('15e00000-0000-0000-0000-000000000003', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-001', 'A', 0, 'complete', '2026-06-24 21:12:00+07'),
	('15e00000-0000-0000-0000-000000000004', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-002', 'A', 0, 'view', '2026-06-27 17:39:00+07'),
	('15e00000-0000-0000-0000-000000000005', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-002', 'A', 0, 'start', '2026-06-27 17:40:00+07'),
	('15e00000-0000-0000-0000-000000000006', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-002', 'A', 0, 'complete', '2026-06-27 17:41:00+07'),
	('15e00000-0000-0000-0000-000000000007', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-003', 'B', 0, 'view', '2026-07-01 23:03:00+07'),
	('15e00000-0000-0000-0000-000000000008', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-003', 'B', 0, 'complete', '2026-07-01 23:05:00+07'),
	('15e00000-0000-0000-0000-000000000009', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-004', 'A', 0, 'view', '2026-07-02 18:20:00+07'),
	('15e00000-0000-0000-0000-000000000010', '15f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'vis-005', 'A', 0, 'view', '2026-07-03 16:20:00+07');


















INSERT INTO public.pages VALUES
	('19100000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', 'Home', 'home', true, 'published', '{"title": "Acme Agency — Marketing that compounds", "description": "Growth systems for ambitious brands.", "schema_type": "LocalBusiness"}', '{}', '<section class="s-hero"><div class="s-wrap"><h1 class="s-h1">Marketing that compounds.</h1><p class="s-lead">We build growth systems for ambitious brands — strategy, creative, and automation under one roof.</p><a class="s-btn" href="#">Book a strategy call</a></div></section>', '.s-wrap{max-width:1080px;margin:0 auto;padding:0 24px}.s-hero{padding:72px 0;text-align:center}', '2026-12-31 11:21:57.259133+07', 0, '2026-12-31 11:21:57.259133+07', NULL, 'en'),
	('19100000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', 'Pricing', 'pricing', false, 'published', '{"title": "Pricing — Acme Agency"}', '{}', '<section class="s-pricing"><div class="s-wrap"><h2>Simple, honest pricing</h2></div></section>', '', '2026-12-31 11:21:57.259133+07', 0, '2026-12-31 11:21:57.259133+07', NULL, 'en');


















INSERT INTO public.impersonation_sessions VALUES
	('19440000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'debugging a failed import (ticket #482)', '2026-12-31 08:21:57.256818+07', '2026-12-31 08:51:57.256818+07', '2026-12-31 08:41:57.256818+07');



INSERT INTO public.integrations VALUES
	('85724348-ad70-48e4-a4d8-cdd14bdf692d', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'openai', 'api_key', 'workspace', 'connected', 'ws_aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa__openai', '{"label": "Acme OpenAI (workspace override)"}', NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.228486+07', NULL),
	('42898955-52b0-43ae-8f02-4cf377a3abc2', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'stripe', 'api_key', 'workspace', 'connected', 'ws_aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa__stripe', '{"label": "Acme Stripe"}', NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.228486+07', NULL),
	('a33a9d35-a9cb-4fbb-8cce-65aeb29211bc', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'twilio', 'api_key', 'workspace', 'error', 'ws_aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa__twilio', '{"label": "Acme Twilio"}', NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.228486+07', NULL);



INSERT INTO public.invoice_counters VALUES
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'INV-', 43);



INSERT INTO public.invoices VALUES
	('d2800000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000001', 'invoice', 'INV-0042', 'USD', '[{"qty": 1, "unit_price": 280000, "description": "Brand identity system"}, {"qty": 1, "unit_price": 90000, "description": "Social launch kit"}]', '{"type": "percent", "value": 10}', 8.5000, 370000, 37000, 28305, 361305, 0, 'sent', '2027-01-09', 'Thank you for your business. Payment due within 14 days.', '6002a6be-0bf9-4465-800d-fc4e38f7596d', NULL, NULL, NULL, NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-27 11:21:57.248586+07', '2026-12-31 11:21:57.248586+07', false),
	('d2800000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'invoice', 'INV-0041', 'USD', '[{"qty": 1, "unit_price": 150000, "description": "Monthly retainer — SEO"}]', NULL, 0.0000, 150000, 0, 0, 150000, 75000, 'partial', '2027-01-03', NULL, '7a1313b7-66da-4091-88b8-33e9463f0980', NULL, NULL, NULL, NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-19 11:21:57.248586+07', '2026-12-31 11:21:57.248586+07', false),
	('d2800000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000002', 'invoice', 'INV-0036', 'USD', '[{"qty": 1, "unit_price": 320000, "description": "Website build — milestone 1"}]', NULL, 8.5000, 320000, 0, 27200, 347200, 0, 'overdue', '2026-12-25', NULL, 'c83381f2-a51d-4937-8d93-48adefba022f', NULL, NULL, NULL, NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-06 11:21:57.248586+07', '2026-12-31 11:21:57.248586+07', false),
	('d2800000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000003', 'invoice', 'INV-0039', 'USD', '[{"qty": 2, "unit_price": 60000, "description": "Photography day rate"}]', NULL, 8.5000, 120000, 0, 10200, 130200, 130200, 'paid', '2026-12-11', NULL, '21eaf664-4a94-4d9a-b988-cefebc0042ec', NULL, '2026-12-12 11:21:57.250217+07', NULL, NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-01 11:21:57.248586+07', '2026-12-31 11:21:57.250217+07', false),
	('d2800000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9300000-0000-0000-0000-000000000003', 'estimate', NULL, 'USD', '[{"qty": 1, "unit_price": 450000, "description": "Seasonal campaign — full funnel"}]', '{"type": "fixed", "value": 25000}', 8.5000, 450000, 25000, 36125, 461125, 0, 'sent', '2027-01-14', NULL, 'ddf26028-7c16-4e3c-b465-4b3c8ddc18b8', NULL, NULL, NULL, NULL, NULL, NULL, '11111111-1111-1111-1111-111111111111', '2026-12-29 11:21:57.250613+07', '2026-12-31 11:21:57.250613+07', false);



INSERT INTO public.invoice_payments VALUES
	('d2820000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'd2800000-0000-0000-0000-000000000003', 130200, 'card', 'succeeded', 'pi_seed_i3', '2026-12-12 11:21:57.25102+07', '2026-12-31 11:21:57.25102+07'),
	('d2820000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'd2800000-0000-0000-0000-000000000002', 75000, 'card', 'succeeded', 'pi_seed_i2', '2026-12-26 11:21:57.25102+07', '2026-12-31 11:21:57.25102+07');



INSERT INTO public.jobs VALUES
	('dddddddd-dddd-dddd-dddd-dddddddddddd', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'session0.probe', '{"note": "Session 0 worker probe"}', 'queued', 0, 0, 3, '2026-12-31 11:21:57.229236+07', 'session0-probe', NULL, NULL, NULL, NULL, '2026-12-31 11:21:57.229236+07', NULL, NULL);



INSERT INTO public.tracked_keywords VALUES
	('21200000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000001', 'islamic finance app', 'acme.agency', 'us', '{wahed.com,zoya.finance}', true, NULL, '2026-12-31 11:21:57.268301+07'),
	('21200000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21100000-0000-0000-0000-000000000001', 'halal investment app', 'acme.agency', 'us', '{wahed.com}', true, NULL, '2026-12-31 11:21:57.268301+07'),
	('21200000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'zakat calculator', 'acme.agency', 'us', '{}', true, NULL, '2026-12-31 11:21:57.268301+07'),
	('21200000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'muslim budgeting app', 'acme.agency', 'gb', '{wahed.com}', true, NULL, '2026-12-31 11:21:57.268301+07');



INSERT INTO public.keyword_rankings VALUES
	('6734995a-bb4c-4419-bf30-39b8d13ebd32', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000001', 8, 'https://acme.agency/finance', false, '{}', '2026-06-20', '2026-12-31 11:21:57.268778+07'),
	('da065128-67f4-4b97-8ae8-e0a37aa44493', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000001', 5, 'https://acme.agency/finance', false, '{}', '2026-06-27', '2026-12-31 11:21:57.268778+07'),
	('ea20cd7b-0beb-4807-afde-09275940c97d', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000001', 3, 'https://acme.agency/finance', false, '{}', '2026-07-04', '2026-12-31 11:21:57.268778+07'),
	('d26b140f-c1aa-4a0d-a37f-db80ee6dd8d3', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000002', 6, 'https://acme.agency/invest', false, '{}', '2026-06-27', '2026-12-31 11:21:57.268778+07'),
	('4e403ba2-7b15-48b0-8006-69f330a47a90', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000002', 5, 'https://acme.agency/invest', false, '{}', '2026-07-04', '2026-12-31 11:21:57.268778+07'),
	('f9b7e342-4dca-46b4-8e0b-a72a37b5fdce', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000003', 2, 'https://acme.agency/zakat', true, '{}', '2026-06-27', '2026-12-31 11:21:57.268778+07'),
	('36f8a375-f8dc-4241-a220-d123f19fb8f4', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000003', 1, 'https://acme.agency/zakat', true, '{}', '2026-07-04', '2026-12-31 11:21:57.268778+07'),
	('924b00ed-607c-4572-9424-685dfe922898', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000004', 6, 'https://acme.agency/budget', false, '{}', '2026-06-27', '2026-12-31 11:21:57.268778+07'),
	('fe4c4bb1-ae54-4583-ba0e-c9853c5b7c9c', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21200000-0000-0000-0000-000000000004', 14, 'https://acme.agency/budget', false, '{}', '2026-07-04', '2026-12-31 11:21:57.268778+07');



INSERT INTO public.media_folders VALUES
	('06f00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'Logos', 'brand', 'collection', true, '2026-12-31 11:21:57.261123+07', NULL),
	('06f00000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'Brand Photos', 'brand', 'collection', true, '2026-12-31 11:21:57.261123+07', NULL),
	('06f00000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'Templates', 'brand', 'collection', true, '2026-12-31 11:21:57.261123+07', NULL),
	('06f00000-0000-0000-0000-000000000010', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'Website', 'media', 'folder', false, '2026-12-31 11:21:57.261123+07', NULL),
	('06f00000-0000-0000-0000-000000000011', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'Blog', 'media', 'folder', false, '2026-12-31 11:21:57.261123+07', NULL);



INSERT INTO public.media_assets VALUES
	('06a00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000001', 'brand', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/brand/logo-primary.svg', 'image', 'image/svg+xml', 18240, 512, 512, '{logo,brand,vector,mark}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'logo-primary.svg', 'Primary Logo', 'Acme Agency primary logo', NULL, true, 'done'),
	('06a00000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000001', 'brand', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/brand/logo-mark.png', 'image', 'image/png', 9820, 256, 256, '{logo,icon,mark}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'logo-mark.png', NULL, 'Acme logomark', NULL, false, 'done'),
	('06a00000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000002', 'brand', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/brand/team-photo.jpg', 'image', 'image/jpeg', 842300, 1600, 1067, '{team,office,people,candid}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'team-photo.jpg', 'The Team', 'Acme team in the office', NULL, false, 'done'),
	('06a00000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000010', 'media', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/media/hero-bg.webp', 'image', 'image/webp', 210500, 1920, 1080, '{abstract,gradient,hero,teal}', '[{"module": "sites", "ref_id": "19000000-0000-0000-0000-000000000001"}]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'hero-bg.webp', 'Home hero', 'Abstract teal gradient hero background', NULL, true, 'done'),
	('06a00000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000010', 'media', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/media/pricing-illustration.png', 'image', 'image/png', 94120, 1200, 900, '{illustration,pricing,ui}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'pricing-illustration.png', NULL, 'Pricing page illustration', NULL, false, 'done'),
	('06a00000-0000-0000-0000-000000000006', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000011', 'media', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/media/blog-header-seo.jpg', 'image', 'image/jpeg', 356800, 1600, 840, '{seo,marketing,chart,growth}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'blog-header-seo.jpg', 'SEO post header', 'Line chart showing organic growth', NULL, false, 'done'),
	('06a00000-0000-0000-0000-000000000007', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000011', 'media', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/media/explainer.mp4', 'video', 'video/mp4', 18400000, 1920, 1080, '{}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'explainer.mp4', 'Product explainer', NULL, 92, false, 'skipped'),
	('06a00000-0000-0000-0000-000000000008', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'media', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/media/brand-guide.pdf', 'pdf', 'application/pdf', 1240000, NULL, NULL, '{}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'brand-guide.pdf', 'Brand guidelines', NULL, NULL, false, 'skipped'),
	('06a00000-0000-0000-0000-000000000009', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '06f00000-0000-0000-0000-000000000010', 'media', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/media/new-upload.png', 'image', 'image/png', 72000, 1024, 768, '{}', '[]', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.263287+07', NULL, 'new-upload.png', NULL, NULL, NULL, false, 'pending');



INSERT INTO public.roles VALUES
	('00000000-0000-0000-0000-0000000000a1', NULL, 'Owner', 'owner', true, '{crm.view,crm.create,crm.edit,crm.delete,crm.export,pipeline.view,pipeline.manage,campaigns.view,campaigns.send,forms.view,forms.manage,reports.view,automations.manage,team.manage,billing.manage,settings.manage,workspace.delete,whitelabel.manage}', '2026-12-31 11:21:56.533688+07', NULL),
	('00000000-0000-0000-0000-0000000000a2', NULL, 'Admin', 'admin', true, '{crm.view,crm.create,crm.edit,crm.delete,crm.export,pipeline.view,pipeline.manage,campaigns.view,campaigns.send,forms.view,forms.manage,reports.view,automations.manage,team.manage,settings.manage}', '2026-12-31 11:21:56.533688+07', NULL),
	('00000000-0000-0000-0000-0000000000a3', NULL, 'Manager', 'manager', true, '{crm.view,crm.create,crm.edit,crm.delete,crm.export,pipeline.view,pipeline.manage,campaigns.view,campaigns.send,forms.view,forms.manage,reports.view,automations.manage}', '2026-12-31 11:21:56.533688+07', NULL),
	('00000000-0000-0000-0000-0000000000a4', NULL, 'Staff', 'staff', true, '{crm.view,crm.create,crm.edit,pipeline.view,campaigns.view,reports.view,forms.view,forms.manage}', '2026-12-31 11:21:56.533688+07', NULL),
	('00000000-0000-0000-0000-0000000000a5', NULL, 'Client', 'client', true, '{portal.view,portal.approve,portal.pay}', '2026-12-31 11:21:56.533688+07', NULL),
	('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Sales Lead', 'manager', false, '{crm.view,crm.create,crm.edit,pipeline.view,pipeline.manage,campaigns.view,reports.view}', '2026-12-31 11:21:57.224064+07', NULL);



INSERT INTO public.memberships VALUES
	('01216a9b-30d7-4d8f-a28b-21e5b8a399b0', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'owner', 'active', '{}', NULL, '2026-12-31 11:21:57.223249+07', NULL),
	('b17aa359-45cf-4be3-948c-8654cab623c6', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '11111111-1111-1111-1111-111111111111', 'owner', 'active', '{}', NULL, '2026-12-31 11:21:57.223249+07', NULL),
	('80629240-9ca7-4e42-9399-ccbeeb9d8bb9', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '33333333-3333-3333-3333-333333333333', 'owner', 'active', '{}', NULL, '2026-12-31 11:21:57.223249+07', NULL),
	('b93385f1-d8dc-49f9-bdf0-3d83563c27b8', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '44444444-4444-4444-4444-444444444444', 'staff', 'active', '{}', NULL, '2026-12-31 11:21:57.223249+07', NULL),
	('378d0307-40b5-4c44-b985-ce241113f14d', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'staff', 'active', '{"grant": ["crm.export"]}', NULL, '2026-12-31 11:21:57.223249+07', NULL);



INSERT INTO public.messages VALUES
	('544d0c14-cad8-411a-b89e-83b02b69bce6', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000001', 'inbound', 'sms', 'Salaam! Is the Ramadan brand refresh package still available?', NULL, NULL, false, 'delivered', false, NULL, '{}', '2026-12-31 08:21:57.240961+07', DEFAULT),
	('2c698bef-1079-4dd7-9f28-c408ac8802a4', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000001', 'outbound', 'sms', 'Wa alaikum assalam Marcus! Yes it is — I''d love to walk you through it. Are you free for a quick call this week?', NULL, '11111111-1111-1111-1111-111111111111', false, 'delivered', false, NULL, '{}', '2026-12-31 09:21:57.240961+07', DEFAULT),
	('28c264f3-d973-42b3-8081-2472014a960c', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000001', 'inbound', 'sms', 'That would be great. Thursday works for me.', NULL, NULL, false, 'delivered', false, NULL, '{}', '2026-12-31 10:41:57.240961+07', DEFAULT),
	('8a724c7f-aaa0-437b-b706-bd46704115ef', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000001', 'inbound', 'sms', 'Also — do you offer a non-profit discount on the booking?', NULL, NULL, false, 'delivered', false, NULL, '{}', '2026-12-31 11:09:57.240961+07', DEFAULT),
	('bcf8c73b-d935-4824-a992-a33b84fb5b12', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000002', 'inbound', 'sms', 'Hi, following up on the growth plan proposal 🙏', NULL, NULL, false, 'delivered', false, NULL, '{}', '2026-12-30 09:21:57.244889+07', DEFAULT),
	('181e9a19-78d8-485d-8107-63399d47da27', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000002', 'outbound', 'sms', 'Hi Yusuf — sending the revised scope over today. Thanks for your patience!', NULL, '22222222-2222-2222-2222-222222222222', false, 'delivered', false, NULL, '{}', '2026-12-30 10:21:57.244889+07', DEFAULT),
	('530c92a0-9ae7-4fd3-b225-ddaeca5e90b8', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000002', 'outbound', 'sms', 'Budget is tight on their side — let''s lead with the starter tier and note the upsell path.', NULL, '22222222-2222-2222-2222-222222222222', true, 'sent', false, NULL, '{}', '2026-12-30 11:21:57.244889+07', DEFAULT),
	('65627dca-015c-4613-b920-5de9f94403fc', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c9700000-0000-0000-0000-000000000003', 'inbound', 'email', 'Could you send the partnership deck we discussed at the summit? Keen to share it internally.', NULL, NULL, false, 'delivered', false, NULL, '{}', '2026-12-31 06:21:57.245676+07', DEFAULT);



INSERT INTO public.notification_prefs VALUES
	('768a9e26-d303-473e-baf7-57f2fc267ea2', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', '{"inbox.new_message": {"push": false, "email": false, "in_app": true}}', 'daily', '2026-12-31 11:21:57.231046+07', NULL);



INSERT INTO public.notifications VALUES
	('a4000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'deal.won', 'Deal won — Acme Dental retainer', 'Owner A closed “Acme Dental — Q3 retainer” ($14,400).', '{"link": "m11-pipeline.html#/deals/1"}', '{in_app,email}', NULL, '2026-12-31 11:15:57.230167+07'),
	('a4000000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'form.submitted', 'New form submission', '“Book a consult” submitted by marcus@harborlaw.test.', '{"link": "m15-forms.html#/submissions/1"}', '{in_app,email}', NULL, '2026-12-31 10:59:57.230167+07'),
	('a4000000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'mention', 'Staff A mentioned you', '“@Owner can you approve the Acme landing copy?”', '{"link": "m09-crm.html#/notes/9"}', '{in_app,email}', NULL, '2026-12-31 09:21:57.230167+07'),
	('a4000000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'payment.received', 'Payment received', '$1,200 from Acme Dental via Stripe.', '{"link": "m28-payments.html#/payments/1"}', '{in_app}', '2026-12-30 11:21:57.230167+07', '2026-12-30 10:21:57.230167+07'),
	('a4000000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', NULL, 'campaign.finished', 'Campaign finished', '“July newsletter” sent to 4,210 contacts.', '{"link": "m16-campaigns.html#/campaigns/1"}', '{in_app}', NULL, '2026-12-29 11:21:57.230167+07');



INSERT INTO public.page_versions VALUES
	('b7ff39a7-a567-4495-9b73-9144e5982767', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19100000-0000-0000-0000-000000000001', 1, '{}', '<section class="s-hero"><div class="s-wrap"><h1 class="s-h1">Marketing that compounds.</h1></div></section>', NULL, '{"title": "Acme Agency — Marketing that compounds"}', '2026-12-31 11:21:57.259687+07', '11111111-1111-1111-1111-111111111111', 'publish', NULL);






INSERT INTO public.plans VALUES
	('dd1fffad-fef4-4763-be0b-b92b04c717f6', 'free', 'Free', 0.00, 'USD', '{"m21_seo": false, "m25_video": false, "m34_voice": false, "m33_agents": false, "public_api": false, "m22_content": false, "m16_campaigns": false, "m42_whitelabel": false, "m39_marketplace_sell": false}', '{"sms": 0, "email": 500, "seats": 1, "ai_tokens": 50000, "image_gen": 10, "seo_calls": 0, "enrichment": 0, "workspaces": 1, "video_render": 0, "voice_minutes": 0, "tracked_keywords": 0}', '2026-12-31 11:21:57.225346+07', NULL),
	('ef8393ee-747e-46a1-8e56-bc2eb623a1df', 'starter', 'Starter', 49.00, 'USD', '{"m21_seo": true, "m25_video": false, "m34_voice": false, "m33_agents": false, "public_api": false, "m22_content": true, "m16_campaigns": true, "m42_whitelabel": false, "m39_marketplace_sell": false}', '{"sms": 500, "email": 5000, "seats": 3, "ai_tokens": 500000, "image_gen": 100, "seo_calls": 1000, "enrichment": 100, "workspaces": 1, "video_render": 0, "voice_minutes": 0, "tracked_keywords": 100}', '2026-12-31 11:21:57.225346+07', NULL),
	('66ea6a03-8008-4c50-be5a-2c18c2e8d312', 'pro', 'Pro', 149.00, 'USD', '{"m21_seo": true, "m25_video": false, "m34_voice": false, "m33_agents": true, "public_api": true, "m22_content": true, "m16_campaigns": true, "m42_whitelabel": false, "m39_marketplace_sell": false}', '{"sms": 2500, "email": 25000, "seats": 10, "ai_tokens": 3000000, "image_gen": 500, "seo_calls": 10000, "enrichment": 1000, "workspaces": 3, "video_render": 20, "voice_minutes": 200, "tracked_keywords": 500}', '2026-12-31 11:21:57.225346+07', NULL),
	('c188846b-0f0c-4ab4-9d2a-b78d698d8c4d', 'agency', 'Agency', 399.00, 'USD', '{"m21_seo": true, "m25_video": true, "m34_voice": true, "m33_agents": true, "public_api": true, "m22_content": true, "m16_campaigns": true, "m42_whitelabel": true, "m39_marketplace_sell": true}', '{"sms": 10000, "email": 100000, "seats": null, "ai_tokens": 15000000, "image_gen": 2000, "seo_calls": 50000, "enrichment": 5000, "workspaces": null, "video_render": 100, "voice_minutes": 1000, "tracked_keywords": 2500}', '2026-12-31 11:21:57.225346+07', NULL),
	('351c0d24-6eb8-47fd-a74c-69ddd1f933ba', 'enterprise', 'Enterprise', 0.00, 'USD', '{"m21_seo": true, "m25_video": true, "m34_voice": true, "m33_agents": true, "public_api": true, "m22_content": true, "m16_campaigns": true, "m42_whitelabel": true, "m39_marketplace_sell": true}', '{"seats": null, "workspaces": null}', '2026-12-31 11:21:57.225346+07', NULL);






INSERT INTO public.sequences VALUES
	('16440000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'New Lead Nurture', 'active', '{"goal": null, "unsub": true, "replied": false}', 0, NULL, '2026-12-31 11:21:57.257928+07', NULL);






INSERT INTO public.sequence_steps VALUES
	('16440000-0000-0000-0000-000000000004', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '16440000-0000-0000-0000-000000000003', 0, 'email', '{"days": 0, "mode": "relative"}', 'Welcome to Acme, {{first_name}}', '{"blocks": [{"text": "Thanks for reaching out, {{first_name}}!", "type": "text"}]}', NULL, 0, 0, 0, '2026-12-31 11:21:57.258238+07'),
	('16440000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '16440000-0000-0000-0000-000000000003', 1, 'email', '{"days": 2, "mode": "relative"}', 'A few resources for you', '{"blocks": [{"text": "Here are some links we think you''ll find useful.", "type": "text"}]}', NULL, 0, 0, 0, '2026-12-31 11:21:57.258238+07');






INSERT INTO public.seo_audits VALUES
	('21300000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'acme.agency', 'done', '{"cwv": {"cls": 0.06, "inp": 180, "lcp": 2100}, "summary": {"pages": 143, "issues": 7}}', 78, 143, '{}', NULL, '2026-12-31 11:21:57.269279+07', '2026-12-31 11:21:57.269279+07');



INSERT INTO public.seo_audit_issues VALUES
	('686d91ac-962c-471e-b159-f42beb80e527', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'broken_link', 'critical', '/finance/old-guide', 'HTTP 404', '2026-12-31 11:21:57.269682+07'),
	('904e78d3-839c-43d9-a348-9fcff38377c0', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'broken_link', 'critical', '/blog/2023/ramadan', 'HTTP 404', '2026-12-31 11:21:57.269682+07'),
	('51276a43-ae68-4238-b99c-4daae53f848b', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'missing_title', 'warning', '/invest/compare', 'no <title>', '2026-12-31 11:21:57.269682+07'),
	('72a0601c-a875-47dd-b6be-b0d0d43f3f9f', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'missing_h1', 'warning', '/about', 'no <h1>', '2026-12-31 11:21:57.269682+07'),
	('bf970f7c-33fa-42d1-9d4a-030be3f91237', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'redirect_chain', 'warning', '/finance', '2 hops', '2026-12-31 11:21:57.269682+07'),
	('3b6246e9-a383-4018-97e3-3943cf45f36d', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'missing_meta', 'notice', '/zakat', 'no meta description', '2026-12-31 11:21:57.269682+07'),
	('c14f5f52-5a71-4e0a-ac7d-a166b0e691a0', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '21300000-0000-0000-0000-000000000001', 'large_image', 'notice', '/hero.png', '1.8 MB', '2026-12-31 11:21:57.269682+07');






INSERT INTO public.site_brand_voice VALUES
	('19000000-0000-0000-0000-000000000002', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'Warm, respectful, and rooted in authentic Islamic sources. Avoid casual slang, avoid speculative religious rulings, cite the Quran/Sunnah in general terms only (never invent a specific ayah/hadith reference).', true, NULL),
	('19000000-0000-0000-0000-000000000003', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'Upbeat, practical, and deal-focused — write like a well-traveled friend giving advice, with concrete tips and urgency around limited-time offers.', false, NULL),
	('19000000-0000-0000-0000-000000000004', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'Clear, encouraging, and jargon-light — explain AI/productivity concepts to a smart beginner without condescension.', false, NULL);



INSERT INTO public.site_domains VALUES
	('19200000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', 'acmeagency.com', 'active', 'pending', 'f11b5d7031644114bae071ff60615bf3', '2026-12-31 11:21:57.260074+07', true, '2026-12-31 11:21:57.260074+07', NULL);






INSERT INTO public.site_templates VALUES
	('53000000-0000-0000-0000-000000000001', NULL, 'Dental Practice', 'dentist', NULL, '{"niche": "dentist", "generator": "niche"}', true, '2026-12-31 11:21:57.121991+07', 'Appointment-first site for dental clinics — services, trust signals, booking CTA.', 'en', 'booking', NULL, NULL),
	('53000000-0000-0000-0000-000000000002', NULL, 'Real Estate Agent', 'realestate', NULL, '{"niche": "realestate", "generator": "niche"}', true, '2026-12-31 11:21:57.121991+07', 'Listing-led layout for agents and brokerages — valuation CTA and social proof.', 'en', 'lead', NULL, NULL),
	('53000000-0000-0000-0000-000000000003', NULL, 'Restaurant & Cafe', 'restaurant', NULL, '{"niche": "restaurant", "generator": "niche"}', true, '2026-12-31 11:21:57.121991+07', 'Menu-forward site for restaurants — hours, reservations, gallery.', 'en', 'booking', NULL, NULL),
	('53000000-0000-0000-0000-000000000004', NULL, 'Coaching Program', 'coach', NULL, '{"niche": "coach", "generator": "niche"}', true, '2026-12-31 11:21:57.121991+07', 'Conversion page for coaches and creators — program tiers and application CTA.', 'en', 'lead', NULL, NULL),
	('53000000-0000-0000-0000-000000000005', NULL, 'SaaS Launch', 'saas', NULL, '{"niche": "saas", "generator": "niche"}', true, '2026-12-31 11:21:57.121991+07', 'Product launch layout — feature grid, pricing, trial CTA.', 'en', 'signup', NULL, NULL),
	('53000000-0000-0000-0000-000000000006', NULL, 'Storefront', 'ecom', NULL, '{"niche": "ecom", "generator": "niche"}', true, '2026-12-31 11:21:57.121991+07', 'E-commerce storefront layout — collection highlights and bundle pricing.', 'en', 'purchase', NULL, NULL),
	('19300000-0000-0000-0000-000000000001', NULL, 'Agency Growth', 'agency', NULL, '{}', true, '2026-12-31 11:21:57.260476+07', NULL, 'en', NULL, NULL, NULL),
	('19300000-0000-0000-0000-000000000002', NULL, 'SaaS Launch', 'saas', NULL, '{}', true, '2026-12-31 11:21:57.260476+07', NULL, 'en', NULL, NULL, NULL),
	('19300000-0000-0000-0000-000000000003', NULL, 'Local Service', 'local', NULL, '{}', true, '2026-12-31 11:21:57.260476+07', NULL, 'en', NULL, NULL, NULL),
	('19300000-0000-0000-0000-000000000004', NULL, 'Coaching', 'coach', NULL, '{}', true, '2026-12-31 11:21:57.260476+07', NULL, 'en', NULL, NULL, NULL),
	('19300000-0000-0000-0000-000000000005', NULL, 'Storefront', 'ecom', NULL, '{}', true, '2026-12-31 11:21:57.260476+07', NULL, 'en', NULL, NULL, NULL),
	('19300000-0000-0000-0000-000000000006', NULL, 'Portfolio', 'agency', NULL, '{}', true, '2026-12-31 11:21:57.260476+07', NULL, 'en', NULL, NULL, NULL);



INSERT INTO public.smart_lists VALUES
	('c9400000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Hot leads (score 60+)', '{"match": "and", "rules": [{"op": "gte", "field": "lead_score", "value": "60"}]}', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.23877+07', NULL),
	('c9400000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Referrals to nurture', '{"match": "and", "rules": [{"op": "eq", "field": "source", "value": "referral"}, {"op": "lt", "field": "lead_score", "value": "60"}]}', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:21:57.23877+07', NULL);






INSERT INTO public.subscriptions_platform VALUES
	('a5000000-0000-0000-0000-0000000000a1', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'c188846b-0f0c-4ab4-9d2a-b78d698d8c4d', NULL, 'active', '2027-01-21 11:21:57.226791+07', '2026-12-31 11:21:57.226791+07', NULL, NULL),
	('a5000000-0000-0000-0000-0000000000c1', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'dd1fffad-fef4-4763-be0b-b92b04c717f6', NULL, 'trialing', '2027-01-09 11:21:57.226791+07', '2026-12-31 11:21:57.226791+07', NULL, NULL),
	('a5000000-0000-0000-0000-0000000000b1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '66ea6a03-8008-4c50-be5a-2c18c2e8d312', NULL, 'active', '2027-01-17 11:21:57.226791+07', '2026-12-31 11:21:57.226791+07', NULL, NULL);






INSERT INTO public.tax_rates VALUES
	('d2810000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Sales Tax (CA)', 8.5000, true, '2026-12-31 11:21:57.246256+07'),
	('d2810000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Zero-rated', 0.0000, false, '2026-12-31 11:21:57.246256+07');



INSERT INTO public.usage_events VALUES
	('21d73cdf-a0c0-44e3-b52e-4dd857b77f57', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ai_tokens', 42000.0000, '{}', '2026-12-31 11:21:57.227789+07', 0.000002, 'openai', NULL),
	('46153319-0e95-4420-af60-260320d622db', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'sms', 120.0000, '{}', '2026-12-31 11:21:57.227789+07', 0.007900, 'twilio', NULL),
	('50a45876-50b4-4260-aefd-865bca74818d', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'seo_calls', 300.0000, '{}', '2026-12-31 11:21:57.227789+07', 0.002000, 'dataforseo', NULL);



INSERT INTO public.usage_meters VALUES
	('7a425502-d617-45b9-a645-760a451f7348', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'email', '2026-12-01', 32000.0000, NULL),
	('92bef19e-48b9-474f-a21f-a4d1c3c0aabb', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'sms', '2026-12-01', 6400.0000, NULL),
	('f76b1e39-2e4e-43a9-b0ae-48fd85f35c48', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ai_tokens', '2026-12-01', 12750000.0000, NULL),
	('c4885861-7f7a-4a10-9ca6-92cf02261214', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'image_gen', '2026-12-01', 1850.0000, NULL),
	('de4ba749-54dc-4b95-85a2-0852bd8977ae', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'seo_calls', '2026-12-01', 41200.0000, NULL),
	('1543e972-7905-4768-afea-8c3dadf38944', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'enrichment', '2026-12-01', 3100.0000, NULL);



INSERT INTO public.visitor_sessions VALUES
	('1d9dd74b-2fa6-4bc4-8772-175124c8db8c', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '19000000-0000-0000-0000-000000000001', 'demo-visitor-1', NULL, '[{"at": "2026-07-03T10:00:00Z", "slug": "home"}, {"at": "2026-07-03T10:02:00Z", "slug": "pricing"}]', '{"utm_source": "google"}', '2026-12-31 11:21:57.260712+07', '2026-12-31 11:21:57.260712+07');












INSERT INTO public.workflow_templates VALUES
	('12c74f69-de08-437d-a053-3b2b6ed3cba6', NULL, 'tmpl-welcome', '7-Day Welcome Nurture', 'Greet every new contact and warm them up over a week.', 'nurture', 'sparkles', 'contact.created', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "send_email", "config": {"subject": "Welcome 👋"}}, {"id": "b", "type": "wait", "config": {"unit": "days", "amount": 2}}, {"id": "c", "type": "send_email", "config": {"subject": "Getting started"}}, {"id": "d", "type": "wait", "config": {"unit": "days", "amount": 3}}, {"id": "e", "type": "send_email", "config": {"subject": "How can we help?"}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}, {"source": "b", "target": "c"}, {"source": "c", "target": "d"}, {"source": "d", "target": "e"}]', true, '2026-12-31 11:21:56.702219+07'),
	('cdb8c3ed-54d5-448f-83c4-11b93d5eb7a9', NULL, 'tmpl-appt-reminder', 'Appointment Reminder', 'Text a reminder before a booked appointment.', 'booking', 'calendar', 'appointment.booked', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "wait", "config": {"unit": "days", "amount": 1}}, {"id": "b", "type": "send_sms", "config": {"body": "Reminder: your appointment is tomorrow."}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('ac3b2da5-ca7f-48be-add5-cbd2c3bbef1a', NULL, 'tmpl-review-request', 'Review Request', 'Ask happy won-deal clients for a review.', 'reputation', 'star', 'deal.stage_changed', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "wait", "config": {"unit": "days", "amount": 1}}, {"id": "b", "type": "send_email", "config": {"subject": "Would you leave us a review?"}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('66850d3f-dfcc-4480-9e0d-141583f70ed0', NULL, 'tmpl-cart-abandon', 'Cart Abandonment', 'Recover an abandoned checkout with a nudge.', 'sales', 'cart', 'form.submitted', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "wait", "config": {"unit": "hours", "amount": 1}}, {"id": "b", "type": "send_email", "config": {"subject": "You left something behind"}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('61bfb2a7-32a2-4420-b971-31c645eabb78', NULL, 'tmpl-birthday', 'Birthday Greeting', 'Send a warm message on a contact''s birthday.', 'engagement', 'gift', 'date.scheduled', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "send_email", "config": {"subject": "Happy birthday! 🎉"}}]', '[{"source": "t", "target": "a"}]', true, '2026-12-31 11:21:56.702219+07'),
	('a7e99fe8-301b-416e-b428-62650f21cdbc', NULL, 'tmpl-reengage', 'Re-Engagement', 'Win back contacts tagged cold.', 'engagement', 'refresh', 'tag.added', '{"__hint": "cold"}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "send_email", "config": {"subject": "We miss you"}}, {"id": "b", "type": "wait", "config": {"unit": "days", "amount": 3}}, {"id": "c", "type": "if_else", "config": {"field": "lead_score", "value": 10, "operator": "greater_than"}}, {"id": "d", "type": "internal_notification", "config": {"title": "Re-engaged lead", "targets": ["manager"]}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}, {"source": "b", "target": "c"}, {"source": "c", "target": "d", "sourceHandle": "true"}]', true, '2026-12-31 11:21:56.702219+07'),
	('2259faad-6c64-4cf0-9f85-18e5b406feb8', NULL, 'tmpl-onboarding', 'Client Onboarding', 'Kick off onboarding when a deal is won.', 'ops', 'rocket', 'deal.stage_changed', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "create_task", "config": {"title": "Send onboarding pack", "due_in_days": 1}}, {"id": "b", "type": "internal_notification", "config": {"title": "New client won 🎉", "targets": ["all"]}}, {"id": "c", "type": "send_email", "config": {"subject": "Welcome aboard"}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}, {"source": "b", "target": "c"}]', true, '2026-12-31 11:21:56.702219+07'),
	('c4c8f0f6-2098-48dd-b818-0111e8dd483f', NULL, 'tmpl-noshow', 'No-Show Rebook', 'Rebook a missed appointment.', 'booking', 'clock', 'appointment.no_show', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "send_sms", "config": {"body": "Sorry we missed you — rebook here."}}, {"id": "b", "type": "create_task", "config": {"title": "Follow up on no-show", "due_in_days": 1}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('c2ce234c-8fd7-46a8-ab46-4be7d9128532', NULL, 'tmpl-invoice-chase', 'Invoice Chase', 'Chase an overdue invoice politely.', 'payments', 'receipt', 'payment.failed', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "send_email", "config": {"subject": "Payment reminder"}}, {"id": "b", "type": "wait", "config": {"unit": "days", "amount": 2}}, {"id": "c", "type": "send_sms", "config": {"body": "Friendly reminder about your invoice."}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}, {"source": "b", "target": "c"}]', true, '2026-12-31 11:21:56.702219+07'),
	('a148d5a6-00e7-43c2-a553-26b3cfed5390', NULL, 'tmpl-hot-intent', 'Hot-Intent Alert', 'Alert the team the moment a lead goes hot.', 'sales', 'flame', 'tag.added', '{"__hint": "hot"}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "internal_notification", "config": {"title": "🔥 Hot lead", "targets": ["manager"]}}, {"id": "b", "type": "create_task", "config": {"title": "Call hot lead now", "due_in_days": 0}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('fbb55276-f711-4bb2-b5d8-23b3fc7e13a6', NULL, 'tmpl-newlead-tag', 'New Lead → Tag & Notify', 'Tag and announce every new lead.', 'sales', 'tag', 'contact.created', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "add_tag", "config": {"tag_name": "New Lead"}}, {"id": "b", "type": "internal_notification", "config": {"title": "New lead in", "targets": ["staff"]}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('64c2a98c-4c3c-4353-bc92-9619d64f9fba', NULL, 'tmpl-form-task', 'Form → CRM Task', 'Create a follow-up task from a form submission.', 'ops', 'clipboard', 'form.submitted', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "create_task", "config": {"title": "Review form submission", "due_in_days": 1}}, {"id": "b", "type": "send_email", "config": {"subject": "Thanks for reaching out"}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('586c5111-6eef-493a-b6fb-c5f0137afaf8', NULL, 'tmpl-stage-field', 'Stage Move → Update Field', 'Stamp a field when a deal advances.', 'sales', 'flag', 'deal.stage_changed', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "update_field", "config": {"field": "source", "value": "pipeline"}}]', '[{"source": "t", "target": "a"}]', true, '2026-12-31 11:21:56.702219+07'),
	('5627a4d4-ce9e-4f2f-8a32-e7ffb2496fa8', NULL, 'tmpl-reply-assign', 'Inbound Reply → Assign', 'Assign and alert on an inbound message.', 'inbox', 'inbox', 'message.received', '{}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "internal_notification", "config": {"title": "New reply", "targets": ["staff"]}}, {"id": "b", "type": "create_task", "config": {"title": "Respond to reply", "due_in_days": 0}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07'),
	('a01ad376-1b85-4ab9-9276-8d2e52d55f43', NULL, 'tmpl-vip', 'VIP Tagging Flow', 'Roll out the red carpet for VIP contacts.', 'engagement', 'crown', 'tag.added', '{"__hint": "vip"}', '[{"id": "t", "type": "trigger"}, {"id": "a", "type": "send_email", "config": {"subject": "You''re a VIP ✨"}}, {"id": "b", "type": "create_task", "config": {"title": "Personal VIP outreach", "due_in_days": 2}}]', '[{"source": "t", "target": "a"}, {"source": "a", "target": "b"}]', true, '2026-12-31 11:21:56.702219+07');






INSERT INTO public.workspace_invitations VALUES
	('11bb9108-2614-40a3-afcd-873e5a3c4697', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'sofia@acme.test', 'manager', '3aa030fe3ebc63be729f46fc6282b1cf4e85abe555eb1acda2a9b895a2fb70e8', 'pending', '11111111-1111-1111-1111-111111111111', '2027-01-07 11:21:57.224715+07', NULL, '2026-12-31 11:21:57.224715+07');






INSERT INTO storage.buckets VALUES
	('media', 'media', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('brand', 'brand', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('portal', 'portal', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('public', 'public', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







