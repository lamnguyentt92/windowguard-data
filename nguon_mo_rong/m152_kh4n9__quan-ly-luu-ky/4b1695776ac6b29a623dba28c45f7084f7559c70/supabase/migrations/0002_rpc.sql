-- =============================================================================
-- 0002_rpc.sql — Hai cổng ghi duy nhất của hệ thống.
--
-- QUY TẮC BẤT DI BẤT DỊCH: app KHÔNG BAO GIỜ tự đọc số dư rồi tính rồi ghi.
-- Mọi thay đổi số dư / tồn kho / số phiếu đều phải đi qua 2 function dưới đây.
-- Chúng chạy trong 1 transaction, có SELECT ... FOR UPDATE để khóa dòng,
-- nên 2 người thao tác cùng lúc không thể trừ tiền 2 lần.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Helper: các mốc thời gian theo giờ Việt Nam (Supabase now() là UTC).
-- -----------------------------------------------------------------------------
create or replace function vn_today() returns date
language sql stable as $$
  select (now() at time zone 'Asia/Ho_Chi_Minh')::date;
$$;

create or replace function vn_month_start() returns timestamptz
language sql stable as $$
  select date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')
         at time zone 'Asia/Ho_Chi_Minh';
$$;

create or replace function vn_day_start() returns timestamptz
language sql stable as $$
  select date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh')
         at time zone 'Asia/Ho_Chi_Minh';
$$;

-- Đọc 1 giá trị cấu hình dạng scalar.
create or replace function setting_text(p_key text) returns text
language sql stable as $$
  select value #>> '{}' from app_settings where key = p_key;
$$;

-- Hạn mức tháng áp dụng cho 1 phạm nhân: ưu tiên hạn mức riêng, không có thì lấy mặc định.
create or replace function effective_monthly_limit(p_prisoner prisoners) returns bigint
language sql stable as $$
  select coalesce(p_prisoner.monthly_limit, nullif(setting_text('default_monthly_limit'), '')::bigint);
$$;

-- Đã chi bao nhiêu trong tháng này (chỉ tính giao dịch mua căng tin).
create or replace function spent_this_month(p_prisoner_id uuid) returns bigint
language sql stable as $$
  select coalesce(sum(-amount), 0)
  from transactions
  where prisoner_id = p_prisoner_id
    and type = 'purchase'
    and created_at >= vn_month_start();
$$;

-- =============================================================================
-- checkout_order — bán hàng căng tin.
--
-- Client CHỈ gửi product_id + quantity. Giá luôn lấy từ DB, nên không thể
-- sửa giá từ trình duyệt. Trả về jsonb để màn hình POS cập nhật ngay.
-- =============================================================================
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
begin
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'GIO_HANG_RONG';
  end if;

  -- Khóa phạm nhân: mọi thao tác khác trên cùng người này phải chờ.
  select * into v_prisoner from prisoners where id = p_prisoner_id for update;
  if not found then
    raise exception 'KHONG_TIM_THAY_PHAM_NHAN';
  end if;

  -- Gộp các dòng trùng sản phẩm lại, tránh trừ kho 2 lần cho cùng 1 mặt hàng.
  select jsonb_agg(jsonb_build_object('product_id', product_id, 'quantity', qty))
  into v_agg
  from (
    select (e ->> 'product_id')::uuid as product_id,
           sum((e ->> 'quantity')::int) as qty
    from jsonb_array_elements(p_items) as e
    group by 1
  ) t;

  -- Khóa từng sản phẩm theo thứ tự id để tránh deadlock, kiểm tra tồn kho,
  -- và tính tiền bằng giá trong DB.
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

  -- Hạn mức chi tiêu tháng.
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

  -- Cấp số phiếu. Upsert này khóa dòng (business_date) nên 2 quầy bán cùng lúc
  -- vẫn nhận 2 số khác nhau, không bao giờ trùng.
  insert into receipt_counters (business_date, last_seq)
  values (vn_today(), 1)
  on conflict (business_date)
    do update set last_seq = receipt_counters.last_seq + 1
  returning last_seq into v_seq;

  v_receipt_no := 'PT-' || to_char(vn_today(), 'YYYYMMDD') || '-' || lpad(v_seq::text, 3, '0');

  insert into orders (receipt_no, prisoner_id, staff_name, total, limit_exceeded, note)
  values (v_receipt_no, p_prisoner_id, p_staff_name, v_total, v_over, p_note)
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
    'order_id',       v_order_id,
    'receipt_no',     v_receipt_no,
    'total',          v_total,
    'balance_before', v_prisoner.balance,
    'balance_after',  v_balance,
    'limit_exceeded', v_over
  );
