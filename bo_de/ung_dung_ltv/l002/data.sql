-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE app_settings, auth.identities, auth.users, categories, chat_read_receipts, chat_user_archives, commission_departments, commission_positions, commission_rates, commission_splits, committee_roles, committee_task_activity, committee_task_logs, committee_task_members, committee_tasks, crm_lead_sources, crm_pipeline_stages, employees, faq_data, flow_edges, flow_plans, flow_snapshots, flow_stage_actions, flow_stages, group_task_template_members, group_task_templates, hr_form_settings, hr_leave_categories, notifications, offset_leaves, overtime_requests, realtime.messages, revenue_activity_logs, sale_types, sales_activities, sales_activity_logs, sales_custom_templates, sales_flows, sales_opportunities, sales_opportunity_items, sales_opportunity_logs, sales_opportunity_members, sales_quota_logs, sales_quotas, sales_revenue_logs, sales_weekly_plans, sil_leaves, sor_canvass_offers, sor_canvasses, sor_condition_status, sor_inclusions, sor_procurement_requests, sor_project_evaluations, sor_purchase_order_links, stage_conditions, storage.buckets, storage.objects, system_audit_logs, system_updates, task_activity, tasks, verification_rate_limits CASCADE;





INSERT INTO auth.identities VALUES
	('00000000-0000-0000-0000-000000000000', 'dev@local.com', '00000000-0000-0000-0000-000000000000', '{"sub": "00000000-0000-0000-0000-000000000000", "email": "dev@local.com"}', 'email', '2026-12-31 11:22:15.996505+07', '2026-12-31 11:22:15.996505+07', '2026-12-31 11:22:15.996505+07', NULL);



INSERT INTO auth.users VALUES
	('00000000-0000-0000-0000-000000000000', 'dev@local.com', '{}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:15.98081+07', '2026-12-31 11:22:15.98081+07', NULL, '2026-12-31 11:22:15.98081+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$jAcGeHC8hvprGilgs5TU4e8IQiLH2wWUayyt0k.4rmf6mt8AGPmwO', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);






INSERT INTO public.employees VALUES
	('00000000-0000-0000-0000-000000000000', '2026-12-31 11:22:15.996846+07', '2026-12-31 11:22:15.996846+07', NULL, 'dev@local.com', 'Local Solo Dev', 'Engineering', NULL, 'Super Admin', false, false, true, false, NULL, NULL, NULL, false, true, 0, NULL, 0, false, false, NULL);












INSERT INTO public.commission_departments VALUES
	('e2d7ac0b-7025-4da4-affb-60c7b490c098', 'sales', 'Sales', 50.000, '2026-12-31 11:22:15.630777+07', '2026-12-31 11:22:15.630777+07'),
	('c4f358c1-c4df-431b-bc2f-f29bd59efe89', 'operations', 'Operations', 25.000, '2026-12-31 11:22:15.630777+07', '2026-12-31 11:22:15.630777+07'),
	('de3fa70a-4e33-4427-ae0d-26a6dc9bd7c5', 'administration', 'Administration', 15.000, '2026-12-31 11:22:15.630777+07', '2026-12-31 11:22:15.630777+07'),
	('1ada1849-6813-4e74-82c1-8d4fc9e429ae', 'human_resources', 'Human Resources', 5.000, '2026-12-31 11:22:15.630777+07', '2026-12-31 11:22:15.630777+07'),
	('1f9f26d7-b0c4-4d0d-b8ba-7319fe3095a9', 'finance_accounting', 'Finance & Accounting', 5.000, '2026-12-31 11:22:15.630777+07', '2026-12-31 11:22:15.630777+07');



