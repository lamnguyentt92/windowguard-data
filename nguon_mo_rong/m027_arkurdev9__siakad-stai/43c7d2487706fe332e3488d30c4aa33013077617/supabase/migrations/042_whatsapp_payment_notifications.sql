-- WhatsApp payment notification settings and queue metadata.
-- Provider-neutral: the app enqueues WhatsApp jobs, then a gateway worker can send them.

alter table public.notification_queue
  add column if not exists recipient text,
  add column if not exists sender text,
  add column if not exists provider text;

create index if not exists idx_notification_queue_whatsapp_waiting
  on public.notification_queue(channel, status, run_at)
  where channel = 'whatsapp';

insert into public.settings (key, label, description, category, value, is_secret, is_active)
values
  ('notification.whatsapp.enabled', 'WhatsApp Notifikasi Aktif', 'Aktifkan antrean notifikasi WhatsApp untuk tagihan dan pembayaran.', 'notification.whatsapp', '{"value":false}', false, true),
  ('notification.whatsapp.admin_sender_number', 'Nomor Admin Pengirim', 'Nomor WhatsApp admin/gateway yang menjadi identitas pengirim notifikasi otomatis.', 'notification.whatsapp', '{"value":""}', false, true),
  ('notification.whatsapp.provider', 'Provider WhatsApp', 'Nama provider/gateway WhatsApp yang akan memproses antrean notifikasi.', 'notification.whatsapp', '{"value":"manual_queue"}', false, true),
  ('notification.whatsapp.api_url', 'Endpoint API WhatsApp', 'Endpoint provider WhatsApp untuk worker pengirim notifikasi.', 'notification.whatsapp', '{"value":""}', false, true),
  ('notification.whatsapp.api_token', 'Token API WhatsApp', 'Token rahasia provider WhatsApp. Nilai ini disamarkan pada audit dan tampilan.', 'notification.whatsapp', '{"value":""}', true, true),
  ('notification.whatsapp.send_billing_created', 'Kirim Saat Tagihan Dibuat', 'Kirim notifikasi WhatsApp ketika tagihan mahasiswa dibuat.', 'notification.whatsapp', '{"value":true}', false, true),
  ('notification.whatsapp.send_payment_success', 'Kirim Saat Pembayaran Terbayar', 'Kirim notifikasi WhatsApp ketika pembayaran berhasil diverifikasi atau diterima dari callback VA.', 'notification.whatsapp', '{"value":true}', false, true),
  ('notification.whatsapp.send_payment_rejected', 'Kirim Saat Pembayaran Ditolak', 'Kirim notifikasi WhatsApp ketika pembayaran manual ditolak.', 'notification.whatsapp', '{"value":true}', false, true)
on conflict (key) do update set
  label = excluded.label,
  description = excluded.description,
  category = excluded.category,
  is_secret = excluded.is_secret,
  is_active = excluded.is_active;

insert into public.notification_templates (code, name, channel, trigger_event, subject, body, variables, is_active)
values
  ('billing.created.whatsapp', 'WhatsApp Tagihan Baru', 'whatsapp', 'billing.created', 'Tagihan baru tersedia', 'Assalamu alaikum, tagihan {{jenis_tagihan}} sebesar {{nominal}} telah dibuat. Jatuh tempo: {{jatuh_tempo}}. Silakan bayar melalui VA BSI mahasiswa Anda.', ARRAY['jenis_tagihan','nominal','jatuh_tempo'], true),
  ('billing.manual_reminder.whatsapp', 'WhatsApp Pengingat Tagihan', 'whatsapp', 'billing.manual_reminder', 'Pengingat pembayaran tagihan', 'Assalamu alaikum, tagihan {{jenis_tagihan}} sebesar {{nominal}} masih perlu dibayar sebelum {{jatuh_tempo}} melalui VA BSI mahasiswa Anda.', ARRAY['jenis_tagihan','nominal','jatuh_tempo'], true),
  ('billing.overdue.whatsapp', 'WhatsApp Tagihan Lewat Tempo', 'whatsapp', 'billing.overdue', 'Tagihan sudah lewat tempo', 'Assalamu alaikum, tagihan {{jenis_tagihan}} sebesar {{nominal}} telah melewati jatuh tempo {{jatuh_tempo}}. Mohon segera melakukan pembayaran melalui VA BSI.', ARRAY['jenis_tagihan','nominal','jatuh_tempo'], true),
  ('payment.success.whatsapp', 'WhatsApp Pembayaran Terbayar', 'whatsapp', 'payment.success', 'Pembayaran diterima', 'Assalamu alaikum, pembayaran {{jenis_tagihan}} sebesar {{nominal}} telah diterima pada {{tanggal_bayar}}. Terima kasih.', ARRAY['jenis_tagihan','nominal','tanggal_bayar'], true),
  ('payment.rejected.whatsapp', 'WhatsApp Pembayaran Ditolak', 'whatsapp', 'payment.rejected', 'Pembayaran ditolak', 'Assalamu alaikum, pembayaran {{jenis_tagihan}} sebesar {{nominal}} ditolak. Silakan cek kembali bukti pembayaran atau hubungi bagian keuangan.', ARRAY['jenis_tagihan','nominal'], true)
on conflict (code) do update set
  name = excluded.name,
  channel = excluded.channel,
  trigger_event = excluded.trigger_event,
  subject = excluded.subject,
  body = excluded.body,
  variables = excluded.variables,
  is_active = excluded.is_active;
