-- =============================================================================
-- 0005 — Điều chỉnh số dư lưu ký khi nhập danh sách từ Excel
--
-- File danh sách tổng có cột "tổng còn". Khi con số đó lệch với số dư trong app,
-- phần chênh lệch được ghi thành MỘT GIAO DỊCH ĐIỀU CHỈNH, kèm số phiếu in được
-- cho phạm nhân ký. Nhờ vậy số dư vẫn luôn bằng tổng các giao dịch — bất biến
-- quan trọng nhất của sổ cái — chứ không bị sửa thẳng.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

-- Số phiếu điều chỉnh, để riêng thay vì dùng chung `receipt_counters`.
--
-- Dùng chung thì số phiếu bán hàng và số phiếu điều chỉnh đan xen nhau, mỗi dãy
-- đều nhảy số. Để riêng thì mỗi dãy liền mạch — và quan trọng hơn, không phải
-- sửa `checkout_order`, tức không đụng vào đường bán hàng đang chạy tốt.
create table if not exists adjustment_counters (
  business_date date primary key,
  last_seq      int not null
);

-- Số phiếu in trên phiếu điều chỉnh.
--
-- Cột này trước đây chưa có vì giao dịch chưa từng được in ra giấy — chỉ hóa đơn
-- bán hàng mới có số phiếu, lấy từ bảng orders.
alter table transactions add column if not exists receipt_no text;

create unique index if not exists idx_transactions_receipt_no
  on transactions (receipt_no) where receipt_no is not null;

-- -----------------------------------------------------------------------------
-- Đặt số dư về một con số đích, ghi phần chênh lệch thành giao dịch điều chỉnh
-- -----------------------------------------------------------------------------

