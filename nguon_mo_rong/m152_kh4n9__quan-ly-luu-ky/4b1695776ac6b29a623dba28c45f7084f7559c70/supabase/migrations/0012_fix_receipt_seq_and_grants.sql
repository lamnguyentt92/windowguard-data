-- =============================================================================
-- 0012 — Sửa ba lỗi tìm thấy khi rà soát toàn bộ
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. LỖI NGHIÊM TRỌNG: số phiếu bán hàng trùng sau 999 hóa đơn trong ngày
-- -----------------------------------------------------------------------------
--
-- `lpad` CẮT BỚT khi chuỗi dài hơn độ dài đích: lpad('1000', 3, '0') = '100'.
-- Nên hóa đơn thứ 1000 trong ngày nhận số 'PT-YYYYMMDD-100' — TRÙNG với hóa đơn
-- thứ 100. Chèn vào `orders` dính ràng buộc unique trên `receipt_no`, và từ đó
-- MỌI hóa đơn trong ngày đều thất bại cho tới khi sang ngày mới:
--
--   Hóa đơn 1000 -> PT-20260913-100
--   Hóa đơn 1001 -> duplicate key value violates unique constraint "orders_receipt_no_key"
--
-- Dự án đã biết cơ chế lỗi này và đã chặn ở hai chỗ khác (0004 và 0005, cả hai
-- đều có `case when ... then lpad(...) else ...::text end`), nhưng bỏ sót chính
-- hàm bán hàng — hàm chạy nhiều nhất.
--
-- Chép nguyên bản ở 0009, chỉ đổi đúng dòng sinh số phiếu.

