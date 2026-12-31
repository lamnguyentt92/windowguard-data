-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE audit_logs, auth.identities, auth.users, case_documents, case_messages, case_status_history, cases, client_contacts, clients, consent_records, document_requirements, fees, followups, generated_pdfs, identity_reviews, message_templates, payments, pdf_templates, physical_documents, realtime.messages, services, settings, storage.buckets, storage.objects, tax_brought_forward_loss_entries, tax_business_books_entries, tax_capital_gain_entries, tax_case_reviews, tax_cases, tax_computation_snapshots, tax_deduction_entries, tax_draft_outputs, tax_evidence_manifests, tax_house_property_entries, tax_income_entries, tax_readiness_items, tax_reviewer_credentials, tax_source_proposals, tax_tax_paid_entries, tax_validation_findings, upload_links, uploaded_files, users CASCADE;

















INSERT INTO public.clients VALUES
	('5c44295a-ddde-4cc8-b1f4-c0ac06987a00', 'TDX-C-DEMO1', 'Ramesh Testwala', '9800000001', 'ramesh.testwala@example.com', NULL, '001T', '1958-04-12', '12 Demo Colony', NULL, 'Gurugram', 'Haryana', '134109', 'done', 'SYNTHETIC DEMO CLIENT — fake PAN format TESTP0001T', NULL, '2026-12-31 11:22:49.015676+07', '2026-12-31 11:22:49.015676+07', NULL),
	('4970a0f4-cb34-4d68-bfad-98515133628c', 'TDX-C-DEMO2', 'Priya Demo', '9800000002', 'priya.demo@example.com', NULL, '002D', '1985-09-23', '45 Sample Street', NULL, 'Chandigarh', 'Chandigarh', '160017', 'partial', 'SYNTHETIC DEMO CLIENT — fake PAN format TESTP0002D', NULL, '2026-12-31 11:22:49.015676+07', '2026-12-31 11:22:49.015676+07', NULL),
	('6de6bf62-e922-44e7-956b-bf0525fb3c9a', 'TDX-C-DEMO3', 'Iqbal Sample', '9800000003', 'iqbal.sample@example.com', NULL, '003S', '1972-01-30', '7 Placeholder Road', NULL, 'Gurugram', 'Haryana', '134112', 'pending', 'SYNTHETIC DEMO CLIENT — fake PAN format TESTP0003S', NULL, '2026-12-31 11:22:49.015676+07', '2026-12-31 11:22:49.015676+07', NULL);