create or replace function apply_balance_adjustment(
  p_prisoner_id    uuid,
  p_target_balance bigint,
  p_description    text default null,
  p_created_by     text default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_prisoner prisoners%rowtype;
  v_delta    bigint;
  v_seq      int;
  v_receipt  text;
  v_tx_id    uuid;
begin
  if p_target_balance is null or p_target_balance < 0 then
    raise exception 'SO_DU_KHONG_DU';
  end if;

  -- Khoá dòng TRƯỚC khi đọc, rồi mới tính chênh lệch.
  --
  -- Đây là điểm mấu chốt. Cách làm ngây thơ là đọc số dư ở tầng ứng dụng, tính
  -- chênh lệch, rồi gọi hàm cộng/trừ đúng chênh lệch đó. Nếu giữa lúc đọc và lúc
  -- ghi có một lượt bán hàng xen vào, số dư đã đổi mà chênh lệch thì vẫn là con
  -- số cũ — kết quả sai, và sai âm thầm. Đặt thẳng về con số đích sau khi đã khoá
  -- dòng thì không có khe hở đó.
  select * into v_prisoner from prisoners where id = p_prisoner_id for update;
  if not found then
    raise exception 'KHONG_TIM_THAY_PHAM_NHAN';
  end if;

  v_delta := p_target_balance - v_prisoner.balance;

  -- Không lệch thì không ghi gì và không cấp số phiếu — tránh sinh ra hàng loạt
  -- phiếu điều chỉnh 0 đồng mỗi lần nhập.
  if v_delta = 0 then
    return null;
  end if;

  insert into adjustment_counters (business_date, last_seq)
  values (vn_today(), 1)
  on conflict (business_date)
    do update set last_seq = adjustment_counters.last_seq + 1
  returning last_seq into v_seq;

  -- lpad CẮT BỚT khi chuỗi dài hơn độ dài đích, nên phải chừa trường hợp vượt 999.
  v_receipt := 'DC-' || to_char(vn_today(), 'YYYYMMDD') || '-' ||
               case when v_seq < 1000 then lpad(v_seq::text, 3, '0') else v_seq::text end;

  insert into transactions (
    prisoner_id, type, amount, balance_after, description, created_by, receipt_no
  ) values (
    p_prisoner_id, 'adjustment', v_delta, p_target_balance,
    p_description, p_created_by, v_receipt
  )
  returning id into v_tx_id;

  update prisoners set balance = p_target_balance where id = p_prisoner_id;

  return jsonb_build_object(
    'prisoner_id',    p_prisoner_id,
    'transaction_id', v_tx_id,
    'receipt_no',     v_receipt,
    'balance_before', v_prisoner.balance,
    'balance_after',  p_target_balance,
    'amount',         v_delta
  );
end $$;

revoke execute on function apply_balance_adjustment(uuid, bigint, text, text) from public;
grant execute on function apply_balance_adjustment(uuid, bigint, text, text) to service_role;

-- -----------------------------------------------------------------------------
-- import_prisoners — bản mới, thêm phần điều chỉnh số dư
-- -----------------------------------------------------------------------------
--
-- Phải drop bản 4 tham số trước: create or replace với danh sách tham số khác sẽ
-- tạo ra một hàm MỚI song song, để lại hai bản trùng tên và PostgREST không biết
-- gọi bản nào.

drop function if exists import_prisoners(jsonb, jsonb, uuid[], text);

create or replace function import_prisoners(
  p_creates      jsonb,
  p_updates      jsonb,
  p_transfer_ids uuid[] default '{}',
  p_note         text   default null,
  -- [{prisoner_id, target_balance, description, created_by}]
  p_adjustments  jsonb  default '[]'::jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_created     int := 0;
  v_updated     int := 0;
  v_transferred int := 0;
  v_adjusted    int := 0;
  v_receipts    jsonb := '[]'::jsonb;
  v_next        int;
  v_row         jsonb;
  v_code        text;
  v_new_id      uuid;
  v_result      jsonb;
begin
  select coalesce(max(nullif(regexp_replace(code, '\D', '', 'g'), '')::int), 0)
    into v_next
    from prisoners
   where code like 'PN-%';

  -- ---------------------------------------------------------------------------
  -- 1. Hồ sơ mới
  -- ---------------------------------------------------------------------------
  for v_row in select value from jsonb_array_elements(coalesce(p_creates, '[]'::jsonb))
  loop
    v_next := v_next + 1;

    v_code := 'PN-' || case
                         when v_next < 10000 then lpad(v_next::text, 4, '0')
                         else v_next::text
                       end;

    insert into prisoners (
      code, full_name, date_of_birth, gender, arrival_date,
      cell_block, status, monthly_limit, note
    ) values (
      v_code,
      v_row->>'full_name',
      nullif(v_row->>'date_of_birth', '')::date,
      nullif(v_row->>'gender', ''),
      nullif(v_row->>'arrival_date', '')::date,
      nullif(v_row->>'cell_block', ''),
      coalesce(nullif(v_row->>'status', ''), 'active'),
      nullif(v_row->>'monthly_limit', '')::bigint,
      nullif(v_row->>'note', '')
    )
    returning id into v_new_id;

    v_created := v_created + 1;

    -- Hồ sơ mới mà file có ghi số dư thì phải ghi luôn khoản tiền đó. Bỏ qua thì
    -- phạm nhân được tạo với số dư 0 và tiền của họ biến mất cho tới lần nhập sau.
    if nullif(v_row->>'balance', '') is not null then
      v_result := apply_balance_adjustment(
        v_new_id,
        (v_row->>'balance')::bigint,
        -- Chi tiết do người dùng viết cho phiếu; để trống thì dùng câu mặc định.
        coalesce(nullif(v_row->>'balance_note', ''), 'Số dư ban đầu theo danh sách nhập'),
        nullif(v_row->>'balance_by', '')
      );
      if v_result is not null then
        v_adjusted := v_adjusted + 1;
        v_receipts := v_receipts || v_result;
      end if;
    end if;
  end loop;

  -- ---------------------------------------------------------------------------
  -- 2. Cập nhật hồ sơ đã có
  -- ---------------------------------------------------------------------------
  for v_row in select value from jsonb_array_elements(coalesce(p_updates, '[]'::jsonb))
  loop
    update prisoners set
      full_name     = v_row->>'full_name',
      date_of_birth = nullif(v_row->>'date_of_birth', '')::date,
      gender        = nullif(v_row->>'gender', ''),
      arrival_date  = nullif(v_row->>'arrival_date', '')::date,
      cell_block    = nullif(v_row->>'cell_block', ''),
      status        = v_row->>'status',
      monthly_limit = nullif(v_row->>'monthly_limit', '')::bigint,
      note          = nullif(v_row->>'note', '')
    where id = (v_row->>'id')::uuid;

    if found then
      v_updated := v_updated + 1;
    end if;
  end loop;

  -- ---------------------------------------------------------------------------
  -- 3. Hồ sơ vắng mặt trong file → chuyển trạng thái
  -- ---------------------------------------------------------------------------
  if p_transfer_ids is not null and array_length(p_transfer_ids, 1) > 0 then
    update prisoners
       set status = 'transferred',
           note   = case
                      when p_note is null or p_note = '' then note
                      when note is null or note = ''     then p_note
                      else note || E'\n' || p_note
                    end
     where id = any(p_transfer_ids)
       and status = 'active';

    get diagnostics v_transferred = row_count;
  end if;

  -- ---------------------------------------------------------------------------
  -- 4. Điều chỉnh số dư cho hồ sơ đã có
  -- ---------------------------------------------------------------------------
  for v_row in select value from jsonb_array_elements(coalesce(p_adjustments, '[]'::jsonb))
  loop
    v_result := apply_balance_adjustment(
      (v_row->>'prisoner_id')::uuid,
      (v_row->>'target_balance')::bigint,
      nullif(v_row->>'description', ''),
      nullif(v_row->>'created_by', '')
    );

    if v_result is not null then
      v_adjusted := v_adjusted + 1;
      v_receipts := v_receipts || v_result;
    end if;
  end loop;

  return jsonb_build_object(
    'created',     v_created,
    'updated',     v_updated,
    'transferred', v_transferred,
    'adjusted',    v_adjusted,
    'adjustments', v_receipts
  );
end $$;

revoke execute on function import_prisoners(jsonb, jsonb, uuid[], text, jsonb) from public;
grant execute on function import_prisoners(jsonb, jsonb, uuid[], text, jsonb) to service_role;
