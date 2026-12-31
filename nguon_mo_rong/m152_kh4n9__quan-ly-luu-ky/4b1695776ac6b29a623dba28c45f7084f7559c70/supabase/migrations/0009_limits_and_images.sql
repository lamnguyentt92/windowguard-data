-- =============================================================================
-- 0009 — Hạn mức mỗi lần mua, ảnh/icon hàng hóa, giới hạn thời hạn khôi phục
--
-- Ba việc gộp một migration vì cùng đụng vào `app_settings` và cùng một lượt chạy.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Ảnh và icon cho hàng hóa
-- -----------------------------------------------------------------------------
--
-- Hai trường để trại chọn cách nào cũng được:
--   - `image_url`: ảnh thật, dán đường dẫn vào
--   - `icon`: một ký tự ngắn (emoji) khi không có ảnh
-- Không có cả hai thì giao diện hiện chữ cái đầu của tên hàng.

alter table products add column if not exists image_url text;
alter table products add column if not exists icon      text;

-- -----------------------------------------------------------------------------
-- 2. Hạn mức cho MỘT lần mua
-- -----------------------------------------------------------------------------
--
-- Khác hạn mức tháng ở chỗ nó chặn một hóa đơn quá lớn, chứ không quan tâm đã
-- chi bao nhiêu trong tháng. Cần cả hai: hạn mức tháng chặn chi tiêu rải rác,
-- hạn mức mỗi lần chặn một cú mua sạch sành sanh.

alter table orders add column if not exists over_per_purchase boolean not null default false;

-- -----------------------------------------------------------------------------
-- 3. Cài đặt mặc định cho ba thứ mới
-- -----------------------------------------------------------------------------
--
-- `max_per_purchase` = 0 nghĩa là KHÔNG giới hạn. Mặc định 0 để trại đang chạy
-- không bị chặn bán hàng đột ngột sau khi cập nhật.
-- `restore_window_days` = 7: chỉ khôi phục được thay đổi trong vòng 7 ngày gần
-- nhất. Khôi phục một thay đổi từ nửa năm trước là ghi đè lên rất nhiều sửa đổi
-- hợp lệ đã xảy ra sau đó.

insert into app_settings (key, value) values
  ('max_per_purchase',         '0'::jsonb),
  ('enforce_max_per_purchase', 'false'::jsonb),
  ('restore_window_days',      '7'::jsonb)
on conflict (key) do nothing;

-- -----------------------------------------------------------------------------
-- 4. Bán hàng — thêm kiểm tra hạn mức mỗi lần mua
-- -----------------------------------------------------------------------------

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

  -- Hạn mức cho MỘT lần mua. Kiểm trước hạn mức tháng vì đây là điều kiện chặt
  -- hơn và thông báo lỗi cụ thể hơn cho người bán.
  v_per_limit   := coalesce(nullif(setting_text('max_per_purchase'), '')::bigint, 0);
  v_per_enforce := coalesce(setting_text('enforce_max_per_purchase')::boolean, false);

  if v_per_limit > 0 and v_total > v_per_limit then
    v_over_per := true;
    if v_per_enforce and not p_force_over_limit then
      raise exception 'VUOT_HAN_MUC_MOI_LAN';
    end if;
  end if;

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

  insert into receipt_counters (business_date, last_seq)
  values (vn_today(), 1)
  on conflict (business_date)
    do update set last_seq = receipt_counters.last_seq + 1
  returning last_seq into v_seq;

  v_receipt_no := 'PT-' || to_char(vn_today(), 'YYYYMMDD') || '-' || lpad(v_seq::text, 3, '0');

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
-- 5. Khôi phục — giới hạn theo số ngày cài trong Cài đặt
-- -----------------------------------------------------------------------------
--
-- Khôi phục một thay đổi từ lâu là ghi đè lên mọi sửa đổi hợp lệ đã xảy ra sau
-- đó. Cửa sổ thời gian giữ cho việc này chỉ dùng để sửa sai sót gần đây.

create or replace function restore_activity(p_log_id bigint)
returns jsonb
language plpgsql security definer set search_path = public
as $$
declare
  v_log        activity_log%rowtype;
  v_before     jsonb;
  v_now        bigint;
  v_want       bigint;
  v_cell       text;
  v_restored   text;
  v_days       int;
  v_old_code   text;
