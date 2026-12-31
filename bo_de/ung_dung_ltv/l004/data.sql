-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE announcements, auth.identities, auth.users, badge_definitions, bounties, bounty_claims, bounty_comments, calendar_event_attendees, calendar_events, cohort_applications, cohort_content, cohort_participants, cohort_partners, cohorts, dao_blog_posts, dao_memberships, email_referrals, entitlements, feedback_items, forum_comments, forum_posts, forum_spaces, guild_grimoire_note_tags, guild_grimoire_notes, guild_grimoire_tags, integration_outbox, looking_for_listings, module_data, module_keys, module_request_votes, module_requests, modules, poll_eligibility_rules, poll_options, poll_votes, polls, portal_event_consumptions, portal_events, profiles, realtime.messages, relationship_crm_accounts, relationship_crm_contacts, relationship_crm_interactions, relationship_crm_tasks, role_catalog, showcase_posts, skill_catalog, storage.buckets, storage.objects, timeline_entries, user_badges, user_notification_preferences, user_roles CASCADE;











INSERT INTO public.announcements VALUES
	('1d85686c-c999-424a-9347-251a7fcdfe4f', 'Cohort kickoff call', 'Join the kickoff call this Friday at 10am PT. Bring your module ideas.', 'published', 'public', NULL, '2026-01-10 01:00:00+07', '2026-01-11 01:00:00+07', NULL, '2026-12-31 11:22:28.04247+07', '2026-12-31 11:22:28.04247+07'),
	('2756d0fa-5cec-4080-a682-2d96fb37f4a8', 'Host sync', 'Hosts: review onboarding progress and role assignments after standup.', 'published', 'host', NULL, '2026-01-13 02:00:00+07', NULL, NULL, '2026-12-31 11:22:28.04247+07', '2026-12-31 11:22:28.04247+07'),
	('e7bbf135-3982-4aed-b67c-a3b0b692433f', 'Claim your lane', 'Add your module entry to the registry so it shows up on the portal.', 'published', 'authenticated', NULL, NULL, NULL, NULL, '2026-12-31 11:22:28.04247+07', '2026-12-31 11:22:28.04247+07');



INSERT INTO public.badge_definitions VALUES
	('grimoire-first-note', 'First Grimoire Note', 'Awarded for publishing your first Guild Grimoire note.', NULL, 200, true, '2026-12-31 11:22:27.989937+07', '2026-12-31 11:22:27.989937+07');


















