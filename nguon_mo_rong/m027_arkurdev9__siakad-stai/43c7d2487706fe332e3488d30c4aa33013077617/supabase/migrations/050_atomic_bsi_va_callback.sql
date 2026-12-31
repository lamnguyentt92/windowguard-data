-- Atomically record and allocate one BSI VA callback.

create or replace function public.process_bsi_va_payment(
  p_event_id text,
  p_va_number text,
  p_amount numeric,
  p_paid_at timestamptz,
  p_transaction_reference text,
  p_raw_payload jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  va_row public.payment_virtual_accounts%rowtype;
  transaction_row public.payment_va_transactions%rowtype;
  registration_row public.pmb_pendaftaran%rowtype;
  bill_row public.tagihan%rowtype;
  existing_transaction public.payment_va_transactions%rowtype;
  existing_paid numeric(14,2);
  invoice_remaining numeric(14,2);
  bill_remaining numeric(14,2);
  payment_amount numeric(14,2);
  remaining numeric(14,2) := p_amount;
  allocated numeric(14,2) := 0;
  deposit numeric(14,2) := 0;
  balance_after numeric(14,2);
  payment_id uuid;
  payment_ids jsonb := '[]'::jsonb;
begin
  if p_event_id is null or btrim(p_event_id) = '' then
    raise exception 'Event ID callback BSI wajib diisi';
  end if;
  if p_va_number is null or btrim(p_va_number) = '' then
    raise exception 'Nomor VA callback BSI wajib diisi';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'Nominal callback BSI harus lebih dari nol';
  end if;

  select *
  into existing_transaction
  from public.payment_va_transactions
  where provider = 'bsi' and event_id = p_event_id
  for update;

  if found then
    if existing_transaction.status = 'processed' then
      return jsonb_build_object(
        'received', true,
        'duplicate', true,
        'transactionId', existing_transaction.id,
        'allocated', existing_transaction.allocated_amount,
        'deposit', existing_transaction.deposit_amount,
        'paymentIds', '[]'::jsonb
      );
    end if;

    return jsonb_build_object(
      'received', false,
      'duplicate', true,
      'requiresReconciliation', true,
      'transactionId', existing_transaction.id,
      'status', existing_transaction.status,
      'allocated', existing_transaction.allocated_amount,
      'deposit', existing_transaction.deposit_amount,
      'paymentIds', '[]'::jsonb
    );
  end if;

  select *
  into va_row
  from public.payment_virtual_accounts
  where provider = 'bsi'
    and bank_code = 'BSI'
    and va_number = p_va_number
    and deleted_at is null
    and status = 'active'
  for update;

  if not found then
    raise exception 'Virtual Account BSI tidak ditemukan atau tidak aktif';
  end if;

  insert into public.payment_va_transactions (
    virtual_account_id,
    provider,
    bank_code,
    event_id,
    transaction_reference,
    paid_at,
    amount,
    status,
    raw_payload
  )
  values (
    va_row.id,
    'bsi',
    'BSI',
    p_event_id,
    coalesce(nullif(p_transaction_reference, ''), p_event_id),
    coalesce(p_paid_at, now()),
    p_amount,
    'received',
    coalesce(p_raw_payload, '{}'::jsonb)
  )
  returning * into transaction_row;

  if va_row.mahasiswa_id is not null then
    for bill_row in
      select t.*
      from public.tagihan t
      where t.mahasiswa_id = va_row.mahasiswa_id
        and t.status = 'Belum Lunas'
        and t.deleted_at is null
      order by t.jatuh_tempo asc, t.created_at asc
      for update
    loop
      exit when remaining <= 0;

      select coalesce(sum(p.nominal), 0)
      into existing_paid
      from public.pembayaran p
      where p.tagihan_id = bill_row.id
        and p.status = 'Terverifikasi';

      bill_remaining := greatest(bill_row.nominal - existing_paid, 0);
      if bill_remaining <= 0 then
        update public.tagihan set status = 'Lunas', updated_at = now() where id = bill_row.id;
        continue;
      end if;

      payment_amount := least(remaining, bill_remaining);

      insert into public.pembayaran (
        tagihan_id,
        nominal,
        metode,
        provider,
        provider_reference,
        status,
        verified_at
      )
      values (
        bill_row.id,
        payment_amount,
        'VA Bank BSI',
        'bsi',
        transaction_row.id::text,
        'Terverifikasi',
        coalesce(p_paid_at, now())
      )
      returning id into payment_id;

      payment_ids := payment_ids || jsonb_build_array(payment_id);
      allocated := allocated + payment_amount;
      remaining := remaining - payment_amount;

      if payment_amount >= bill_remaining then
        update public.tagihan set status = 'Lunas', updated_at = now() where id = bill_row.id;
      end if;
    end loop;
  elsif va_row.pmb_pendaftaran_id is not null then
    select *
    into registration_row
    from public.pmb_pendaftaran
    where id = va_row.pmb_pendaftaran_id
    for update;

    if not found then
      raise exception 'Pendaftaran PMB untuk Virtual Account tidak ditemukan';
    end if;

    select coalesce(sum(p.nominal), 0)
    into existing_paid
    from public.pmb_pembayaran p
    where p.pmb_pendaftaran_id = registration_row.id
      and p.status = 'Terverifikasi';

    invoice_remaining := greatest(registration_row.invoice_amount - existing_paid, 0);
    payment_amount := least(remaining, invoice_remaining);

    if payment_amount > 0 then
      insert into public.pmb_pembayaran (
        pmb_pendaftaran_id,
        nominal,
        metode,
        provider,
        provider_reference,
        status,
        catatan,
        verified_at
      )
      values (
        registration_row.id,
        payment_amount,
        'VA Bank',
        'bsi',
        transaction_row.id::text,
        'Terverifikasi',
        case
          when payment_amount < invoice_remaining then 'Pembayaran parsial VA BSI.'
          else 'Pembayaran VA BSI.'
        end,
        coalesce(p_paid_at, now())
      )
      returning id into payment_id;

      payment_ids := payment_ids || jsonb_build_array(payment_id);
      allocated := allocated + payment_amount;
      remaining := remaining - payment_amount;
    end if;

    if existing_paid + payment_amount >= registration_row.invoice_amount then
      update public.pmb_pendaftaran
      set status_pembayaran = 'paid',
          status_pendaftaran = 'Verified',
          status_seleksi = 'VERIFIKASI',
          verified_at = coalesce(verified_at, now()),
          updated_at = now()
      where id = registration_row.id;
    elsif payment_amount > 0 then
      update public.pmb_pendaftaran
      set status_pembayaran = 'pending',
          status_pendaftaran = 'Waiting Payment',
          updated_at = now()
      where id = registration_row.id;
    end if;
  end if;

  deposit := greatest(remaining, 0);

  if deposit > 0 then
    update public.payment_virtual_accounts
    set balance = balance + deposit,
        last_sync_at = now(),
        updated_at = now()
    where id = va_row.id
    returning balance into balance_after;

    insert into public.payment_deposit_ledger (
      virtual_account_id,
      pmb_pendaftaran_id,
      mahasiswa_id,
      source_transaction_id,
      direction,
      amount,
      balance_after,
      description
    )
    values (
      va_row.id,
      va_row.pmb_pendaftaran_id,
      va_row.mahasiswa_id,
      transaction_row.id,
      'credit',
      deposit,
      balance_after,
      case
        when allocated > 0 then 'Kelebihan pembayaran VA BSI'
        else 'Deposit pembayaran VA BSI'
      end
    );
  else
    update public.payment_virtual_accounts
    set last_sync_at = now(), updated_at = now()
    where id = va_row.id;
  end if;

  update public.payment_va_transactions
  set allocated_amount = allocated,
      deposit_amount = deposit,
      status = 'processed',
      notes = case when deposit > 0 then 'Sebagian/seluruh pembayaran masuk deposit.' else null end
  where id = transaction_row.id;

  return jsonb_build_object(
    'received', true,
    'duplicate', false,
    'requiresReconciliation', false,
    'transactionId', transaction_row.id,
    'allocated', allocated,
    'deposit', deposit,
    'paymentIds', payment_ids
  );
end;
$$;

revoke all on function public.process_bsi_va_payment(text, text, numeric, timestamptz, text, jsonb)
  from public, anon, authenticated;
grant execute on function public.process_bsi_va_payment(text, text, numeric, timestamptz, text, jsonb)
  to service_role;