begin
  select * into v_log from activity_log where id = p_log_id;
  if not found then
    raise exception 'KHONG_TIM_THAY_NHAT_KY';
  end if;

  v_days := coalesce(nullif(setting_text('restore_window_days'), '')::int, 0);
  if v_days > 0 and v_log.at < now() - make_interval(days => v_days) then
    raise exception 'QUA_HAN_KHOI_PHUC|%', v_days;
  end if;

  v_before := v_log.row_before;

  if v_before is null and v_log.action <> 'create' then
    raise exception 'KHONG_CO_DU_LIEU_KHOI_PHUC';
  end if;

  if v_log.entity_type in ('transaction', 'order') or v_log.action = 'restore' then
    raise exception 'KHONG_HO_TRO_KHOI_PHUC';
  end if;

  if v_log.entity_type = 'prisoner' then
    if v_log.action = 'create' then
      if exists (select 1 from transactions where prisoner_id = (v_log.entity_id)::uuid)
         or exists (select 1 from orders where prisoner_id = (v_log.entity_id)::uuid) then
        raise exception 'KHONG_XOA_DUOC_VI_CO_GIAO_DICH';
      end if;
      delete from prisoners where id = (v_log.entity_id)::uuid;
      v_restored := 'hoàn tác việc tạo hồ sơ';

    elsif v_log.action = 'delete' then
      select code into v_old_code from cells where code = v_before->>'cell_block';

      insert into prisoners (
        id, code, full_name, date_of_birth, gender, arrival_date,
        cell_block, status, balance, monthly_limit, note
      ) values (
        (v_log.entity_id)::uuid,
        v_before->>'code',
        v_before->>'full_name',
        nullif(v_before->>'date_of_birth', '')::date,
        nullif(v_before->>'gender', ''),
        nullif(v_before->>'arrival_date', '')::date,
        v_old_code,
        coalesce(nullif(v_before->>'status', ''), 'active'),
        0,
        nullif(v_before->>'monthly_limit', '')::bigint,
        nullif(v_before->>'note', '')
      );

      v_want := coalesce((v_before->>'balance')::bigint, 0);
      if v_want <> 0 then
        perform apply_balance_adjustment(
          (v_log.entity_id)::uuid, v_want,
          'Khôi phục hồ sơ theo nhật ký #' || p_log_id, null);
      end if;
      v_restored := 'dựng lại hồ sơ đã xoá';

    else
      select code into v_cell from cells where code = v_before->>'cell_block';

      update prisoners set
        code          = v_before->>'code',
        full_name     = v_before->>'full_name',
        date_of_birth = nullif(v_before->>'date_of_birth', '')::date,
        gender        = nullif(v_before->>'gender', ''),
        arrival_date  = nullif(v_before->>'arrival_date', '')::date,
        cell_block    = v_cell,
        status        = coalesce(nullif(v_before->>'status', ''), 'active'),
        monthly_limit = nullif(v_before->>'monthly_limit', '')::bigint,
        note          = nullif(v_before->>'note', '')
      where id = (v_log.entity_id)::uuid;

      if not found then
        raise exception 'KHONG_TIM_THAY_PHAM_NHAN';
      end if;

      select balance into v_now from prisoners where id = (v_log.entity_id)::uuid;
      v_want := coalesce((v_before->>'balance')::bigint, v_now);
      if v_now is distinct from v_want then
        perform apply_balance_adjustment(
          (v_log.entity_id)::uuid, v_want,
          'Khôi phục số dư theo nhật ký #' || p_log_id, null);
      end if;

      v_restored := 'hồ sơ phạm nhân';
    end if;

  elsif v_log.entity_type = 'cell' then
    if v_log.action = 'create' then
      delete from cells where code = v_log.entity_id;
      v_restored := 'hoàn tác việc thêm buồng';
    elsif v_log.action = 'delete' then
      insert into cells (code, capacity, note, active)
      values (
        v_before->>'code',
        nullif(v_before->>'capacity', '')::int,
        nullif(v_before->>'note', ''),
        coalesce((v_before->>'active')::boolean, true)
      );
      v_restored := 'dựng lại buồng đã xoá';
    else
      update cells set
        code     = v_before->>'code',
        capacity = nullif(v_before->>'capacity', '')::int,
        note     = nullif(v_before->>'note', ''),
        active   = coalesce((v_before->>'active')::boolean, true)
      where code = v_log.entity_id;

      if not found then
        raise exception 'KHONG_TIM_THAY_BUONG';
      end if;
      v_restored := 'buồng giam';
    end if;

  elsif v_log.entity_type = 'product' then
    if v_log.action = 'create' then
      delete from products where id = (v_log.entity_id)::uuid;
      v_restored := 'hoàn tác việc thêm hàng hóa';
    elsif v_log.action = 'delete' then
      insert into products (id, code, name, unit, price, stock_quantity, active, image_url, icon)
      values (
        (v_log.entity_id)::uuid,
        nullif(v_before->>'code', ''),
        v_before->>'name',
        v_before->>'unit',
        (v_before->>'price')::bigint,
        (v_before->>'stock_quantity')::int,
        coalesce((v_before->>'active')::boolean, true),
        nullif(v_before->>'image_url', ''),
        nullif(v_before->>'icon', '')
      );
      v_restored := 'dựng lại hàng hóa đã xoá';
    else
      update products set
        code           = nullif(v_before->>'code', ''),
        name           = v_before->>'name',
        unit           = v_before->>'unit',
        price          = (v_before->>'price')::bigint,
        stock_quantity = (v_before->>'stock_quantity')::int,
        active         = coalesce((v_before->>'active')::boolean, true),
        image_url      = nullif(v_before->>'image_url', ''),
        icon           = nullif(v_before->>'icon', '')
      where id = (v_log.entity_id)::uuid;

      if not found then
        raise exception 'KHONG_TIM_THAY_HANG_HOA';
      end if;
      v_restored := 'hàng hóa';
    end if;

  elsif v_log.entity_type = 'settings' then
    update app_settings set value = v_before->'value' where key = v_log.entity_id;
    if not found then
      raise exception 'KHONG_TIM_THAY_CAI_DAT';
    end if;
    v_restored := 'cài đặt';

  else
    raise exception 'KHONG_HO_TRO_KHOI_PHUC';
  end if;

  perform log_activity(
    'restore', v_log.entity_type, v_log.entity_id, v_log.entity_label, null,
    'Khôi phục ' || v_restored || ' về trạng thái trước thay đổi lúc '
      || to_char(v_log.at, 'DD/MM/YYYY HH24:MI') || ' (nhật ký #' || p_log_id || ')',
    '[]'::jsonb, jsonb_build_object('restored_log_id', p_log_id)
  );

  return jsonb_build_object('restored', v_restored, 'log_id', p_log_id);