INSERT INTO public.commission_positions VALUES
	('2c1f259b-9c2c-4d0d-a1d2-99f4e87ccb1b', 'de3fa70a-4e33-4427-ae0d-26a6dc9bd7c5', 'Department Reserve Fund', 5.000, '2026-12-31 11:22:15.670957+07', '2026-12-31 11:22:15.670957+07'),
	('8ee6452d-91a2-4f11-9953-1b5ee2d6f0a2', '1ada1849-6813-4e74-82c1-8d4fc9e429ae', 'Department Reserve Fund', 5.000, '2026-12-31 11:22:15.670957+07', '2026-12-31 11:22:15.670957+07'),
	('c1f7eadf-a91e-4cf8-b6df-2aa66f4c3645', '1f9f26d7-b0c4-4d0d-b8ba-7319fe3095a9', 'Department Reserve Fund', 5.000, '2026-12-31 11:22:15.670957+07', '2026-12-31 11:22:15.670957+07');



INSERT INTO public.commission_rates VALUES
	('def46162-148a-42fc-a084-dc52bf74782d', 'VAT', 12.000, '2026-01-01', '2026-12-31 11:22:15.630433+07', '2026-12-31 11:22:15.630433+07'),
	('bf3cf535-f230-467e-884c-1dc089730def', 'WITHHOLDING', 8.000, '2026-01-01', '2026-12-31 11:22:15.630433+07', '2026-12-31 11:22:15.630433+07'),
	('bfeea63c-8117-4dc1-a9df-01f1acbc2a52', 'POOL', 1.000, '2026-01-01', '2026-12-31 11:22:15.630433+07', '2026-12-31 11:22:15.630433+07');



INSERT INTO public.commission_splits VALUES
	('68da201c-fe64-49bc-aab4-aad8b0a70a65', 'SSP', 'deal_owner', 80.000, '2026-12-31 11:22:15.639309+07', '2026-12-31 11:22:15.639309+07'),
	('73bb2f3a-5262-40dd-8e66-a512d1058a84', 'SSP', 'sales_director', 20.000, '2026-12-31 11:22:15.639309+07', '2026-12-31 11:22:15.639309+07'),
	('c946e56a-eeeb-449a-b7f6-f08fb75847d1', 'CP', 'deal_owner', 60.000, '2026-12-31 11:22:15.63592+07', '2026-12-31 11:22:15.63592+07'),
	('5222537b-434e-4fe6-8d7e-6aae8fc04887', 'CP', 'supporting_salesperson', 20.000, '2026-12-31 11:22:15.63592+07', '2026-12-31 11:22:15.63592+07'),
	('e5876f65-3500-46d3-86c4-3fcfbdc9a37c', 'CP', 'sales_director', 20.000, '2026-12-31 11:22:15.63592+07', '2026-12-31 11:22:15.63592+07'),
	('c7154427-fb3f-43b2-9ae1-38f76ef2e634', 'STRATEGIC', 'deal_owner', 40.000, '2026-12-31 11:22:15.63592+07', '2026-12-31 11:22:15.63592+07'),
	('5e279537-84a1-47e0-b0e0-074375926a9b', 'STRATEGIC', 'closing_salesperson', 20.000, '2026-12-31 11:22:15.670708+07', '2026-12-31 11:22:15.670708+07'),
	('d72220ea-0f90-45b2-a164-1d3ac86f7949', 'STRATEGIC', 'supporting_salesperson', 20.000, '2026-12-31 11:22:15.63592+07', '2026-12-31 11:22:15.63592+07'),
	('c9cfe24b-0dd7-4cd3-826e-bf38349e020d', 'STRATEGIC', 'sales_director', 20.000, '2026-12-31 11:22:15.63592+07', '2026-12-31 11:22:15.63592+07');






