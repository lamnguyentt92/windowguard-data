-- =============================================================================
-- 0015 — Bật/tắt giới hạn tồn kho
--
-- Trại chưa cần giới hạn kho: hàng nhập về bán thẳng, không đếm. Trước migration
-- này thì không tắt được — `checkout_order` chặn bán khi `stock_quantity` không
-- đủ, và mọi mặt hàng nhập về đều mặc định tồn 0, nên quầy không bán được gì cho
-- tới khi ai đó vào "Nhập kho" từng món.
--
-- Hai tầng, như người dùng chốt:
--   - Cài đặt chung `enforce_stock` (app_settings), mặc định TẮT.
--   - `products.limit_stock` — mặt hàng tự đặt: NULL = theo cài đặt chung,
--     TRUE = có giới hạn, FALSE = không giới hạn.
--
-- Quy tắc duy nhất: `coalesce(limit_stock, enforce_stock)`. Bản TS của quy tắc
-- này là `limitsStock()` trong lib/types.ts — sửa một bên thì sửa cả hai.
--
-- Khi TẮT thì KHÔNG ĐỤNG TỚI KHO: không chặn, và cũng không trừ `stock_quantity`.
-- Số tồn cũ đứng yên; bật lại thì phải đếm và nhập lại kho thực tế.
--
-- Chạy migration này SAU 0013 và 0014. Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

alter table products add column if not exists limit_stock boolean;

-- -----------------------------------------------------------------------------
-- checkout_order — bản mới, tôn trọng công tắc tồn kho
-- -----------------------------------------------------------------------------
--
-- Chép nguyên bản ở 0012, chỉ đổi hai chỗ liên quan tới tồn kho. Giữ nguyên danh
-- sách tham số nên `create or replace` là đủ.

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
  v_enforce_stock boolean;
begin
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'GIO_HANG_RONG';
  end if;

  select * into v_prisoner from prisoners where id = p_prisoner_id for update;
  if not found then
    raise exception 'KHONG_TIM_THAY_PHAM_NHAN';
  end if;

  -- Đọc MỘT LẦN cho cả hóa đơn, không đọc lại trong vòng lặp.
  v_enforce_stock := coalesce(setting_text('enforce_stock')::boolean, false);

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

    -- Chỉ chặn khi mặt hàng này CÓ theo dõi tồn kho. Tắt thì bán bao nhiêu cũng được.
    if coalesce(v_prod.limit_stock, v_enforce_stock) and v_prod.stock_quantity < v_qty then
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

  -- Trừ kho CHỈ với mặt hàng có theo dõi tồn kho. Mặt hàng không theo dõi thì số
  -- tồn đứng yên — đó là ý nghĩa của "tắt": app không biết trong kho còn gì.
  update products p
    set stock_quantity = p.stock_quantity - x.quantity
  from jsonb_to_recordset(v_lines) as x(product_id uuid, quantity int)
  where p.id = x.product_id
    and coalesce(p.limit_stock, v_enforce_stock);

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

revoke execute on function checkout_order(uuid, text, jsonb, text, boolean) from public;
grant execute on function checkout_order(uuid, text, jsonb, text, boolean) to service_role;