end $$;

-- -----------------------------------------------------------------------------
-- 6. Nhật ký hàng hóa — ghi cả ảnh và icon
-- -----------------------------------------------------------------------------

create or replace function log_product_change() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_changes jsonb := '[]'::jsonb;
  v_label   text;
  v_desc    text;
begin
  if tg_op = 'DELETE' then
    perform log_activity(
      'delete', 'product', old.id::text, old.name, null,
      'Xoá hàng hóa ' || old.name, '[]'::jsonb, '{}'::jsonb, to_jsonb(old), null
    );
    return old;
  end if;

  v_label := coalesce(new.code || ' — ', '') || new.name;

  if tg_op = 'INSERT' then
    perform log_activity(
      'create', 'product', new.id::text, v_label, null,
      'Thêm hàng hóa ' || v_label || ', giá ' || vn_money(new.price) || '/' || new.unit
        || ', tồn ban đầu ' || new.stock_quantity || '.',
      '[]'::jsonb, jsonb_build_object('product_id', new.id), null, to_jsonb(new)
    );
    return new;
  end if;

  v_changes := v_changes || coalesce(diff_field('name',           'Tên hàng',  old.name,  new.name), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('code',           'Mã hàng',   old.code,  new.code), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('unit',           'Đơn vị',    old.unit,  new.unit), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('price',          'Giá bán',   vn_money(old.price), vn_money(new.price)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('stock_quantity', 'Tồn kho',   old.stock_quantity::text, new.stock_quantity::text), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('active',         'Đang bán',  case when old.active then 'Có' else 'Không' end,
                                                                               case when new.active then 'Có' else 'Không' end), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('image_url',      'Ảnh',       old.image_url, new.image_url), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('icon',           'Icon',      old.icon, new.icon), '[]'::jsonb);

  if jsonb_array_length(v_changes) = 0 then
    return new;
  end if;

  v_desc := 'Sửa hàng hóa ' || v_label || ': ' || describe_changes(v_changes);

  perform log_activity(
    'update', 'product', new.id::text, v_label, null, v_desc, v_changes,
    jsonb_build_object('product_id', new.id), to_jsonb(old), to_jsonb(new)
  );

  return new;
end $$;
