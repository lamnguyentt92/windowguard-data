alter table public.payment_va_transactions
  add column if not exists retry_of_transaction_id uuid
    references public.payment_va_transactions(id) on delete restrict,
  add column if not exists superseded_by_transaction_id uuid
    references public.payment_va_transactions(id) on delete restrict;

alter table public.payment_va_transactions
  drop constraint if exists payment_va_transactions_status_check;

alter table public.payment_va_transactions
  add constraint payment_va_transactions_status_check
  check (status in ('received', 'processed', 'ignored', 'failed', 'superseded'));

create unique index if not exists uq_payment_va_transactions_retry_of
  on public.payment_va_transactions(retry_of_transaction_id)
  where retry_of_transaction_id is not null;

create or replace function public.retry_bsi_va_transaction(p_transaction_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  transaction_row public.payment_va_transactions%rowtype;
  va_number_value text;
  retry_event_id text;
  retry_result jsonb;
  retry_transaction_id uuid;
begin
  select * into transaction_row
  from public.payment_va_transactions
  where id = p_transaction_id
  for update;

  if not found then raise exception 'Transaksi BSI tidak ditemukan'; end if;
  if transaction_row.status = 'processed' then raise exception 'Transaksi BSI sudah diproses'; end if;
  if transaction_row.status = 'superseded' then raise exception 'Transaksi BSI sudah memiliki transaksi retry'; end if;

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

  select va_number into va_number_value
  from public.payment_virtual_accounts
  where id = transaction_row.virtual_account_id;
  if va_number_value is null then raise exception 'Virtual Account transaksi tidak ditemukan'; end if;

  retry_event_id := transaction_row.event_id || ':retry:' || transaction_row.id::text;
  retry_result := public.process_bsi_va_payment(
    retry_event_id,
    va_number_value,
    transaction_row.amount,
    transaction_row.paid_at,
    transaction_row.transaction_reference,
    transaction_row.raw_payload || jsonb_build_object(
      '_reconciliation', jsonb_build_object('retryOfTransactionId', transaction_row.id)
    )
  );

  if not coalesce((retry_result ->> 'received')::boolean, false) then
    raise exception 'Transaksi retry belum berhasil diproses';
  end if;

  retry_transaction_id := (retry_result ->> 'transactionId')::uuid;
  update public.payment_va_transactions
  set retry_of_transaction_id = transaction_row.id
  where id = retry_transaction_id
    and retry_of_transaction_id is null;

  update public.payment_va_transactions
  set status = 'superseded',
      superseded_by_transaction_id = retry_transaction_id,
      notes = concat_ws(' ', notes, 'Dialihkan ke transaksi retry ' || retry_transaction_id::text || '.')
  where id = transaction_row.id;

  return retry_result || jsonb_build_object(
    'retryOfTransactionId', transaction_row.id,
    'retryTransactionId', retry_transaction_id
  );
end;
$$;

revoke all on function public.retry_bsi_va_transaction(uuid) from public, anon, authenticated;
grant execute on function public.retry_bsi_va_transaction(uuid) to service_role;