end $$;

-- =============================================================================
-- create_transaction — nộp tiền / rút tiền / điều chỉnh sổ lưu ký.
-- Không nhận type='purchase' (việc đó của checkout_order).
-- =============================================================================
create or replace function create_transaction(
  p_prisoner_id uuid,
  p_type        tx_type,
  p_amount      bigint,
  p_description text default null,
  p_created_by  text default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_prisoner prisoners%rowtype;
  v_signed   bigint;
  v_balance  bigint;
begin
  if p_type = 'purchase' then
    raise exception 'LOAI_GIAO_DICH_KHONG_HOP_LE';
  end if;
  if p_amount is null or p_amount = 0 then
    raise exception 'SO_TIEN_KHONG_HOP_LE';
  end if;

  select * into v_prisoner from prisoners where id = p_prisoner_id for update;
  if not found then
    raise exception 'KHONG_TIM_THAY_PHAM_NHAN';
  end if;

  -- Chuẩn hóa dấu: nộp luôn dương, rút luôn âm, điều chỉnh giữ nguyên dấu.
  v_signed := case p_type
                when 'deposit'    then abs(p_amount)
                when 'withdrawal' then -abs(p_amount)
                else p_amount
              end;

  v_balance := v_prisoner.balance + v_signed;
  if v_balance < 0 then
    raise exception 'SO_DU_KHONG_DU';
  end if;

  insert into transactions (prisoner_id, type, amount, balance_after, description, created_by)
  values (p_prisoner_id, p_type, v_signed, v_balance, p_description, p_created_by);

  update prisoners set balance = v_balance where id = p_prisoner_id;

  return jsonb_build_object(
    'balance_before', v_prisoner.balance,
    'balance_after',  v_balance,
    'amount',         v_signed
  );
end $$;

-- =============================================================================
-- adjust_stock — nhập thêm hàng vào kho, hoặc điều chỉnh giảm.
-- Cộng trừ ngay trong câu UPDATE (không đọc rồi ghi) nên không bị mất lượt
-- khi hai người cùng nhập hàng một lúc.
-- =============================================================================
create or replace function adjust_stock(
  p_product_id uuid,
  p_delta      int
) returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_new int;
begin
  if p_delta = 0 then
    raise exception 'SO_LUONG_KHONG_HOP_LE';
  end if;

  update products
    set stock_quantity = stock_quantity + p_delta
  where id = p_product_id
  returning stock_quantity into v_new;

  if not found then
    raise exception 'KHONG_TIM_THAY_SAN_PHAM';
  end if;

  if v_new < 0 then
    raise exception 'TON_KHO_KHONG_DU';
  end if;

  return v_new;
end $$;

-- =============================================================================
-- dashboard_overview — gom số liệu trang tổng quan vào một lượt gọi, thay vì
-- kéo toàn bộ danh sách phạm nhân về rồi cộng ở tầng ứng dụng.
-- =============================================================================
create or replace function dashboard_overview() returns jsonb
language sql
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'total_balance',      coalesce((select sum(balance) from prisoners where status = 'active'), 0),
    'active_prisoners',   (select count(*) from prisoners where status = 'active'),
    'total_prisoners',    (select count(*) from prisoners),
    'today_revenue',      coalesce((select sum(total) from orders where created_at >= vn_day_start()), 0),
    'today_order_count',  (select count(*) from orders where created_at >= vn_day_start()),
    'today_deposits',     coalesce((select sum(amount)  from transactions where type = 'deposit'    and created_at >= vn_day_start()), 0),
    'today_purchases',    coalesce((select sum(-amount) from transactions where type = 'purchase'   and created_at >= vn_day_start()), 0),
    'today_withdrawals',  coalesce((select sum(-amount) from transactions where type = 'withdrawal' and created_at >= vn_day_start()), 0)
  );
$$;

-- =============================================================================
-- Quyền: chỉ service_role được gọi. Không ai khác chạm được vào các cổng ghi này.
-- =============================================================================
revoke all on function checkout_order(uuid, text, jsonb, text, boolean) from public;
revoke all on function create_transaction(uuid, tx_type, bigint, text, text) from public;
revoke all on function adjust_stock(uuid, int) from public;
revoke all on function dashboard_overview() from public;
grant execute on function checkout_order(uuid, text, jsonb, text, boolean) to service_role;
grant execute on function create_transaction(uuid, tx_type, bigint, text, text) to service_role;
grant execute on function adjust_stock(uuid, int) to service_role;
grant execute on function dashboard_overview() to service_role;

grant select, insert, update, delete
  on prisoners, products, orders, order_items, transactions, app_settings, receipt_counters
  to service_role;
