-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE ai_logs, audit_logs, auth.identities, auth.users, automation_settings, cases, client_integration_secrets, client_integrations, companies, company_data_sources_log, company_data_suggestions, company_open_data_query_logs, documents, email_events, email_queue, external_mappings, fiscal_obligations, holded_demos, holded_mcp_connections, holded_mcp_events, holded_sync_jobs, integration_sync_events, kia_auditor_reviews, kia_auditor_rule_results, kia_behavior_anomalies, kia_decision_logs, kia_feedback, kia_financial_reports, kia_health_check_results, kia_health_runs, kia_memories, kia_sessions, leads, messages, newsletter_subscribers, orders, profile_companies, profiles, quote_templates, quotes, realtime.messages, review_requests, reviews, saas_leads, security_alerts, storage.buckets, storage.objects, stripe_processed_events, subscriptions, tenant_integration_secrets, tenants, viability_assessments, whatsapp_conversations CASCADE;











INSERT INTO public.tenants VALUES
	('884bb1ab-fc5e-4a94-871e-5b2e78227e2d', 'expert', 'EXPERT Consulting', 'expertconsulting.es', 'enterprise', '{"brand_color": "#0D1B2A", "support_email": "soy@expertconsulting.es", "holded_enabled": true, "whatsapp_enabled": true, "kia_copilot_enabled": true}', true, '2026-12-31 11:22:03.667034+07', '2026-12-31 11:22:03.667034+07');












INSERT INTO public.automation_settings VALUES
	('case.pendiente_cliente', true, '2026-12-31 11:22:03.67806+07'),
	('case.en_revision', true, '2026-12-31 11:22:03.67806+07'),
	('case.listo_para_presentar', true, '2026-12-31 11:22:03.67806+07'),
	('case.presentado', true, '2026-12-31 11:22:03.67806+07'),
	('case.finalizado', true, '2026-12-31 11:22:03.67806+07'),
	('case.review_request', true, '2026-12-31 11:22:03.67806+07'),
	('admin.daily_summary', true, '2026-12-31 11:22:03.67806+07');







































































































































INSERT INTO storage.buckets VALUES
	('client-documents', 'client-documents', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('avatars', 'avatars', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('public-assets', 'public-assets', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.ai_logs_id_seq', 1, false);



SELECT pg_catalog.setval('public.audit_logs_id_seq', 1, false);



SELECT pg_catalog.setval('public.email_events_id_seq', 1, false);




