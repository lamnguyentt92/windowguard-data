-- Remove legacy payment gateway settings from admin settings and keep only VA BSI billing workflow.

delete from public.settings
where key in (
  'payment.midtrans.enabled',
  'payment.midtrans.is_production',
  'payment.midtrans.server_key',
  'payment.midtrans.client_key',
  'payment.xendit.enabled',
  'payment.bjb.enabled',
  'payment.bjb.api_key',
  'payment.bjb.merchant_id',
  'payment.workflow.primary_channel'
);

insert into public.settings (key, label, description, category, value, is_secret, is_active)
values (
  'payment.va_bsi.billing_channel',
  'VA Billing BSI Aktif',
  'Kanal pembayaran utama PMB, tagihan SPP, dan tagihan mahasiswa melalui Virtual Account Bank BSI.',
  'va-billing-bsi',
  '{"value":"bsi_va"}'::jsonb,
  false,
  true
)
on conflict (key) do update set
  label = excluded.label,
  description = excluded.description,
  category = excluded.category,
  value = excluded.value,
  is_secret = excluded.is_secret,
  is_active = excluded.is_active,
  updated_at = now();

update public.settings
set category = 'va-billing-bsi', updated_at = now()
where key like 'payment.bsi.%';

update public.settings
set label = 'VA Billing BSI Aktif',
    description = 'Mengaktifkan VA Billing Bank BSI untuk PMB dan tagihan mahasiswa.',
    updated_at = now()
where key = 'payment.bsi.enabled';

update public.menus
set is_active = false, updated_at = now()
where key = 'pengaturan.payment-gateway';