create or replace function checkout_order(
  p_prisoner_id       uuid,
  p_staff_name        text,
  p_items             jsonb,
  p_note              text    default null,
  p_force_over_limit  boolean default false
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_prisoner   prisoners%rowtype;
  v_prod       products%rowtype;
  v_agg        jsonb;
  v_lines      jsonb := '[]'::jsonb;
  v_item       jsonb;
  v_qty        int;
  v_line       bigint;
  v_total      bigint := 0;
  v_order_id   uuid;
  v_receipt_no text;
  v_seq        int;
  v_balance    bigint;
  v_spent      bigint;
  v_limit      bigint;
  v_enforce    boolean;
  v_over       boolean := false;
  v_per_limit  bigint;
  v_per_enforce boolean;
  v_over_per   boolean := false;
begin
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'GIO_HANG_RONG';
  end if;

  select * into v_prisoner from prisoners where id = p_prisoner_id for update;
  if not found then
    raise exception 'KHONG_TIM_THAY_PHAM_NHAN';
  end if;

  select jsonb_agg(jsonb_build_object('product_id', product_id, 'quantity', qty))
  into v_agg
  from (
    select (e ->> 'product_id')::uuid as product_id,
           sum((e ->> 'quantity')::int) as qty
    from jsonb_array_elements(p_items) as e
    group by 1
  ) t;

  for v_item in
    select value from jsonb_array_elements(v_agg) order by value ->> 'product_id'
  loop
    select * into v_prod from products
      where id = (v_item ->> 'product_id')::uuid for update;
    if not found then
      raise exception 'KHONG_TIM_THAY_SAN_PHAM';
    end if;

    v_qty := (v_item ->> 'quantity')::int;
    if v_qty is null or v_qty <= 0 then
      raise exception 'SO_LUONG_KHONG_HOP_LE';
    end if;
    if v_prod.stock_quantity < v_qty then
      raise exception 'HET_HANG|%', v_prod.name;
    end if;

    v_line := v_prod.price * v_qty;
    v_total := v_total + v_line;

    v_lines := v_lines || jsonb_build_object(
      'product_id',   v_prod.id,
      'product_name', v_prod.name,
      'unit',         v_prod.unit,
      'unit_price',   v_prod.price,
      'quantity',     v_qty,
      'line_total',   v_line
    );
  end loop;

  v_per_limit   := coalesce(nullif(setting_text('max_per_purchase'), '')::bigint, 0);
  v_per_enforce := coalesce(setting_text('enforce_max_per_purchase')::boolean, false);

  if v_per_limit > 0 and v_total > v_per_limit then
    v_over_per := true;
    if v_per_enforce and not p_force_over_limit then
      raise exception 'VUOT_HAN_MUC_MOI_LAN';
    end if;
  end if;

  v_spent   := spent_this_month(p_prisoner_id);
  v_limit   := effective_monthly_limit(v_prisoner);
  v_enforce := coalesce(setting_text('enforce_monthly_limit')::boolean, false);

  if v_limit is not null and v_spent + v_total > v_limit then
    v_over := true;
    if v_enforce and not p_force_over_limit then
      raise exception 'VUOT_HAN_MUC_THANG';
    end if;
  end if;

  if v_prisoner.balance < v_total then
    raise exception 'SO_DU_KHONG_DU';
  end if;

  insert into receipt_counters (business_date, last_seq)
  values (vn_today(), 1)
  on conflict (business_date)
    do update set last_seq = receipt_counters.last_seq + 1
  returning last_seq into v_seq;

  -- lpad CẮT BỚT khi chuỗi dài hơn độ dài đích, nên phải chừa trường hợp vượt 999.
  -- Thiếu chỗ này thì hóa đơn thứ 1000 trong ngày nhận số trùng hóa đơn thứ 100
  -- và mọi hóa đơn sau đó đều thất bại.
  v_receipt_no := 'PT-' || to_char(vn_today(), 'YYYYMMDD') || '-' ||
                  case when v_seq < 1000 then lpad(v_seq::text, 3, '0') else v_seq::text end;

  insert into orders (receipt_no, prisoner_id, staff_name, total, limit_exceeded, over_per_purchase, note)
  values (v_receipt_no, p_prisoner_id, p_staff_name, v_total, v_over, v_over_per, p_note)
  returning id into v_order_id;

  insert into order_items (order_id, product_id, product_name, unit, unit_price, quantity, line_total)
  select v_order_id, x.product_id, x.product_name, x.unit, x.unit_price, x.quantity, x.line_total
  from jsonb_to_recordset(v_lines) as x(
    product_id uuid, product_name text, unit text,
    unit_price bigint, quantity int, line_total bigint
  );

  update products p
    set stock_quantity = p.stock_quantity - x.quantity
  from jsonb_to_recordset(v_lines) as x(product_id uuid, quantity int)
  where p.id = x.product_id;

  v_balance := v_prisoner.balance - v_total;

  insert into transactions (prisoner_id, type, amount, balance_after, order_id, description, created_by)
  values (p_prisoner_id, 'purchase', -v_total, v_balance, v_order_id,
          'Mua căng tin ' || v_receipt_no, p_staff_name);

  update prisoners set balance = v_balance where id = p_prisoner_id;

  return jsonb_build_object(
    'order_id',          v_order_id,
    'receipt_no',        v_receipt_no,
    'total',             v_total,
    'balance_before',    v_prisoner.balance,
    'balance_after',     v_balance,
    'limit_exceeded',    v_over,
    'over_per_purchase', v_over_per
  );
end $$;

-- -----------------------------------------------------------------------------
-- 2. Nhập danh sách: hai người nhập cùng lúc có thể đụng mã phạm nhân
-- -----------------------------------------------------------------------------
--
-- `select max(...)` không khoá gì cả. Hai cán bộ nhập hai file cùng lúc sẽ đọc
-- cùng một số lớn nhất, rồi cùng sinh ra một mã — bên commit sau dính unique và
-- MẤT TOÀN BỘ lần nhập của mình, kể cả các thay đổi hồ sơ đã tính xong.
--
-- Khoá tư vấn theo transaction: bên thứ hai chờ bên thứ nhất xong mới đọc số,
-- nên luôn nhận dải mã khác nhau. Khoá tự nhả khi transaction kết thúc.

create or replace function import_prisoners(
  p_creates      jsonb,
  p_updates      jsonb,
  p_transfer_ids uuid[] default '{}',
  p_note         text   default null,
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
  -- Khoá trước khi đọc số lớn nhất. Xem chú thích ở đầu mục 2.
  perform pg_advisory_xact_lock(hashtext('quan_ly_luu_ky:prisoner_code'));

  select coalesce(max(nullif(regexp_replace(code, '\D', '', 'g'), '')::int), 0)
    into v_next
    from prisoners
   where code like 'PN-%';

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

    if nullif(v_row->>'balance', '') is not null then
      v_result := apply_balance_adjustment(
        v_new_id,
        (v_row->>'balance')::bigint,
        coalesce(nullif(v_row->>'balance_note', ''), 'Số dư ban đầu theo danh sách nhập'),
        nullif(v_row->>'balance_by', '')
      );
      if v_result is not null then
        v_adjusted := v_adjusted + 1;
        v_receipts := v_receipts || v_result;
      end if;
    end if;
  end loop;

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

-- -----------------------------------------------------------------------------
-- 3. Hàm phụ trợ đang mở cho PUBLIC
-- -----------------------------------------------------------------------------
--
-- Mọi hàm ghi và hàm báo cáo đều đã bị `revoke ... from public`, nhưng các hàm
-- phụ trợ thì chưa. Mặc định của Postgres là PUBLIC được EXECUTE, nên PostgREST
-- phơi chúng ra thành endpoint gọi được bằng khoá `anon`.
--
-- Không rò rỉ dữ liệu (RLS chặn đọc), nhưng đây là lỗ hổng quyền tối thiểu: một
-- hàm đọc bảng mà không có `set search_path` sẽ resolve tên bảng theo search_path
-- của người gọi, và có thể trỏ nhầm đối tượng.

alter function setting_text(text) set search_path = public;
alter function effective_monthly_limit(prisoners) set search_path = public;
alter function spent_this_month(uuid) set search_path = public;

revoke execute on function setting_text(text) from public;
revoke execute on function effective_monthly_limit(prisoners) from public;
revoke execute on function spent_this_month(uuid) from public;
revoke execute on function vn_today() from public;
revoke execute on function vn_month_start() from public;
revoke execute on function vn_day_start() from public;
revoke execute on function vn_money(bigint) from public;
revoke execute on function vn_day(date) from public;
revoke execute on function vn_status(text) from public;
revoke execute on function vn_gender(text) from public;
revoke execute on function vn_tx_type(text) from public;
revoke execute on function diff_field(text, text, text, text) from public;
revoke execute on function describe_changes(jsonb) from public;

grant execute on function setting_text(text) to service_role;
grant execute on function effective_monthly_limit(prisoners) to service_role;
grant execute on function spent_this_month(uuid) to service_role;
grant execute on function vn_today() to service_role;
grant execute on function vn_month_start() to service_role;
grant execute on function vn_day_start() to service_role;
grant execute on function vn_money(bigint) to service_role;
grant execute on function vn_day(date) to service_role;
grant execute on function vn_status(text) to service_role;
grant execute on function vn_gender(text) to service_role;
grant execute on function vn_tx_type(text) to service_role;
grant execute on function diff_field(text, text, text, text) to service_role;
grant execute on function describe_changes(jsonb) to service_role;
