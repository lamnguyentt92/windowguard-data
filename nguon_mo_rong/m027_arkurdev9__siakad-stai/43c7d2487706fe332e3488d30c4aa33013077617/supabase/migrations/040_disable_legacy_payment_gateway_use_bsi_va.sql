-- 040_disable_legacy_payment_gateway_use_bsi_va.sql
-- Disable legacy payment gateway menu/settings and align PMB payments to Bank BSI VA.

update public.menus
set is_active = false, updated_at = now()
where key = 'pengaturan.payment-gateway';

update public.settings
set value = '{"value": false}'::jsonb, updated_at = now()
where key in (
  'payment.midtrans.enabled',
  'payment.xendit.enabled',
  'payment.bjb.enabled'
);

update public.pmb_pembayaran
set metode = 'VA Bank', provider = coalesce(provider, 'bsi'), updated_at = now()
where metode = 'Payment Gateway';

alter table public.pmb_pembayaran drop constraint if exists pmb_pembayaran_metode_check;
alter table public.pmb_pembayaran
  add constraint pmb_pembayaran_metode_check
  check (metode in ('Transfer Bank', 'VA Bank'));

update public.payment_methods
set tipe = 'VA Bank', updated_at = now()
where tipe = 'Payment Gateway';

alter table public.payment_methods drop constraint if exists payment_methods_tipe_check;
alter table public.payment_methods
  add constraint payment_methods_tipe_check
  check (tipe in ('Manual Transfer', 'VA Bank'));

insert into public.settings (key, label, description, category, value, is_secret, is_active)
values (
  'payment.workflow.primary_channel',
  'Kanal Pembayaran Utama',
  'Kanal pembayaran aktif untuk PMB dan tagihan mahasiswa.',
  'payment',
  '{"value":"bsi_va"}'::jsonb,
  false,
  true
)
on conflict (key) do update
set value = excluded.value,
    description = excluded.description,
    updated_at = now();