INSERT INTO public.services VALUES
	('a21150f6-6eda-45e1-8f58-92342224a176', 'itr', 'ITR Filing', 'full', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Call client, confirm scope and fee"}, {"code": "basic_details_pending", "label": "Basic details pending", "next_action": "Collect PAN, contact and bank details"}, {"code": "documents_pending", "label": "Documents pending", "next_action": "Send checklist and upload link"}, {"code": "documents_received", "label": "Documents received", "next_action": "Review and verify documents"}, {"code": "computation_in_progress", "label": "Computation in progress", "next_action": "Prepare computation summary"}, {"code": "client_approval_pending", "label": "Client approval pending", "next_action": "Send computation for approval"}, {"code": "approved_by_client", "label": "Approved by client", "next_action": "File return manually after review"}, {"code": "filed", "label": "Filed", "next_action": "Confirm e-verification with client"}, {"code": "e_verified", "label": "E-verified", "next_action": "Collect balance fee, send completion update"}, {"code": "completed", "label": "Completed", "next_action": "Ask for review/referral"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["completed"], "filing_confirmation_required": ["filed"]}', '{"note": "placeholder amounts - confirm with owner", "fixed_options": {"business": 3500, "salaried": 1500}}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('87c016e7-0018-4b68-96a1-7084868301cb', 'iepf', 'IEPF Claim Recovery', 'full', '{"hold": "on_hold", "guards": {"before_iepf5_preparation": ["identity_review_complete", "authorization_verified", "fee_agreement_verified", "upfront_fee_recorded"]}, "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Explain process and fees, schedule visit"}, {"code": "folio_details_pending", "label": "Folio/company details pending", "next_action": "Collect company, folio and share details"}, {"code": "documents_pending", "label": "Documents pending", "next_action": "Send visit checklist and upload link"}, {"code": "documents_received", "label": "Documents received", "next_action": "Verify each document"}, {"code": "documents_verified", "label": "Documents verified", "next_action": "Prepare authorization letter and fee agreement"}, {"code": "authorization_signed", "label": "Authorization signed", "next_action": "Get fee agreement signed"}, {"code": "fee_agreement_signed", "label": "Fee agreement signed", "next_action": "Collect upfront fee"}, {"code": "iepf5_preparation", "label": "IEPF-5 preparation", "next_action": "Prepare IEPF-5 manually, internal review"}, {"code": "iepf5_uploaded", "label": "IEPF-5 uploaded", "next_action": "Record SRN when generated"}, {"code": "srn_generated", "label": "SRN generated", "next_action": "Prepare physical dispatch pack"}, {"code": "dispatch_pending", "label": "Physical dispatch pending", "next_action": "Dispatch to company/RTA, record tracking number"}, {"code": "sent_to_rta", "label": "Sent to company/RTA", "next_action": "Diarize follow-up in 30 days"}, {"code": "objection_received", "label": "Objection received", "next_action": "Draft objection reply"}, {"code": "objection_reply_pending", "label": "Objection reply pending", "next_action": "Send reply and record dispatch"}, {"code": "under_verification", "label": "Under verification", "next_action": "Follow up with company/RTA"}, {"code": "approved", "label": "Approved", "next_action": "Monitor credit to demat/bank"}, {"code": "credited", "label": "Credited to demat/bank", "next_action": "Compute final fee, raise balance demand"}, {"code": "balance_fee_pending", "label": "Balance fee pending", "next_action": "Follow up for balance fee"}, {"code": "completed", "label": "Completed", "next_action": "Ask for review/referral"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["completed"], "filing_confirmation_required": ["iepf5_uploaded", "srn_generated"]}', '{"percent": 15, "upfront": 5000}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('94d4b59a-e099-4181-934a-3b8cb383594b', 'gst', 'GST Registration/Filing', 'generic', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Confirm scope and fee"}, {"code": "documents_pending", "label": "Documents pending", "next_action": "Send checklist and upload link"}, {"code": "in_progress", "label": "In progress", "next_action": "Prepare application/filing"}, {"code": "awaiting_client", "label": "Awaiting client", "next_action": "Follow up with client"}, {"code": "submitted", "label": "Submitted", "next_action": "Track acknowledgement/approval"}, {"code": "completed", "label": "Completed", "next_action": "Ask for review/referral"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["completed"]}', '{}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('1f7f9fe1-4506-4d1b-a35c-e88fcce41a08', 'business_reg', 'Business Registration / Udyam / MSME', 'generic', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Confirm scope and fee"}, {"code": "documents_pending", "label": "Documents pending", "next_action": "Send checklist and upload link"}, {"code": "in_progress", "label": "In progress", "next_action": "Prepare application/filing"}, {"code": "awaiting_client", "label": "Awaiting client", "next_action": "Follow up with client"}, {"code": "submitted", "label": "Submitted", "next_action": "Track acknowledgement/approval"}, {"code": "completed", "label": "Completed", "next_action": "Ask for review/referral"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["completed"]}', '{}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('000606c4-6cd2-4db5-ad2c-cbab5ee72d7d', 'govt_forms', 'Government Form Assistance', 'generic', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Confirm scope and fee"}, {"code": "documents_pending", "label": "Documents pending", "next_action": "Send checklist and upload link"}, {"code": "in_progress", "label": "In progress", "next_action": "Prepare application/filing"}, {"code": "awaiting_client", "label": "Awaiting client", "next_action": "Follow up with client"}, {"code": "submitted", "label": "Submitted", "next_action": "Track acknowledgement/approval"}, {"code": "completed", "label": "Completed", "next_action": "Ask for review/referral"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["completed"]}', '{}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('ec4f9231-1adb-4524-ac6f-50ac9286e262', 'mutual_fund', 'Mutual Fund Distribution', 'lead', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Contact and understand need"}, {"code": "contacted", "label": "Contacted", "next_action": "Collect KYC documents"}, {"code": "kyc_pending", "label": "Docs/KYC pending", "next_action": "Follow up for KYC"}, {"code": "submitted_to_partner", "label": "Submitted to partner", "next_action": "Track partner processing"}, {"code": "in_process", "label": "In process", "next_action": "Follow up with partner/platform"}, {"code": "converted", "label": "Converted", "next_action": "Ask for review/referral"}, {"code": "not_interested", "label": "Not interested", "next_action": "Close politely, keep for future"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["converted", "not_interested"], "compliance_note": "Distribution only - no scheme recommendations, no returns projections."}', '{}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('009d433a-753f-4c31-9c63-3c7cc4b4d748', 'insurance', 'Insurance', 'lead', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Contact and understand need"}, {"code": "contacted", "label": "Contacted", "next_action": "Collect KYC documents"}, {"code": "kyc_pending", "label": "Docs/KYC pending", "next_action": "Follow up for KYC"}, {"code": "submitted_to_partner", "label": "Submitted to partner", "next_action": "Track partner processing"}, {"code": "in_process", "label": "In process", "next_action": "Follow up with partner/platform"}, {"code": "converted", "label": "Converted", "next_action": "Ask for review/referral"}, {"code": "not_interested", "label": "Not interested", "next_action": "Close politely, keep for future"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["converted", "not_interested"], "compliance_note": "Lead handling only - no product claims in client messages."}', '{}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07'),
	('b1e730a0-b3ed-4d2f-98db-42eb9a265039', 'loan_dsa', 'Loan DSA', 'lead', '{"hold": "on_hold", "initial": "new_lead", "statuses": [{"code": "new_lead", "label": "New lead", "next_action": "Contact and understand need"}, {"code": "contacted", "label": "Contacted", "next_action": "Collect KYC documents"}, {"code": "kyc_pending", "label": "Docs/KYC pending", "next_action": "Follow up for KYC"}, {"code": "submitted_to_partner", "label": "Submitted to partner", "next_action": "Track partner processing"}, {"code": "in_process", "label": "In process", "next_action": "Follow up with partner/platform"}, {"code": "converted", "label": "Converted", "next_action": "Ask for review/referral"}, {"code": "not_interested", "label": "Not interested", "next_action": "Close politely, keep for future"}, {"code": "on_hold", "label": "On hold", "next_action": "Record reason and revisit date"}], "terminal": ["converted", "not_interested"], "compliance_note": "Lead handling only."}', '{}', true, '2026-12-31 11:22:48.78652+07', '2026-12-31 11:22:48.78652+07');






