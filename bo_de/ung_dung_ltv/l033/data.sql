-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE activity, auth.identities, auth.users, contacts, document_versions, documents, email_logs, favorites, folders, invitations, notes, organizations, profiles, realtime.messages, recent_views, rows, shares, sheet_columns, sheet_share_links, sheet_template_versions, sheet_templates, sheet_views, sheets, storage.buckets, storage.objects, workspaces CASCADE;











INSERT INTO public.organizations VALUES
	('00000000-0000-0000-0000-000000000001', 'Default Organization', '2026-12-31 11:22:02.236497+07');












INSERT INTO public.sheet_templates VALUES
	('10000000-0000-0000-0000-000000000001', NULL, 'system', 'blank', 'Blank', 'Single primary text column.', NULL, 1, '2026-12-31 11:22:02.195877+07', '2026-12-31 11:22:02.195877+07'),
	('10000000-0000-0000-0000-000000000002', NULL, 'system', 'tenant_prospect_list', 'Tenant Prospect List', 'CRE tenant prospecting grid with company, contact, status, use, website, and comments.', NULL, 1, '2026-12-31 11:22:02.195877+07', '2026-12-31 11:22:02.195877+07'),
	('10000000-0000-0000-0000-000000000003', NULL, 'system', 'deal_tracker', 'Deal Tracker', 'CRE deal tracking with address, pricing, and stage.', NULL, 1, '2026-12-31 11:22:02.195877+07', '2026-12-31 11:22:02.195877+07'),
	('10000000-0000-0000-0000-000000000004', NULL, 'system', 'contact_database', 'Contact Database', 'Org contact grid template for people records.', NULL, 1, '2026-12-31 11:22:02.195877+07', '2026-12-31 11:22:02.195877+07');













































INSERT INTO public.sheet_template_versions VALUES
	('90854ec0-efdf-457a-8e39-eea9e9c6f058', '10000000-0000-0000-0000-000000000001', 1, '[{"key": "name", "type": "text", "label": "Name", "width": null, "config": {}, "position": 0, "is_pinned": true, "is_primary": true}]', NULL, '2026-12-31 11:22:02.196209+07'),
	('1dd2f1c0-2f2d-419a-a1c4-7650c97510da', '10000000-0000-0000-0000-000000000002', 1, '[{"key": "company", "type": "text", "label": "Company", "width": null, "config": {}, "position": 0, "is_pinned": true, "is_primary": true}, {"key": "contact", "type": "contact", "label": "Contact", "width": null, "config": {}, "position": 1, "is_pinned": true, "is_primary": false}, {"key": "status", "type": "select", "label": "Status", "width": null, "config": {"options": [{"color": "#6b7280", "label": "Researching", "value": "researching"}, {"color": "#3b82f6", "label": "Contacted", "value": "contacted"}, {"color": "#22c55e", "label": "Interested", "value": "interested"}, {"color": "#ef4444", "label": "Passed", "value": "passed"}, {"color": "#8b5cf6", "label": "Closed", "value": "closed"}]}, "position": 2, "is_pinned": true, "is_primary": false}, {"key": "use", "type": "text", "label": "Use", "width": null, "config": {}, "position": 3, "is_pinned": false, "is_primary": false}, {"key": "website", "type": "url", "label": "Website", "width": null, "config": {}, "position": 4, "is_pinned": false, "is_primary": false}, {"key": "comments", "type": "long_text", "label": "Comments", "width": null, "config": {}, "position": 5, "is_pinned": false, "is_primary": false}]', NULL, '2026-12-31 11:22:02.196209+07'),
	('e9367d99-35cb-4616-8008-3b2cf5c75097', '10000000-0000-0000-0000-000000000003', 1, '[{"key": "address", "type": "text", "label": "Address", "width": null, "config": {}, "position": 0, "is_pinned": true, "is_primary": true}, {"key": "purchase_price", "type": "currency", "label": "Purchase Price", "width": null, "config": {"currency": "USD"}, "position": 1, "is_pinned": true, "is_primary": false}, {"key": "ppsf", "type": "currency", "label": "PPSF", "width": null, "config": {"currency": "USD"}, "position": 2, "is_pinned": false, "is_primary": false}, {"key": "nnn", "type": "text", "label": "NNN", "width": null, "config": {}, "position": 3, "is_pinned": false, "is_primary": false}, {"key": "stage", "type": "select", "label": "Stage", "width": null, "config": {"options": [{"color": "#6b7280", "label": "Lead", "value": "lead"}, {"color": "#3b82f6", "label": "Under Contract", "value": "under_contract"}, {"color": "#22c55e", "label": "Closed", "value": "closed"}, {"color": "#ef4444", "label": "Dead", "value": "dead"}]}, "position": 4, "is_pinned": false, "is_primary": false}]', NULL, '2026-12-31 11:22:02.196209+07'),
	('8a7a7a76-6ba6-4ae1-bab9-b8e0a4b03382', '10000000-0000-0000-0000-000000000004', 1, '[{"key": "first_name", "type": "text", "label": "First Name", "width": null, "config": {}, "position": 0, "is_pinned": true, "is_primary": true}, {"key": "last_name", "type": "text", "label": "Last Name", "width": null, "config": {}, "position": 1, "is_pinned": true, "is_primary": false}, {"key": "email", "type": "email", "label": "Email", "width": null, "config": {}, "position": 2, "is_pinned": false, "is_primary": false}, {"key": "phone", "type": "phone", "label": "Phone", "width": null, "config": {}, "position": 3, "is_pinned": false, "is_primary": false}, {"key": "title", "type": "text", "label": "Title", "width": null, "config": {}, "position": 4, "is_pinned": false, "is_primary": false}, {"key": "company", "type": "text", "label": "Company", "width": null, "config": {}, "position": 5, "is_pinned": false, "is_primary": false}]', NULL, '2026-12-31 11:22:02.196209+07');









INSERT INTO storage.buckets VALUES
	('documents', 'documents', NULL, false, false, 26214400, '{application/pdf,application/msword,application/vnd.openxmlformats-officedocument.wordprocessingml.document,application/vnd.ms-excel,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,image/png,image/jpeg}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







