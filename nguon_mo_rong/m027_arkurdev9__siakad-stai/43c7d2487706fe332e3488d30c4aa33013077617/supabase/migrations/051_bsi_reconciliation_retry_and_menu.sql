-- Safe retry for legacy/failed BSI callback rows and an operational menu.

create or replace function public.retry_bsi_va_transaction(p_transaction_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  transaction_row public.payment_va_transactions%rowtype;
  va_number_value text;
begin
  select *
  into transaction_row
  from public.payment_va_transactions
  where id = p_transaction_id
  for update;

  if not found then
    raise exception 'Transaksi BSI tidak ditemukan';
  end if;

  if transaction_row.status = 'processed' then
    raise exception 'Transaksi BSI sudah diproses';
  end if;

  if exists (
    select 1 from public.pembayaran
    where provider = 'bsi' and provider_reference = transaction_row.id::text
  ) or exists (
    select 1 from public.pmb_pembayaran
    where provider = 'bsi' and provider_reference = transaction_row.id::text
  ) or exists (
    select 1 from public.payment_deposit_ledger
    where source_transaction_id = transaction_row.id
  ) then
    raise exception 'Transaksi memiliki alokasi parsial dan harus direkonsiliasi manual';
  end if;

  select va_number
  into va_number_value
  from public.payment_virtual_accounts
  where id = transaction_row.virtual_account_id;

  if va_number_value is null then
    raise exception 'Virtual Account transaksi tidak ditemukan';
  end if;

  delete from public.payment_va_transactions where id = transaction_row.id;

  return public.process_bsi_va_payment(
    transaction_row.event_id,
    va_number_value,
    transaction_row.amount,
    transaction_row.paid_at,
    transaction_row.transaction_reference,
    transaction_row.raw_payload
  );
end;
$$;

revoke all on function public.retry_bsi_va_transaction(uuid) from public, anon, authenticated;
grant execute on function public.retry_bsi_va_transaction(uuid) to service_role;

create or replace function public.get_bsi_reconciliation_summary()
returns jsonb
language sql
security definer
set search_path = public, pg_temp
stable
as $$
  select jsonb_build_object(
    'totalTransactions', count(*),
    'processedTransactions', count(*) filter (where status = 'processed'),
    'attentionTransactions', count(*) filter (where status in ('received', 'failed')),
    'totalReceived', coalesce(sum(amount), 0),
    'totalAllocated', coalesce(sum(allocated_amount), 0),
    'totalTransactionDeposit', coalesce(sum(deposit_amount), 0),
    'currentDepositBalance', coalesce((
      select sum(balance)
      from public.payment_virtual_accounts
      where deleted_at is null and balance > 0
    ), 0)
  )
  from public.payment_va_transactions
  where provider = 'bsi';
$$;

revoke all on function public.get_bsi_reconciliation_summary() from public, anon, authenticated;
grant execute on function public.get_bsi_reconciliation_summary() to service_role;

insert into public.menus (key, label, href, icon, parent_key, sort_order, roles, is_active)
values (
  'keuangan.rekonsiliasi',
  'Rekonsiliasi & Deposit',
  '/dashboard/keuangan/rekonsiliasi',
  'RefreshCw',
  'keuangan',
  35,
  '{"Admin","Keuangan","Bendahara","Pimpinan"}',
  true
)
on conflict (key) do update set
  label = excluded.label,
  href = excluded.href,
  icon = excluded.icon,
  parent_key = excluded.parent_key,
  sort_order = excluded.sort_order,
  roles = excluded.roles,
  is_active = excluded.is_active,
  deleted_at = null,
  updated_at = now();