INSERT INTO public.document_requirements VALUES
	('e6e1d59e-0ad2-4f30-a895-6e1d20d6fbaf', 'a21150f6-6eda-45e1-8f58-92342224a176', 'client_approval', 'Client approval confirmation', NULL, true, 'Approval sheet or logged WhatsApp confirmation', 130, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('0208fa3a-5b9d-42b6-af5e-e5036360ddb4', 'a21150f6-6eda-45e1-8f58-92342224a176', 'investment_proofs', '80C/80D investment proofs', NULL, false, 'Old regime only', 120, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('ad01c3ac-67d7-4bc5-b56d-48bf995d59fd', 'a21150f6-6eda-45e1-8f58-92342224a176', 'hra_rent_receipts', 'Rent receipts / HRA proof', NULL, false, 'If claiming HRA', 110, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('5013d881-5a48-48ee-8572-816ba99d1a8c', 'a21150f6-6eda-45e1-8f58-92342224a176', 'prev_itr', 'Previous year ITR', NULL, false, 'If available', 100, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('84b19735-98a7-4944-932a-1d0e25bc4885', 'a21150f6-6eda-45e1-8f58-92342224a176', 'business_income', 'Business/professional income details', NULL, false, 'Only if business income', 90, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('8f1a0e5a-d41b-41e7-8cfd-2fd0c5205c82', 'a21150f6-6eda-45e1-8f58-92342224a176', 'bank_interest', 'Bank interest details', NULL, true, NULL, 80, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('cfad5604-5d75-44fc-ab83-87dcd9e70807', 'a21150f6-6eda-45e1-8f58-92342224a176', 'capital_gains_stmt', 'Capital gains statement', NULL, false, 'Only if shares/MF traded', 70, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('f1c30967-635e-4af3-9d50-3b6031300e6a', 'a21150f6-6eda-45e1-8f58-92342224a176', 'form_26as', 'Form 26AS', NULL, true, NULL, 60, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('41a9a18d-c923-413e-803e-db9871bcfcd0', 'a21150f6-6eda-45e1-8f58-92342224a176', 'ais', 'AIS', NULL, true, NULL, 50, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('cdb4cead-04a3-4553-9a8c-b78e71057476', 'a21150f6-6eda-45e1-8f58-92342224a176', 'form16', 'Form 16 (per employer)', NULL, true, 'If salaried', 40, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('66594d5e-7e08-402a-a194-72b45dfe74ba', 'a21150f6-6eda-45e1-8f58-92342224a176', 'bank_details', 'Bank details (account + IFSC proof)', NULL, true, NULL, 30, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('bb9133b0-93e2-42eb-971d-189b500aad05', 'a21150f6-6eda-45e1-8f58-92342224a176', 'aadhaar_card', 'Aadhaar card', NULL, false, 'DEFAULT DENY: only if aadhaar_required is set on the case with reason + consent', 20, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('799ecd80-4d27-4ba1-8417-34b43b28a988', 'a21150f6-6eda-45e1-8f58-92342224a176', 'pan', 'PAN card', NULL, true, NULL, 10, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('908c47c5-8d23-4a49-950a-5d32d6beb99d', '87c016e7-0018-4b68-96a1-7084868301cb', 'srn_ack', 'SRN / acknowledgement copy', NULL, true, 'Recorded after upload', 200, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('67f0f840-b501-41fe-a41a-d982718661c9', '87c016e7-0018-4b68-96a1-7084868301cb', 'dispatch_tracking', 'Physical dispatch tracking details', NULL, true, 'Recorded at dispatch stage', 190, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('4183f70b-5b07-4208-867d-b6437531538e', '87c016e7-0018-4b68-96a1-7084868301cb', 'succession_docs', 'Succession / legal heir documents', NULL, false, 'If applicable', 180, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('f68f2e42-a292-48c9-a6e5-06a708b915f4', '87c016e7-0018-4b68-96a1-7084868301cb', 'death_certificate', 'Death certificate', NULL, false, 'Joint holder / deceased cases', 170, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('14b6f2b9-eaee-42db-95b9-8eb396acd31a', '87c016e7-0018-4b68-96a1-7084868301cb', 'sh13_isr3', 'SH-13 or ISR-3', NULL, true, NULL, 160, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7f289a6a-4c7d-4d7d-a7b8-190ed28105cd', '87c016e7-0018-4b68-96a1-7084868301cb', 'isr2', 'ISR-2', NULL, true, NULL, 150, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('c918db3c-1d5a-4238-ad32-48a940a90187', '87c016e7-0018-4b68-96a1-7084868301cb', 'isr1', 'ISR-1', NULL, true, NULL, 140, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('32080199-b627-486c-ade0-b01176a01321', '87c016e7-0018-4b68-96a1-7084868301cb', 'indemnity_bond', 'Indemnity bond', NULL, true, NULL, 130, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('1f1f6754-327b-4122-af2e-941b7e782d2e', '87c016e7-0018-4b68-96a1-7084868301cb', 'affidavit_address', 'Change-of-address affidavit', NULL, false, 'If address mismatch found in identity review', 120, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('ae3bdde4-8b16-4a16-a55a-d6fb4d066814', '87c016e7-0018-4b68-96a1-7084868301cb', 'affidavit_same_person', 'Same-person affidavit', NULL, false, 'If name mismatch found in identity review', 110, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7518b297-6d27-427c-9f1e-e5e9ede58310', '87c016e7-0018-4b68-96a1-7084868301cb', 'advance_receipt', 'Advance stamped receipt', NULL, true, NULL, 100, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7a9ffa01-12ac-412f-befc-b98dfbad86f2', '87c016e7-0018-4b68-96a1-7084868301cb', 'fee_agreement', 'Fee agreement (signed)', NULL, true, NULL, 90, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('abf010d5-0c2e-4fda-ae16-792d20bf3f3c', '87c016e7-0018-4b68-96a1-7084868301cb', 'authorization_letter', 'Authorization letter (signed)', NULL, true, NULL, 80, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7c52780a-1ad3-4404-865f-4561141ce6b1', '87c016e7-0018-4b68-96a1-7084868301cb', 'dividend_warrant', 'Dividend warrant / proof of entitlement', NULL, false, 'If available', 70, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7713826c-3d7e-4602-9bca-44030a0f8c18', '87c016e7-0018-4b68-96a1-7084868301cb', 'entitlement_letter', 'Entitlement letter', NULL, false, 'If applicable', 60, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('f78ff39f-8369-4246-a843-a282882ce42b', '87c016e7-0018-4b68-96a1-7084868301cb', 'share_certificate', 'Old share certificate / folio details', NULL, true, NULL, 50, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7be8e1ed-954f-4062-9e6d-8a3ebe509936', '87c016e7-0018-4b68-96a1-7084868301cb', 'bank_proof', 'Cancelled cheque / bank proof', NULL, true, NULL, 40, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('7f0685a9-e1f4-4bdb-b4ed-77170c9f9dff', '87c016e7-0018-4b68-96a1-7084868301cb', 'cml', 'Latest Client Master List (CML)', NULL, true, NULL, 30, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('78096b66-b6bf-4616-a36b-bc371407b499', '87c016e7-0018-4b68-96a1-7084868301cb', 'aadhaar_card', 'Aadhaar card', NULL, false, 'DEFAULT DENY: only if aadhaar_required is set on the case with reason + consent', 20, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('79348735-84e3-4443-a256-ec5b48d985a6', '87c016e7-0018-4b68-96a1-7084868301cb', 'pan', 'PAN card', NULL, true, NULL, 10, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('f63c92f1-9f5b-4639-9a88-a3060b46ddd0', '94d4b59a-e099-4181-934a-3b8cb383594b', 'authorization', 'Authorization letter', NULL, false, 'If filed via authorized signatory', 60, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('39e58a52-f039-45b5-a49e-2af933dd0f50', '94d4b59a-e099-4181-934a-3b8cb383594b', 'photo', 'Proprietor/partner photo', NULL, true, NULL, 50, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('6951afc2-517e-4d3d-8b52-7b42e9c69e84', '94d4b59a-e099-4181-934a-3b8cb383594b', 'bank_proof', 'Bank proof (cancelled cheque/statement)', NULL, true, NULL, 40, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('16d986c9-7a4f-4eb4-ad00-472deafe9609', '94d4b59a-e099-4181-934a-3b8cb383594b', 'address_proof', 'Business address proof', NULL, true, NULL, 30, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('59c52a65-26c4-4c05-bbd1-171ef25a085c', '94d4b59a-e099-4181-934a-3b8cb383594b', 'business_proof', 'Business proof (registration/partnership deed)', NULL, true, NULL, 20, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('add1fb72-78b9-4ce2-b122-c9bcf4dcac05', '94d4b59a-e099-4181-934a-3b8cb383594b', 'pan', 'PAN card', NULL, true, NULL, 10, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('b596a327-f810-4c78-8d38-0a37e1bfdc8d', 'ec4f9231-1adb-4524-ac6f-50ac9286e262', 'photo', 'Photograph', NULL, true, NULL, 40, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('f9d64004-ffdd-4809-bf5c-0142478fbc19', 'ec4f9231-1adb-4524-ac6f-50ac9286e262', 'bank_proof', 'Bank proof', NULL, true, NULL, 30, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('2d83b563-1c6a-45e6-8c68-762fae9d7f1b', 'ec4f9231-1adb-4524-ac6f-50ac9286e262', 'kyc_form', 'KYC form', NULL, true, NULL, 20, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('3d112dae-ef8a-4c76-9776-1c69337dc823', 'ec4f9231-1adb-4524-ac6f-50ac9286e262', 'pan', 'PAN card', NULL, true, NULL, 10, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('b84796cb-27a5-4067-b254-b3a5f5bcd18a', '009d433a-753f-4c31-9c63-3c7cc4b4d748', 'photo', 'Photograph', NULL, true, NULL, 40, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('8c00b433-0c6f-41c3-9c86-0256c5488865', '009d433a-753f-4c31-9c63-3c7cc4b4d748', 'bank_proof', 'Bank proof', NULL, true, NULL, 30, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('f3beb931-4094-4cf1-91fa-2149b7f96160', '009d433a-753f-4c31-9c63-3c7cc4b4d748', 'kyc_form', 'KYC form', NULL, true, NULL, 20, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('e6c08c28-cf19-48e0-be7e-cbdf04ea2671', '009d433a-753f-4c31-9c63-3c7cc4b4d748', 'pan', 'PAN card', NULL, true, NULL, 10, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('b79d340d-57ba-493b-8ba6-955a8eff77a0', 'b1e730a0-b3ed-4d2f-98db-42eb9a265039', 'photo', 'Photograph', NULL, true, NULL, 40, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('b445ab77-f4d5-46aa-921d-774e4ba105ce', 'b1e730a0-b3ed-4d2f-98db-42eb9a265039', 'bank_proof', 'Bank statements', NULL, true, NULL, 30, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('df783187-1b4e-4d96-a87f-c2d78189ecbf', 'b1e730a0-b3ed-4d2f-98db-42eb9a265039', 'kyc_form', 'KYC form / application', NULL, true, NULL, 20, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('2193a947-09b5-4cb5-b110-65d5f05d048d', 'b1e730a0-b3ed-4d2f-98db-42eb9a265039', 'pan', 'PAN card', NULL, true, NULL, 10, true, '2026-12-31 11:22:48.788308+07', '2026-12-31 11:22:48.788308+07'),
	('14fe63b0-f535-4d6d-b130-2c9a49d7420a', 'a21150f6-6eda-45e1-8f58-92342224a176', 'other_supporting', 'Other supporting documents', NULL, false, 'Any additional documents for this return', 125, true, '2026-12-31 11:22:48.863072+07', '2026-12-31 11:22:48.863072+07'),
	('cc641fd4-c976-45b2-a116-4be367884241', 'a21150f6-6eda-45e1-8f58-92342224a176', 'tax_challan', 'Tax payment challan (advance / self-assessment)', NULL, false, 'If any tax paid by challan', 123, true, '2026-12-31 11:22:48.863072+07', '2026-12-31 11:22:48.863072+07'),
	('946630c8-71f5-4990-ba91-13c30b2225c9', 'a21150f6-6eda-45e1-8f58-92342224a176', 'home_loan_interest', 'Home loan interest certificate', NULL, false, 'If claiming home-loan interest (Sec 24(b) / 80EEA)', 122, true, '2026-12-31 11:22:48.863072+07', '2026-12-31 11:22:48.863072+07'),
	('f169789b-9589-4ac4-aa86-ea8b6cf38ccd', 'a21150f6-6eda-45e1-8f58-92342224a176', 'deduction_80d_proofs', '80D health insurance premium proofs', NULL, false, 'If claiming 80D (medical insurance)', 121, true, '2026-12-31 11:22:48.863072+07', '2026-12-31 11:22:48.863072+07'),
	('e6210275-3311-4408-8491-2986726e7d8d', 'a21150f6-6eda-45e1-8f58-92342224a176', 'dividend_statement', 'Dividend statement', NULL, false, 'If dividend income received', 85, true, '2026-12-31 11:22:48.863072+07', '2026-12-31 11:22:48.863072+07'),
	('be924c62-0830-4064-af26-7d85ce5fa9fd', 'a21150f6-6eda-45e1-8f58-92342224a176', 'prefilled_json', 'Prefilled JSON (e-filing portal)', NULL, false, 'Downloaded from the income tax e-filing portal to prefill the return', 65, true, '2026-12-31 11:22:48.863072+07', '2026-12-31 11:22:48.863072+07');






INSERT INTO public.message_templates VALUES
	('4199dbb0-0831-487c-866d-c818f8d769cd', 'doc_checklist', 'Document checklist', NULL, 'Hello {{client_name}} ji, {{service_name}} ke liye humein ye documents chahiye: {{document_list}}. Aap documents is secure link par upload kar sakte hain (link {{expiry_hours}} hours tak valid hai): {{upload_link}}', '{client_name,service_name,document_list,expiry_hours,upload_link}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.79015+07'),
	('68db15d9-6e00-4db7-b603-ce869158669c', 'filing_done', 'Filing completed update', NULL, 'Good news {{client_name}} ji! Aapki {{service_name}} filing complete ho gayi hai. Reference/acknowledgement: {{reference}}. Agla step: {{next_step}}. Thank you for trusting TaxDesk OS.', '{client_name,service_name,reference,next_step}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.79015+07'),
	('fecaa63b-6fbe-4376-9bf6-75da8ffac35f', 'iepf_srn', 'IEPF SRN update', '87c016e7-0018-4b68-96a1-7084868301cb', 'Update {{client_name}} ji: aapka IEPF-5 form file ho gaya hai. SRN number: {{srn}}. Ab company/RTA verification process hogi, jisme kuch mahine lag sakte hain. Hum har update aapko dete rahenge.', '{client_name,srn}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.79015+07'),
	('800b3325-7255-44ce-8296-397c856c9901', 'objection_update', 'Objection received update', '87c016e7-0018-4b68-96a1-7084868301cb', 'Hello {{client_name}} ji, aapke IEPF claim par company/RTA se ek query aayi hai: {{objection_summary}}. Hum iska reply prepare kar rahe hain. {{required_from_client}}', '{client_name,objection_summary,required_from_client}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.79015+07'),
	('a77ea7e2-b04e-4ca9-ab29-89b38c96c6ef', 'balance_fee', 'Balance fee reminder', '87c016e7-0018-4b68-96a1-7084868301cb', 'Hello {{client_name}} ji, khushi ki baat hai — aapke IEPF claim ki value Rs. {{recovered_value}} aapke account me credit ho gayi hai. Agreement ke anusaar balance fee Rs. {{balance_amount}} due hai. Payment details: {{payment_details}}. Dhanyavaad.', '{client_name,recovered_value,balance_amount,payment_details}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.79015+07'),
	('43fb0789-3e6a-465e-84a4-8b252d252520', 'review_referral', 'Review/referral request', NULL, 'Thank you {{client_name}} ji! Aapka kaam complete hua, humein seva ka mauka dene ke liye dhanyavaad. Agar aap satisfied hain to apne friends/family ko TaxDesk OS recommend zaroor karein.', '{client_name}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.79015+07'),
	('ddbad6d6-d8ea-4e25-a067-1cfc278bddd2', 'welcome', 'New client welcome', NULL, 'Namaste {{client_name}} ji, Demo Tax Practice me aapka swagat hai. Aapka {{service_name}} ka kaam hum shuru kar rahe hain. Aapke case ka reference number hai {{case_code}}. Kisi bhi update ke liye aap humein isi number par message kar sakte hain.', '{client_name,service_name,case_code}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.808687+07'),
	('c67c1bc1-680f-40ef-a5b7-12a854bea4a9', 'doc_reminder', 'Pending document reminder', NULL, 'Hello {{client_name}} ji, aapke {{service_name}} case ke liye ye documents abhi pending hain: {{pending_list}}. Aap ye jaldi bhej denge to hum kaam time par complete kar denge. Dhanyavaad.', '{client_name,service_name,pending_list}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.808985+07'),
	('fd6dc0c1-ff49-4a33-a1db-db0f43936097', 'computation_approval', 'Computation approval request', 'a21150f6-6eda-45e1-8f58-92342224a176', 'Hello {{client_name}} ji, aapki ITR computation ready hai. Please computation summary check karke confirm kar dijiye — uske baad hum filing aage badha denge.', '{client_name}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.809086+07'),
	('7539a755-ace0-47fe-8886-12c50b1b3c7a', 'iepf_authorization', 'IEPF authorization request', '87c016e7-0018-4b68-96a1-7084868301cb', 'Hello {{client_name}} ji, aapke IEPF claim ke liye authorization letter aur fee agreement ready hain. Please office aakar ya courier se sign karke bhej dijiye, tabhi hum claim file kar payenge.', '{client_name}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.809168+07'),
	('b282187d-7af0-4455-b6e3-2b8e856ae6f0', 'upfront_fee', 'Upfront fee request', NULL, 'Hello {{client_name}} ji, aapke {{service_name}} case ko aage badhane ke liye advance fee Rs. {{amount}} due hai. Aap UPI ya bank transfer se payment kar sakte hain. Payment details: {{payment_details}}. Receipt hum turant share kar denge.', '{client_name,service_name,amount,payment_details}', 'hinglish', 1, true, '2026-12-31 11:22:48.79015+07', '2026-12-31 11:22:48.809242+07');
























INSERT INTO public.pdf_templates VALUES
	('d6891f5c-6584-4f5f-8d0f-06580c3c404b', 'itr_computation', 'ITR Computation Summary', 'a21150f6-6eda-45e1-8f58-92342224a176', '{"sections": ["income_heads", "deductions", "tax_summary", "regime"], "watermark": "DRAFT", "disclaimer": "Draft for review. Final filing is subject to verification and client approval. Demo Tax Practice does not provide investment advice."}', 1, true, '2026-12-31 11:22:48.789607+07', '2026-12-31 11:22:48.789607+07'),
	('25801ca1-95df-4d75-accd-c611180ac768', 'itr_approval', 'ITR Client Approval Sheet', 'a21150f6-6eda-45e1-8f58-92342224a176', '{"sections": ["computation_reference", "client_declaration", "signature_blocks"], "disclaimer": "Final filing is subject to verification and client approval."}', 1, true, '2026-12-31 11:22:48.789607+07', '2026-12-31 11:22:48.789607+07'),
	('1eac3074-0b2c-4907-ac5f-75bb7645e1a6', 'iepf_visit_checklist', 'IEPF Client Visit Checklist', '87c016e7-0018-4b68-96a1-7084868301cb', '{"sections": ["document_table", "bring_sign_columns", "office_contact"], "disclaimer": "Checklist for preparation only. Claim submission is subject to verification and client approval."}', 1, true, '2026-12-31 11:22:48.789607+07', '2026-12-31 11:22:48.789607+07'),
	('311928ac-b927-4b49-824f-4e48c3bb01df', 'iepf_authorization', 'IEPF Authorization Letter', '87c016e7-0018-4b68-96a1-7084868301cb', '{"sections": ["authorization_text", "folio_company_details", "client_signature"], "disclaimer": "This authorization covers correspondence and claim pursuit. It does not authorize any login to government portals on the client''s behalf."}', 1, true, '2026-12-31 11:22:48.789607+07', '2026-12-31 11:22:48.789607+07'),
	('890e265b-9715-4b34-a799-a533b56f7b2a', 'iepf_fee_agreement', 'IEPF Fee Agreement', '87c016e7-0018-4b68-96a1-7084868301cb', '{"note": "Non-refund clause wording pending owner/CA confirmation (Phase A Q4).", "sections": ["fee_terms_15_percent", "upfront_5000", "payment_schedule", "non_refund_clause_placeholder", "signature_blocks"], "disclaimer": "Fee terms as agreed. Recovery timelines depend on company/RTA and IEPF authority processing."}', 1, true, '2026-12-31 11:22:48.789607+07', '2026-12-31 11:22:48.789607+07'),
	('1b43bb3d-6685-4908-9c38-e8ec58d2c974', 'pending_docs_letter', 'Pending Documents Letter', NULL, '{"sections": ["outstanding_items_table", "respond_by_date"], "disclaimer": "Processing continues once all documents are received and verified."}', 1, true, '2026-12-31 11:22:48.789607+07', '2026-12-31 11:22:48.789607+07');















INSERT INTO public.settings VALUES
	('company_profile', '{"city": "Gurugram, India", "name": "Demo Tax Practice", "email": "<office email - fill in>", "phone": "<office phone - fill in>", "address": "<office address - fill in>"}', NULL, '2026-12-31 11:22:48.790763+07', '2026-12-31 11:22:48.790763+07'),
	('upload_link_defaults', '{"max_uploads_cap": 25, "max_expiry_hours": 168, "default_max_uploads": 10, "default_expiry_hours": 72}', NULL, '2026-12-31 11:22:48.790763+07', '2026-12-31 11:22:48.790763+07'),
	('retention_policy', '{"note": "Confirm periods with owner (Phase A Q3); purge script in Phase F", "iepf_files": "closure_plus_3_years", "itr_files_years": 8, "aadhaar_sensitive": "early_purge_queue_after_case_completion"}', NULL, '2026-12-31 11:22:48.790763+07', '2026-12-31 11:22:48.790763+07'),
	('consent_text_versions', '{"v1": "I consent to Demo Tax Practice collecting and storing these documents solely for processing my case. Documents are stored privately and used for no other purpose."}', NULL, '2026-12-31 11:22:48.790763+07', '2026-12-31 11:22:48.790763+07');

























































INSERT INTO storage.buckets VALUES
	('case-files', 'case-files', NULL, false, false, 15728640, '{application/pdf,image/jpeg,image/png,image/webp,image/heic}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('generated-pdfs', 'generated-pdfs', NULL, false, false, 15728640, '{application/pdf}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.audit_logs_id_seq', 1, false);