INSERT INTO public.cohort_applications VALUES
	('11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'I want to build with the cohort and learn how RaidGuild ships.', 'Ship a cohort project and build long-term collaborators.', '6-8 hours/week', 'Dev + ops', 'https://github.com/example/project', 'submitted', 'pending', NULL, 'unpaid', '2026-12-29 11:22:27.836535+07', '2026-12-31 11:22:27.836535+07', '2026-12-31 11:22:27.836535+07'),
	('22222222-2222-2222-2222-222222222222', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Looking to contribute design and UX to cohort projects.', 'Join a small team and build a strong portfolio.', '4-6 hours/week', 'Design', NULL, 'approved', 'complete', 'guild', 'unpaid', '2026-12-26 11:22:27.836535+07', '2026-12-31 11:22:27.836535+07', '2026-12-31 11:22:27.836535+07');



INSERT INTO public.cohorts VALUES
	('c1000000-0000-0000-0000-000000000010', 'Cohort X', 'archived', NULL, NULL, '2026-12-31 11:22:27.990708+07', '2026-12-31 11:22:27.992917+07', 'Dust and mudd.', NULL, 'cohort-x'),
	('c1000000-0000-0000-0000-000000000011', 'Cohort XI', 'archived', '2025-12-01 07:00:00+07', '2025-12-31 07:00:00+07', '2026-12-31 11:22:27.990708+07', '2026-12-31 11:22:27.992917+07', 'x402 facilitators.', NULL, 'cohort-xi'),
	('c1000000-0000-0000-0000-000000000012', 'Cohort XII', 'archived', '2026-01-01 07:00:00+07', '2026-01-31 07:00:00+07', '2026-12-31 11:22:27.990708+07', '2026-12-31 11:22:27.992917+07', 'x402 usecase exploration sprint.', NULL, 'cohort-xii'),
	('c1000000-0000-0000-0000-000000000013', 'Cohort XIII', 'active', '2026-02-01 07:00:00+07', '2026-02-28 07:00:00+07', '2026-12-31 11:22:27.990708+07', '2026-12-31 11:22:27.992917+07', 'Agents, Assistants and Automations. Working with OpenClaw.', NULL, 'cohort-xiii'),
	('c1000000-0000-0000-0000-000000000014', 'Cohort XIV', 'upcoming', '2026-03-02 07:00:00+07', NULL, '2026-12-31 11:22:27.990708+07', '2026-12-31 11:22:27.992917+07', 'Real World AI Automation and distributed systems.', NULL, 'cohort-xiv');



INSERT INTO public.cohort_content VALUES
	('c1000000-0000-0000-0000-000000000010', '[]', '[{"name": "Dust and mudd", "description": "Cohort X theme exploration track."}]', '[{"type": "theme", "title": "Dust and mudd"}, {"url": "https://youtu.be/MUjxvYTf8qg", "type": "video", "title": "Demo"}]', '[{"body": "Dust and mudd.", "title": "Theme"}]', '2026-12-31 11:22:27.990831+07', '2026-12-31 11:22:27.990831+07'),
	('c1000000-0000-0000-0000-000000000011', '[]', '[{"name": "x402 Dashboard", "description": "Hosted dashboard implementation for x402 facilitators."}, {"name": "oneclick x402 facilitator deploy", "description": "One-click deployment flow for x402 facilitator tooling."}]', '[{"url": "https://github.com/raid-guild/cohort10-next-x402-dashboard", "type": "repo", "title": "x402 Dashboard (repo)"}, {"url": "https://github.com/raid-guild/x402-facilitator-go", "type": "repo", "title": "oneclick x402 facilitator deploy (repo)"}, {"url": "https://hackmd.io/@Dekan/S1eLO2ryF-g", "type": "doc", "title": "Resources and Brown bags"}, {"url": "https://www.youtube.com/watch?v=3f7kPqBk5t8", "type": "video", "title": "Demos"}]', '[{"body": "x402 facilitators.", "title": "Theme"}]', '2026-12-31 11:22:27.990831+07', '2026-12-31 11:22:27.990831+07'),
	('c1000000-0000-0000-0000-000000000012', '[]', '[{"name": "x402 product", "description": "x402 use-case exploration sprint project repo."}]', '[{"url": "https://github.com/raid-guild/x402-product", "type": "repo", "title": "x402 product (repo)"}, {"url": "https://youtu.be/RjfpDlzdnbk", "type": "video", "title": "Resources and Brown bags"}, {"url": "https://youtu.be/O4gtGkGpSbU", "type": "video", "title": "Demos"}]', '[{"body": "x402 usecase exploration sprint.", "title": "Theme"}]', '2026-12-31 11:22:27.990831+07', '2026-12-31 11:22:27.990831+07'),
	('c1000000-0000-0000-0000-000000000013', '[]', '[{"name": "cohort-portal-spike", "description": "Agent/assistant automation spike for cohort operations."}]', '[{"url": "https://github.com/raid-guild/cohort-portal-spike", "type": "repo", "title": "cohort-portal-spike (repo)"}, {"url": "https://youtu.be/GFjE9QOn0lE", "type": "video", "title": "Resources and Brown bags"}]', '[{"body": "Agents, Assistants and Automations.", "title": "Theme"}, {"body": "Working with OpenClaw.", "title": "Focus"}]', '2026-12-31 11:22:27.990831+07', '2026-12-31 11:22:27.990831+07'),
	('c1000000-0000-0000-0000-000000000014', '[{"day": 1, "date": "2026-03-02", "agenda": "Kickoff (Monday)."}]', '[]', '[{"url": "https://pinata.cloud/", "type": "sponsor", "title": "Sponsor: Pinata"}]', '[{"body": "Real World AI Automation and distributed systems.", "title": "Theme"}]', '2026-12-31 11:22:27.990831+07', '2026-12-31 11:22:27.990831+07');















INSERT INTO public.profiles VALUES
	(NULL, 'dekanbrown', 'Dekan Brown', 'Builder at RaidGuild. Shipping cohort infrastructure and onboarding flows.', 'https://example.com/avatars/dekan.png', NULL, 'dekan@example.com', '[{"url": "https://example.com", "label": "Website"}, {"url": "https://warpcast.com/dekan", "label": "Farcaster"}]', '[{"id": "cohort-x", "role": "host", "year": 2026}]', '{"Account Manager",Community,Marketing}', '{Cleric}', 'Portland, OR', '{"telegram": "dekanbrown", "farcaster": "dekan"}', '2026-12-31 11:22:28.041954+07', '2026-12-31 11:22:28.041954+07'),
	(NULL, 'lanelead', 'Lane Lead', 'Leading onboarding lane. Focused on profile signup and roster automation.', 'https://example.com/avatars/lanelead.png', '0x0000000000000000000000000000000000000000', NULL, '[{"url": "https://example.com/onboarding", "label": "Onboarding Module"}]', '[{"id": "cohort-x", "role": "lane-lead", "year": 2026}]', '{Design,"UX/User Testing","Project Manager"}', '{Archer}', 'Remote', '{"telegram": "lanelead"}', '2026-12-31 11:22:28.041954+07', '2026-12-31 11:22:28.041954+07'),
	(NULL, 'raiderdev', 'Raider Dev', 'Full-stack dev building module integrations.', 'https://example.com/avatars/raiderdev.png', NULL, NULL, '[{"url": "https://github.com/raiderdev", "label": "GitHub"}, {"url": "https://example.com/projects", "label": "Projects"}]', '[{"id": "cohort-x", "role": "builder", "year": 2026}]', '{"Frontend Dev","Backend Dev",DevOps}', '{Warrior}', 'Remote', '{"email": "raiderdev@example.com"}', '2026-12-31 11:22:28.041954+07', '2026-12-31 11:22:28.041954+07');

















































































INSERT INTO public.role_catalog VALUES
	('Archer', 'Design', 'For specialists in graphic design, illustration, and visual arts.', 'builder'),
	('Druid', 'Data Science/Analytics', 'For those skilled in research, SEO, and data analysis.', 'builder'),
	('Paladin', 'Backend Dev', 'For developers focused on backend languages like Java, Python, or Node.js.', 'builder'),
	('Necromancer', 'DevOps', 'For experts in technical configuration and optimization.', 'builder'),
	('Ranger', 'UX/User Testing', 'For those who specialize in user experience and usability testing.', 'builder'),
	('Warrior', 'Frontend Dev', 'For frontend specialists skilled in React, CSS, HTML, or similar tech.', 'builder'),
	('Wizard', 'Smart Contracts', 'For those skilled in Solidity, Vyper, and other smart contract languages.', 'builder'),
	('Cleric', 'Account Manager', 'For hybrid communicators or project managers.', 'builder'),
	('Hunter', 'BizDev', 'For business development and sales strategists.', 'builder'),
	('Monk', 'Project Manager', 'For managers skilled in budgeting, planning, and documentation.', 'builder'),
	('Mystic Alchemist', 'DAO Consultant', 'For DAO experts and consultants.', 'builder'),
	('Apprentice', 'New Applicants', 'For those applying to join the DAO, marking them as apprentices.', 'support'),
	('Angry Dwarf', 'Treasury', 'For those with skills in accounting, finance, and treasury management.', 'support'),
	('Bard', 'Marketing', 'For members who excel in marketing, social media, and community growth.', 'support'),
	('Rogue', 'Legal', 'For legal advisors and analysts.', 'support'),
	('Scribe', 'Content Creator', 'For media creators skilled in writing, podcasting, and video production.', 'support'),
	('Tavern Keeper', 'Community', 'For those managing community relations and activities.', 'support'),
	('Healer', 'Internal Ops', 'For internal operations managers focused on Guild logistics.', 'support');






INSERT INTO public.skill_catalog VALUES
	('Design', 'builder'),
	('Data Science/Analytics', 'builder'),
	('Backend Dev', 'builder'),
	('DevOps', 'builder'),
	('UX/User Testing', 'builder'),
	('Frontend Dev', 'builder'),
	('Smart Contracts', 'builder'),
	('Account Manager', 'builder'),
	('BizDev', 'builder'),
	('Project Manager', 'builder'),
	('DAO Consultant', 'builder'),
	('New Applicants', 'support'),
	('Treasury', 'support'),
	('Marketing', 'support'),
	('Legal', 'support'),
	('Content Creator', 'support'),
	('Community', 'support'),
	('Internal Ops', 'support');


















INSERT INTO storage.buckets VALUES
	('avatars', 'avatars', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('modules', 'modules', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.integration_outbox_id_seq', 1, false);




