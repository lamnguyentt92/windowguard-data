-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE admin_settings, auth.identities, auth.users, profiles, queries, query_attachments, query_events, query_messages, rate_limits, realtime.messages, saved_replies, storage.buckets, storage.objects CASCADE;














INSERT INTO public.admin_settings VALUES
	(true, '{}', 'Thanks for contacting GrowBusinesss. We have received your query and will reply as soon as we can, usually within one working day.', 'GrowBusinesss سے رابطہ کرنے کا شکریہ۔ ہمیں آپ کا سوال مل گیا ہے اور ہم جلد از جلد، عموماً ایک کاروباری دن کے اندر، جواب دیں گے۔', NULL, '2026-12-31 11:22:36.647071+07', '2026-12-31 11:22:36.765944+07');


















INSERT INTO public.saved_replies VALUES
	('00000000-0000-4000-8000-000000000001', 'Thanks, looking into it', 'Thanks for getting in touch. We are looking into this and will get back to you shortly.', 'en', NULL, '2026-12-31 11:22:36.771251+07', '2026-12-31 11:22:36.771251+07'),
	('00000000-0000-4000-8000-000000000002', 'Payment received', 'We have received your payment receipt. Our team will approve it during working hours and your plan will start right away.', 'en', NULL, '2026-12-31 11:22:36.771251+07', '2026-12-31 11:22:36.771251+07'),
	('00000000-0000-4000-8000-000000000003', 'Book a demo', 'We would be happy to show you GrowBusinesss. Please share two or three times that suit you (PKT), and whether you prefer a WhatsApp call, Google Meet or a phone call.', 'en', NULL, '2026-12-31 11:22:36.771251+07', '2026-12-31 11:22:36.771251+07'),
	('00000000-0000-4000-8000-000000000004', 'شکریہ، ہم دیکھ رہے ہیں', 'رابطہ کرنے کا شکریہ۔ ہم اس معاملے کو دیکھ رہے ہیں اور جلد آپ کو جواب دیں گے۔', 'ur', NULL, '2026-12-31 11:22:36.771251+07', '2026-12-31 11:22:36.771251+07'),
	('00000000-0000-4000-8000-000000000005', 'ادائیگی موصول ہو گئی', 'ہمیں آپ کی ادائیگی کی رسید مل گئی ہے۔ ہماری ٹیم کام کے اوقات میں اسے منظور کرے گی اور آپ کا پلان فوراً شروع ہو جائے گا۔', 'ur', NULL, '2026-12-31 11:22:36.771251+07', '2026-12-31 11:22:36.771251+07');






INSERT INTO storage.buckets VALUES
	('query-attachments', 'query-attachments', NULL, false, false, 5242880, '{image/png,image/jpeg,application/pdf}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.query_reference_seq', 1, false);



SELECT pg_catalog.setval('public.rate_limits_id_seq', 1, false);




