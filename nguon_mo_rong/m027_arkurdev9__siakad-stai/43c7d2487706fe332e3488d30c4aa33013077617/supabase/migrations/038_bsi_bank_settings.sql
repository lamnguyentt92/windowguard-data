-- 038_bsi_bank_settings.sql
-- Seed Bank BSI integration settings for the hidden /konfigurasibank page.

insert into public.settings (key, label, description, category, value, is_secret, is_active)
values
  ('payment.bsi.enabled', 'Bank BSI Gateway', 'Mengaktifkan integrasi Bank BSI pada sistem pembayaran.', 'payment', '{"value": false}'::jsonb, false, true),
  ('payment.bsi.environment', 'BSI Environment', 'Lingkungan koneksi BSI: sandbox atau production.', 'payment', '{"value": "sandbox"}'::jsonb, false, true),
  ('payment.bsi.base_url', 'BSI Base URL', 'Endpoint API BSI yang diakses server aplikasi, biasanya lewat VPN site-to-site.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.client_id', 'BSI Client ID', 'Client ID dari dokumen onboarding/API BSI.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.client_secret', 'BSI Client Secret', 'Client secret dari dokumen onboarding/API BSI.', 'payment', '{"value": ""}'::jsonb, true, true),
  ('payment.bsi.partner_id', 'BSI Partner ID', 'Partner ID atau kode institusi dari BSI.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.channel_id', 'BSI Channel ID', 'Channel ID yang disepakati dengan BSI.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.public_key', 'BSI Public Key', 'Public key BSI atau public key institusi sesuai skema signature.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.private_key', 'BSI Private Key', 'Private key institusi untuk signature request ke BSI.', 'payment', '{"value": ""}'::jsonb, true, true),
  ('payment.bsi.webhook_secret', 'BSI Webhook Secret', 'Secret untuk validasi callback/webhook dari BSI.', 'payment', '{"value": ""}'::jsonb, true, true),
  ('payment.bsi.vpn_local_subnet', 'VPN Local Subnet', 'Subnet private sisi aplikasi/institusi untuk kebutuhan VPN site-to-site.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.vpn_remote_subnet', 'VPN Remote Subnet', 'Subnet private/API sisi BSI untuk kebutuhan routing VPN.', 'payment', '{"value": ""}'::jsonb, false, true),
  ('payment.bsi.vpn_gateway_ip', 'VPN Gateway BSI', 'IP gateway/public peer VPN dari sisi BSI.', 'payment', '{"value": ""}'::jsonb, false, true)
on conflict (key) do update
set
  label = excluded.label,
  description = excluded.description,
  category = excluded.category,
  is_secret = excluded.is_secret,
  is_active = excluded.is_active;

