-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE access_requests, app_preferences, audit_events, auth.identities, auth.users, conflict_severity_snapshots, crisis_alerts, demo_session_claims, escalation_alerts, institutions, interventions, invites, issuer_groups, ledger_proposal_votes, ledger_proposals, match_queue, matchmaking_sweep_runs, messages, moderation_audit_log, moderators, outcome_approvals, outcome_records, participants, profiles, realtime.messages, retention_cleanup_runs, roles, sentiment_metrics, session_analysis, session_inputs, session_messages, sessions, squad_members, squads, storage.buckets, storage.objects, user_notification_prefs, user_roles, users, verification_requests, verified_attributes, waitlist_signups, workspaces, zk_proof_submissions CASCADE;























INSERT INTO public.conflict_severity_snapshots VALUES
	('b0000000-0000-4000-8000-000000000001', 'demo-na', '2026-12-24 04:22:32.303202+07', '2026-12-31 04:22:32.303202+07', '2026-12-31 03:22:32.303202+07', 42, 'green', 35, 40, 30, 25, 20, 15, '{"rollups": {}, "version": 1}', '[{"theme": "coordination", "weight": 0.4}, {"theme": "resource_fairness", "weight": 0.3}]', 2, 120, false, '2026-12-31 04:22:32.303202+07'),
	('b0000000-0000-4000-8000-000000000002', 'demo-eu', '2026-12-24 04:22:32.303202+07', '2026-12-31 04:22:32.303202+07', '2026-12-31 03:52:32.303202+07', 78, 'yellow', 72, 80, 65, 70, 75, 68, '{"rollups": {}, "version": 1}', '[{"theme": "ingroup_outgroup", "weight": 0.55}]', 1, 45, true, '2026-12-31 04:22:32.303202+07'),
	('b0000000-0000-4000-8000-000000000003', 'demo-mena', '2026-12-28 04:22:32.303202+07', '2026-12-31 04:22:32.303202+07', '2026-12-31 04:12:32.303202+07', 88, 'red', 85, 90, 78, 82, 88, 80, '{"rollups": {}, "version": 1}', '[{"theme": "violence_normalization", "weight": 0.62}, {"theme": "escalation_velocity", "weight": 0.41}]', 3, 210, true, '2026-12-31 04:22:32.303202+07');



INSERT INTO public.squads VALUES
	('c0000000-0000-4000-8000-000000000001', 'Dev CSI demo squad (seed)', 'active', '2026-12-31 04:22:32.302754+07', '2027-12-31 04:22:32.302754+07', 'akTrGGq4fQ7ERYNUKDqIRJxKNKKMGXnfZC26ldQ3T7w=', NULL, NULL, 'waiting', '2026-12-31 04:22:32.302754+07', NULL, 1200000, 1800000, 4, 8);









INSERT INTO public.escalation_alerts VALUES
	('d0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'demo-eu', 78, 'yellow', '2026-12-31 04:02:32.303761+07', 'Route to on-call mediator; offer de-escalation prompt in squad.', 'b0000000-0000-4000-8000-000000000002', '{"seed": true}', '2026-12-31 04:22:32.303761+07');


















INSERT INTO public.ledger_proposals VALUES
	('cbd6360e-a1b6-4850-8d4f-b82b70030e03', 'demo-proposal-001', 'Civilian protection protocols — displacement corridor', 'Reduce civilian harm and miscoordination during corridor movements in a mixed-control zone.', '["Corridor coordinators establish a neutral coordination frequency and a single written chain of custody for corridor access before any movement windows open.", "Corridor stewards post visible de-escalation markers at agreed intervals; if any marker is contested, all crossings pause for 15 minutes while the channel resolves the incident.", "Displaced civilians are routed through three pre-cleared nodes only; no ad-hoc detours occur without unanimous squad sign-off on the shared channel."]', '{Climate,Displacement}', 'published', '2026-03-18 19:00:00+07', NULL, 'ledger:root=0x7f3a…c91d · session_ref=demo-session-001 · anon_set=Semaphore:v3-demo', '2026-12-31 04:22:31.978071+07', '{}');







































INSERT INTO public.roles VALUES
	('f7601f6e-0c66-4b1f-b320-7a21308764cb', 'super_admin', 'Super Admin', 'Full system access'),
	('4a8dcfbd-8e9a-4adc-9998-4dd7a54583a6', 'institution_admin', 'Institution Admin', 'Manages an institution and its workspaces'),
	('ddb3316b-34ec-4bee-9990-8041d98efd46', 'facilitator', 'Facilitator', 'Runs sessions and manages participants'),
	('eab542a9-1d8b-4bcd-adf3-3220a2e83719', 'mediator', 'Mediator', 'Active conflict intervention specialist'),
	('41c2ddea-81e4-4d61-b076-50916787b17f', 'analyst', 'Analyst', 'Read-only analytics and reporting'),
	('eb24b889-bc6b-4a69-830e-29c3683e2212', 'participant', 'Participant', 'Enrolled dialogue participant'),
	('3d268d18-e742-4d42-a2e7-0ba4838d0eee', 'observer', 'Observer', 'Read-only approved observer');













































SELECT pg_catalog.setval('public.matchmaking_sweep_runs_id_seq', 1, false);



SELECT pg_catalog.setval('public.retention_cleanup_runs_id_seq', 1, false);