INSERT INTO public.crm_pipeline_stages VALUES
	('LEAD', 'Lead', 10, 'mauve', true, true, true, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('PROPOSAL_SUBMITTED', 'Proposal Submitted', 20, 'blue', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('QUALIFIED', 'Qualified', 30, 'amber', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('BID_SUBMITTED', 'Bid Submitted', 40, 'blue', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('NEGOTIATION', 'Negotiation', 50, 'violet', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('AWARDED', 'Awarded', 60, 'green', true, true, false, true, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('PAYMENT_VERIFICATION', 'Payment Verification', 65, 'amber', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('PO_RECEIVED', 'PO Received', 70, 'green', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('PROJECT_DELIVERY', 'Project Delivery', 80, 'orange', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('COLLECTION', 'Collection', 90, 'orange', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('CLOSED_WON', 'Closed Won', 100, 'green', true, true, false, false, true, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('RETENTION', 'Retention', 110, 'violet', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('CLOSED_LOST', 'Closed Lost', 120, 'red', true, true, false, false, false, true, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', false),
	('FOR_BIDDING', 'For Bidding', 35, 'amber', true, true, false, false, false, false, '2026-12-31 11:22:15.650432+07', '2026-12-31 11:22:15.650432+07', true);



INSERT INTO public.sale_types VALUES
	('59a3ca35-614e-4ce5-8e86-aacb5b811e04', 'Standard Pipeline', NULL, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', NULL);



INSERT INTO public.sales_flows VALUES
	('6a8be979-83c5-40d5-935c-df31767e852b', '59a3ca35-614e-4ce5-8e86-aacb5b811e04', 'draft', '68eddab2-6e71-48ed-a8ed-37d963c5ba22', NULL, NULL, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07');



INSERT INTO public.flow_stages VALUES
	('50d47ad4-9b73-43e0-b3a1-47ef1b541036', '6a8be979-83c5-40d5-935c-df31767e852b', 'Lead', 10, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('7286f776-d4d2-419d-8cec-38ed084be0b4', '6a8be979-83c5-40d5-935c-df31767e852b', 'Proposal Submitted', 20, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('460e2e2c-f94f-4c79-824c-914bd0e39fde', '6a8be979-83c5-40d5-935c-df31767e852b', 'Qualified', 30, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('79b5c5e9-427a-41b7-8105-cd7bef173ae8', '6a8be979-83c5-40d5-935c-df31767e852b', 'For Bidding', 35, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('901a33ad-2834-4eee-8bc4-fb62ba05a60c', '6a8be979-83c5-40d5-935c-df31767e852b', 'Bid Submitted', 40, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('fa41c633-c404-49f8-8f67-d7be6f30d603', '6a8be979-83c5-40d5-935c-df31767e852b', 'Negotiation', 50, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('48595ee3-1382-4619-b0ad-c041b1107ea0', '6a8be979-83c5-40d5-935c-df31767e852b', 'Awarded', 60, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('661a08dd-de29-46cf-a3fb-04b8548add48', '6a8be979-83c5-40d5-935c-df31767e852b', 'Payment Verification', 65, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('f00cfd69-cf3f-4410-80ad-fba235382741', '6a8be979-83c5-40d5-935c-df31767e852b', 'PO Received', 70, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('63c42f5e-1bfd-4e9a-a846-c15f19f6548e', '6a8be979-83c5-40d5-935c-df31767e852b', 'Project Delivery', 80, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('c465de9d-bc61-4ef1-94c5-d0e748a71e56', '6a8be979-83c5-40d5-935c-df31767e852b', 'Collection', 90, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('68eddab2-6e71-48ed-a8ed-37d963c5ba22', '6a8be979-83c5-40d5-935c-df31767e852b', 'Closed Won', 100, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('e122304b-4d68-46dd-bab0-f78bd537b650', '6a8be979-83c5-40d5-935c-df31767e852b', 'Retention', 110, false, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL),
	('cf407ada-4648-4a3d-8133-c011bd2ee1fe', '6a8be979-83c5-40d5-935c-df31767e852b', 'Closed Lost', 120, true, '2026-12-31 11:22:15.711428+07', '2026-12-31 11:22:15.711428+07', 0, 0, NULL, NULL);





















INSERT INTO public.crm_lead_sources VALUES
	('LGU', 'LGU', true, '2026-12-31 11:22:15.583952+07'),
	('NGA', 'NGA', true, '2026-12-31 11:22:15.583952+07'),
	('GOCC', 'GOCC', true, '2026-12-31 11:22:15.583952+07'),
	('BFP', 'BFP', true, '2026-12-31 11:22:15.583952+07'),
	('PNP', 'PNP', true, '2026-12-31 11:22:15.583952+07'),
	('MIL', 'MIL', true, '2026-12-31 11:22:15.583952+07'),
	('DRRM', 'DRRM', true, '2026-12-31 11:22:15.583952+07'),
	('CORPORATE', 'Corporate', true, '2026-12-31 11:22:15.583952+07'),
	('REFERRAL', 'Referral', true, '2026-12-31 11:22:15.583952+07'),
	('WEBSITE', 'Website', true, '2026-12-31 11:22:15.583952+07'),
	('FACEBOOK', 'Facebook', true, '2026-12-31 11:22:15.583952+07'),
	('TIKTOK', 'TikTok', true, '2026-12-31 11:22:15.583952+07'),
	('SHOPEE', 'Shopee', true, '2026-12-31 11:22:15.583952+07'),
	('LAZADA', 'Lazada', true, '2026-12-31 11:22:15.583952+07'),
	('EXHIBITION', 'Exhibition', true, '2026-12-31 11:22:15.583952+07'),
	('REPEAT_CLIENT', 'Repeat Client', true, '2026-12-31 11:22:15.583952+07');






INSERT INTO public.flow_edges VALUES
	('cbab218d-1239-4fbc-8e74-98779b96b35a', '6a8be979-83c5-40d5-935c-df31767e852b', '50d47ad4-9b73-43e0-b3a1-47ef1b541036', '7286f776-d4d2-419d-8cec-38ed084be0b4', '2026-12-31 11:22:15.711428+07'),
	('81888b24-55ee-4478-883e-99075c29bc31', '6a8be979-83c5-40d5-935c-df31767e852b', '7286f776-d4d2-419d-8cec-38ed084be0b4', '460e2e2c-f94f-4c79-824c-914bd0e39fde', '2026-12-31 11:22:15.711428+07'),
	('a19bc477-bc1b-4e9b-b5b2-9ad22696da19', '6a8be979-83c5-40d5-935c-df31767e852b', '460e2e2c-f94f-4c79-824c-914bd0e39fde', '79b5c5e9-427a-41b7-8105-cd7bef173ae8', '2026-12-31 11:22:15.711428+07'),
	('91aaf54d-7216-44f6-9213-097d938aeb00', '6a8be979-83c5-40d5-935c-df31767e852b', '79b5c5e9-427a-41b7-8105-cd7bef173ae8', '901a33ad-2834-4eee-8bc4-fb62ba05a60c', '2026-12-31 11:22:15.711428+07'),
	('a6ea099b-8253-4b01-9d21-f04faef759df', '6a8be979-83c5-40d5-935c-df31767e852b', '901a33ad-2834-4eee-8bc4-fb62ba05a60c', 'fa41c633-c404-49f8-8f67-d7be6f30d603', '2026-12-31 11:22:15.711428+07'),
	('e8db9241-1a4d-4ae8-9ab4-83eb7d8ac386', '6a8be979-83c5-40d5-935c-df31767e852b', 'fa41c633-c404-49f8-8f67-d7be6f30d603', '48595ee3-1382-4619-b0ad-c041b1107ea0', '2026-12-31 11:22:15.711428+07'),
	('604777d5-afad-487d-b94f-d28d3612a70e', '6a8be979-83c5-40d5-935c-df31767e852b', '48595ee3-1382-4619-b0ad-c041b1107ea0', '661a08dd-de29-46cf-a3fb-04b8548add48', '2026-12-31 11:22:15.711428+07'),
	('24f1c4f3-b3f5-45a4-96bb-afd8ff92758b', '6a8be979-83c5-40d5-935c-df31767e852b', '661a08dd-de29-46cf-a3fb-04b8548add48', 'f00cfd69-cf3f-4410-80ad-fba235382741', '2026-12-31 11:22:15.711428+07'),
	('6de58735-1736-434a-9a06-c9f342d3d03a', '6a8be979-83c5-40d5-935c-df31767e852b', 'f00cfd69-cf3f-4410-80ad-fba235382741', '63c42f5e-1bfd-4e9a-a846-c15f19f6548e', '2026-12-31 11:22:15.711428+07'),
	('f06d8549-538c-431f-adae-d335690b541f', '6a8be979-83c5-40d5-935c-df31767e852b', '63c42f5e-1bfd-4e9a-a846-c15f19f6548e', 'c465de9d-bc61-4ef1-94c5-d0e748a71e56', '2026-12-31 11:22:15.711428+07'),
	('3d21a3ea-0f44-4a73-9297-29ab220907de', '6a8be979-83c5-40d5-935c-df31767e852b', 'c465de9d-bc61-4ef1-94c5-d0e748a71e56', '68eddab2-6e71-48ed-a8ed-37d963c5ba22', '2026-12-31 11:22:15.711428+07'),
	('4dc8fd67-3ee5-4037-a3ff-9d8af7f51e76', '6a8be979-83c5-40d5-935c-df31767e852b', '68eddab2-6e71-48ed-a8ed-37d963c5ba22', 'e122304b-4d68-46dd-bab0-f78bd537b650', '2026-12-31 11:22:15.711428+07'),
	('99b682a1-61f2-440b-a365-17bbeb2a205d', '6a8be979-83c5-40d5-935c-df31767e852b', 'e122304b-4d68-46dd-bab0-f78bd537b650', 'cf407ada-4648-4a3d-8133-c011bd2ee1fe', '2026-12-31 11:22:15.711428+07');















INSERT INTO public.hr_form_settings VALUES
	(1, '', '', '', '201', '2026-12-31 11:22:15.925439+07');



INSERT INTO public.hr_leave_categories VALUES
	('4562262b-f5c8-4265-b303-f0f791e03555', 'Sick Leave', true, 1, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('a8588a37-883e-4ab3-b768-30f8d3b8fb73', 'Vacation Leave', true, 2, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('b2a6e41b-351f-4b7c-892b-4bd2b1a3b680', 'Maternity Leave', true, 3, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('db5485a4-728e-497c-ac8d-8628712e6b90', 'Paternity Leave', true, 4, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('7a23d799-2fa0-4dff-a876-e94838eb0bd4', 'Bereavement Leave', true, 5, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('2229b616-e9a0-4a45-b3df-13aa2abadb26', 'Emergency Leave', true, 6, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('847ff76d-4a26-4958-9d95-da930e73ac8b', 'Solo Parent Leave', true, 7, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('f0e15603-f246-4349-bdfe-fe402629e45b', 'Magna Carta for Women', true, 8, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07'),
	('31f3bc2a-ce0b-426b-9210-4815d0dd5012', 'VAWC Leave', true, 9, '2026-12-31 11:22:15.960433+07', '2026-12-31 11:22:15.960433+07');


























































































INSERT INTO storage.buckets VALUES
	('signatures', 'signatures', NULL, false, false, 204800, '{image/png}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.categories_id_seq', 1, false);



SELECT pg_catalog.setval('public.sales_activities_id_seq', 1, false);



SELECT pg_catalog.setval('public.sales_quotas_id_seq', 1, false);



SELECT pg_catalog.setval('public.sales_revenue_logs_id_seq', 1, false);



SELECT pg_catalog.setval('public.sales_weekly_plans_id_seq', 1, false);




