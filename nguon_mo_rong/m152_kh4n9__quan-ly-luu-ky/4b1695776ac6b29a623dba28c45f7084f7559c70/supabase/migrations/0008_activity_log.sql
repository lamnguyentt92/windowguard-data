-- =============================================================================
-- 0008 — Nhật ký hoạt động
--
-- Ghi lại MỌI thay đổi dữ liệu kèm mô tả đọc được bằng tiếng Việt: ai làm gì,
-- trên hồ sơ nào, từ giá trị nào sang giá trị nào.
--
-- Làm ở tầng database bằng trigger chứ không phải ở tầng ứng dụng, vì cách đó
-- KHÔNG THỂ QUÊN: thêm một chỗ ghi mới trong app mà quên gọi hàm log là mất dấu
-- vết, còn trigger thì tự chạy. Kể cả khi ai đó sửa thẳng trong Supabase SQL
-- Editor, log vẫn ghi.
--
-- Nhật ký bắt đầu từ lúc chạy migration này. Các thay đổi TRƯỚC ĐÓ không dựng
-- lại được — dữ liệu cũ không lưu lại giá trị trước khi sửa.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

create table if not exists activity_log (
  id           bigserial primary key,
  at           timestamptz not null default now(),
  -- 'create' | 'update' | 'delete' | 'sale' | 'import'
  action       text not null,
  -- 'prisoner' | 'cell' | 'product' | 'transaction' | 'settings' | 'order'
  entity_type  text not null,
  entity_id    text,
  -- Nhãn đọc được, ví dụ "PN-0001 — Nguyễn Văn An"
  entity_label text,
  -- Người thực hiện, khi biết. Không có đăng nhập nên nhiều thao tác sẽ trống.
  actor        text,
  description  text not null,
  -- [{field, label, from, to}] — để giao diện hiện bảng chi tiết
  changes      jsonb not null default '[]'::jsonb,
  meta         jsonb not null default '{}'::jsonb
);

-- Ảnh chụp TOÀN BỘ dòng trước và sau thay đổi.
--
-- Cần cho việc khôi phục: chỉ có danh sách trường đã đổi thì không dựng lại được
-- một dòng hoàn chỉnh (nhất là dòng đã bị xoá). Có ảnh chụp thì dựng lại được.
alter table activity_log add column if not exists row_before jsonb;
alter table activity_log add column if not exists row_after  jsonb;

create index if not exists idx_activity_at        on activity_log (at desc);
create index if not exists idx_activity_entity    on activity_log (entity_type, entity_id);
create index if not exists idx_activity_type_at   on activity_log (entity_type, at desc);
create index if not exists idx_activity_action_at on activity_log (action, at desc);

-- Tìm trong mô tả. Dùng trigram như các chỉ mục tìm kiếm khác của dự án, để
-- `%từ khoá%` vẫn nhanh chứ không phải quét cả bảng.
create index if not exists idx_activity_desc_trgm
  on activity_log using gin (description gin_trgm_ops);

alter table activity_log enable row level security;

grant select, insert, update, delete on activity_log to service_role;
grant usage, select on sequence activity_log_id_seq to service_role;

-- -----------------------------------------------------------------------------
-- Định dạng giá trị cho người đọc
-- -----------------------------------------------------------------------------

/** 1234567 → "1.234.567 đ". Dùng dấu chấm phân cách nghìn theo lối Việt Nam. */
create or replace function vn_money(p bigint) returns text
language sql immutable as $$
  select case
           when p is null then null
           else replace(to_char(p, 'FM999,999,999,999,999,999'), ',', '.') || ' đ'
         end
$$;

/** '1988-03-12' → '12/03/1988' */
create or replace function vn_day(p date) returns text
language sql immutable as $$
  select case when p is null then null else to_char(p, 'DD/MM/YYYY') end
$$;

create or replace function vn_status(p text) returns text
language sql immutable as $$
  select case p
           when 'active'      then 'Đang chấp hành'
           when 'released'    then 'Đã ra trại'
           when 'transferred' then 'Đã chuyển'
           else p
         end
$$;

create or replace function vn_gender(p text) returns text
language sql immutable as $$
  select case p when 'nam' then 'Nam' when 'nu' then 'Nữ' else p end
$$;

create or replace function vn_tx_type(p text) returns text
language sql immutable as $$
  select case p
           when 'deposit'    then 'Nộp tiền'
           when 'withdrawal' then 'Rút tiền'
           when 'purchase'   then 'Mua căng tin'
           when 'adjustment' then 'Điều chỉnh'
           else p
         end
$$;

/**
 * Một mục thay đổi, hoặc NULL nếu giá trị không đổi.
 *
 * Trả NULL để chỗ gọi ghép thẳng vào mảng: `v_changes || coalesce(diff_field(...), '[]')`.
 * Ghép NULL vào jsonb cũng ra NULL nên phải coalesce.
 */
create or replace function diff_field(
  p_field text, p_label text, p_old text, p_new text
) returns jsonb
language sql immutable as $$
  select case
           when p_old is distinct from p_new
             then jsonb_build_object('field', p_field, 'label', p_label,
                                     'from', p_old, 'to', p_new)
           else null
         end
$$;

/** Ghép mảng thay đổi thành một câu: "Họ tên: A → B; Buồng: A01 → B05" */
create or replace function describe_changes(p_changes jsonb) returns text
language sql immutable as $$
  select coalesce(
    string_agg(
      (c->>'label') || ': ' || coalesce(c->>'from', '(trống)') || ' → ' || coalesce(c->>'to', '(trống)'),
      '; ' order by c->>'label'
    ),
    'không có trường nào đổi'
  )
  from jsonb_array_elements(p_changes) c
$$;

-- -----------------------------------------------------------------------------
-- Ghi nhật ký
-- -----------------------------------------------------------------------------

-- Bản cũ 8 tham số phải bỏ trước: thêm tham số mà không bỏ sẽ tạo ra hai hàm
-- trùng tên, PostgREST không biết gọi bản nào.
drop function if exists log_activity(text, text, text, text, text, text, jsonb, jsonb);

create or replace function log_activity(
  p_action       text,
  p_entity_type  text,
  p_entity_id    text,
  p_entity_label text,
  p_actor        text,
  p_description  text,
  p_changes      jsonb default '[]'::jsonb,
  p_meta         jsonb default '{}'::jsonb,
  p_row_before   jsonb default null,
  p_row_after    jsonb default null
) returns void
language sql security definer set search_path = public as $$
  insert into activity_log (
    action, entity_type, entity_id, entity_label, actor, description, changes, meta,
    row_before, row_after
  ) values (
    p_action, p_entity_type, p_entity_id, p_entity_label, p_actor, p_description, p_changes, p_meta,
    p_row_before, p_row_after
  )
$$;

revoke execute on function log_activity(text, text, text, text, text, text, jsonb, jsonb, jsonb, jsonb) from public;
grant execute on function log_activity(text, text, text, text, text, text, jsonb, jsonb, jsonb, jsonb) to service_role;

-- -----------------------------------------------------------------------------
-- Phạm nhân
-- -----------------------------------------------------------------------------
--
-- Cố ý BỎ QUA thay đổi chỉ ở cột `balance`.
--
-- Mọi thay đổi số dư đều đi kèm một dòng trong `transactions`, và dòng đó được
-- nhật ký ghi lại với đầy đủ ngữ cảnh hơn (lý do, số phiếu, người thực hiện).
-- Ghi thêm ở đây nữa là mỗi lần nạp/rút tiền sinh hai dòng trùng nội dung, làm
-- nhật ký loãng ra mà không thêm thông tin gì.

create or replace function log_prisoner_change() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_changes jsonb := '[]'::jsonb;
  v_label   text;
  v_desc    text;
begin
  if tg_op = 'DELETE' then
    perform log_activity(
      'delete', 'prisoner', old.id::text, old.code || ' — ' || old.full_name, null,
      'Xoá hồ sơ phạm nhân ' || old.code || ' — ' || old.full_name,
      '[]'::jsonb, jsonb_build_object('code', old.code, 'balance', old.balance),
      to_jsonb(old), null
    );
    return old;
  end if;

  v_label := new.code || ' — ' || new.full_name;

  if tg_op = 'INSERT' then
    perform log_activity(
      'create', 'prisoner', new.id::text, v_label, null,
      'Thêm hồ sơ phạm nhân ' || v_label
        || case when new.cell_block is not null then ', buồng ' || new.cell_block else '' end
        || '. Trạng thái: ' || vn_status(new.status) || '.',
      '[]'::jsonb,
      jsonb_build_object('code', new.code, 'cell', new.cell_block, 'status', new.status),
      null, to_jsonb(new)
    );
    return new;
  end if;

  v_changes := v_changes || coalesce(diff_field('full_name',     'Họ và tên',     old.full_name,        new.full_name), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('code',          'Mã phạm nhân',  old.code,             new.code), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('date_of_birth', 'Ngày sinh',     vn_day(old.date_of_birth),  vn_day(new.date_of_birth)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('gender',        'Giới tính',     vn_gender(old.gender),      vn_gender(new.gender)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('arrival_date',  'Ngày vào trại', vn_day(old.arrival_date),   vn_day(new.arrival_date)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('cell_block',    'Buồng giam',    old.cell_block,       new.cell_block), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('status',        'Trạng thái',    vn_status(old.status), vn_status(new.status)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('monthly_limit', 'Hạn mức tháng', vn_money(old.monthly_limit), vn_money(new.monthly_limit)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('note',          'Ghi chú',       old.note,             new.note), '[]'::jsonb);

  -- Chỉ đổi số dư thì không ghi — xem chú thích đầu mục này.
  if jsonb_array_length(v_changes) = 0 then
    return new;
  end if;

  v_desc := 'Sửa hồ sơ ' || v_label || ': ' || describe_changes(v_changes);

  perform log_activity(
    'update', 'prisoner', new.id::text, v_label, null, v_desc, v_changes,
    jsonb_build_object('code', new.code), to_jsonb(old), to_jsonb(new)
  );

  return new;
end $$;

drop trigger if exists trg_log_prisoners on prisoners;
create trigger trg_log_prisoners
  after insert or update or delete on prisoners
  for each row execute function log_prisoner_change();

-- -----------------------------------------------------------------------------
-- Buồng giam
-- -----------------------------------------------------------------------------

create or replace function log_cell_change() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_changes jsonb := '[]'::jsonb;
  v_desc    text;
begin
  if tg_op = 'DELETE' then
    perform log_activity(
      'delete', 'cell', old.code, old.code, null,
      'Xoá buồng giam ' || old.code, '[]'::jsonb, '{}'::jsonb, to_jsonb(old), null
    );
    return old;
  end if;

  if tg_op = 'INSERT' then
    perform log_activity(
      'create', 'cell', new.code, new.code, null,
      'Thêm buồng giam ' || new.code
        || case when new.capacity is not null then ', sức chứa ' || new.capacity else '' end || '.',
      '[]'::jsonb, jsonb_build_object('code', new.code), null, to_jsonb(new)
    );
    return new;
  end if;

  v_changes := v_changes || coalesce(diff_field('code',     'Tên buồng',  old.code,     new.code), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('capacity', 'Sức chứa',   old.capacity::text, new.capacity::text), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('note',     'Ghi chú',    old.note,     new.note), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('active',   'Đang dùng',  case when old.active then 'Có' else 'Không' end,
                                                                          case when new.active then 'Có' else 'Không' end), '[]'::jsonb);

  if jsonb_array_length(v_changes) = 0 then
    return new;
  end if;

  v_desc := 'Sửa buồng giam ' || old.code || ': ' || describe_changes(v_changes);

  perform log_activity(
    'update', 'cell', new.code, new.code, null, v_desc, v_changes,
    jsonb_build_object('old_code', old.code), to_jsonb(old), to_jsonb(new)
  );

  return new;
end $$;

drop trigger if exists trg_log_cells on cells;
create trigger trg_log_cells
  after insert or update or delete on cells
  for each row execute function log_cell_change();

-- -----------------------------------------------------------------------------
-- Hàng hóa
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

drop trigger if exists trg_log_products on products;
create trigger trg_log_products
  after insert or update or delete on products
  for each row execute function log_product_change();

-- -----------------------------------------------------------------------------
-- Cài đặt
-- -----------------------------------------------------------------------------

create or replace function log_settings_change() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_changes jsonb := '[]'::jsonb;
begin
  -- `#>> '{}'` để lấy chuỗi trần: giá trị lưu dạng jsonb nên `::text` sẽ in kèm
  -- dấu ngoặc kép — «"TRẠI GIAM"» thay vì «TRẠI GIAM». Với giá trị không phải
  -- chuỗi (số, true/false) thì `#>>` cho null, lúc đó mới dùng `::text`.
  v_changes := v_changes || coalesce(
    diff_field(new.key, 'Giá trị',
      coalesce(old.value #>> '{}', old.value::text),
      coalesce(new.value #>> '{}', new.value::text)), '[]'::jsonb);

  if jsonb_array_length(v_changes) = 0 then
    return new;
  end if;

  perform log_activity(
    'update', 'settings', new.key, new.key, null,
    'Đổi cài đặt "' || new.key || '": '
      || coalesce(old.value #>> '{}', old.value::text, '(trống)')
      || ' → ' || coalesce(new.value #>> '{}', new.value::text, '(trống)'),
    v_changes, jsonb_build_object('key', new.key), to_jsonb(old), to_jsonb(new)
  );

  return new;
end $$;

drop trigger if exists trg_log_settings on app_settings;
create trigger trg_log_settings
  after update on app_settings
  for each row execute function log_settings_change();

-- -----------------------------------------------------------------------------
-- Giao dịch sổ lưu ký
-- -----------------------------------------------------------------------------
--
-- Trigger thay vì để RPC tự ghi: như vậy mọi dòng chảy vào `transactions` đều
-- được ghi nhận, kể cả khi nó được thêm bằng đường khác. Mô tả dựng được đầy đủ
-- từ chính dòng giao dịch nên không cần RPC hỗ trợ.

create or replace function log_transaction_change() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_label   text;
  v_before  bigint;
  v_desc    text;
begin
  select p.code || ' — ' || p.full_name into v_label
    from prisoners p where p.id = new.prisoner_id;
  v_label := coalesce(v_label, new.prisoner_id::text);

  v_before := new.balance_after - new.amount;

  -- `new.type` là enum `tx_type`; phải ép về text vì Postgres không tự chuyển
  -- kiểu enum khi chọn hàm, và `vn_tx_type` nhận text.
  v_desc := vn_tx_type(new.type::text) || ' ' || vn_money(abs(new.amount)) || ' — ' || v_label
            || '. Số dư: ' || vn_money(v_before) || ' → ' || vn_money(new.balance_after)
            || case when new.receipt_no is not null then '. Số phiếu: ' || new.receipt_no else '' end
            || case when new.description is not null and new.description <> ''
                    then '. Lý do: ' || new.description else '' end
            || case when new.created_by is not null and new.created_by <> ''
                    then '. Người thực hiện: ' || new.created_by else '' end
            || '.';

  perform log_activity(
    'create', 'transaction', new.id::text, v_label, new.created_by, v_desc,
    jsonb_build_array(
      jsonb_build_object('field', 'amount', 'label', 'Số tiền',
                         'from', vn_money(v_before), 'to', vn_money(new.balance_after))
    ),
    jsonb_build_object(
      'type', new.type::text, 'amount', new.amount, 'balance_after', new.balance_after,
      'receipt_no', new.receipt_no, 'prisoner_id', new.prisoner_id
    ),
    null, to_jsonb(new)
  );

  return new;
end $$;

drop trigger if exists trg_log_transactions on transactions;
create trigger trg_log_transactions
  after insert on transactions
  for each row execute function log_transaction_change();

-- -----------------------------------------------------------------------------
-- Bán hàng
-- -----------------------------------------------------------------------------
--
-- Trigger này phải là loại HOÃN TỚI LÚC COMMIT (`deferrable initially deferred`).
--
-- Lý do: `checkout_order` ghi dòng `orders` TRƯỚC, rồi mới ghi các dòng
-- `order_items`. Một trigger chạy ngay sau khi ghi `orders` sẽ không thấy mặt
-- hàng nào và mô tả ra "(không có mặt hàng)". Hoãn tới lúc commit thì mọi thứ
-- trong cùng transaction đã có đủ.
--
-- Cách này cũng tránh phải sửa `checkout_order` — đường bán hàng đang chạy tốt,
-- không nên đụng vào chỉ để thêm một dòng ghi nhật ký.

create or replace function log_order_change() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_label text;
  v_items text;
begin
  select p.code || ' — ' || p.full_name into v_label
    from prisoners p where p.id = new.prisoner_id;

  select string_agg(i.quantity || ' ' || i.unit || ' ' || i.product_name, ', '
                    order by i.product_name)
    into v_items
    from order_items i where i.order_id = new.id;

  perform log_activity(
    'sale', 'order', new.id::text, new.receipt_no, new.staff_name,
    'Bán hàng cho ' || coalesce(v_label, new.prisoner_id::text) || ': '
      || coalesce(v_items, '(không có mặt hàng)')
      || '. Tổng ' || vn_money(new.total) || '. Số phiếu ' || new.receipt_no
      || case when new.limit_exceeded then '. VƯỢT HẠN MỨC chi tiêu tháng' else '' end
      || case when new.staff_name is not null and new.staff_name <> ''
              then '. Người bán: ' || new.staff_name else '' end
      || '.',
    '[]'::jsonb,
    jsonb_build_object(
      'receipt_no', new.receipt_no, 'total', new.total,
      'order_id', new.id, 'items', v_items
    ),
    null, to_jsonb(new)
  );

  return new;
end $$;

drop trigger if exists trg_log_orders on orders;
create constraint trigger trg_log_orders
  after insert on orders
  deferrable initially deferred
  for each row execute function log_order_change();

-- -----------------------------------------------------------------------------
-- Khôi phục về trạng thái trước một thay đổi
-- -----------------------------------------------------------------------------
--
-- Trả một bản ghi về đúng giá trị nó có TRƯỚC thay đổi được ghi ở nhật ký.
--
-- Ba nguyên tắc:
--   1. KHÔNG ghi thẳng `prisoners.balance`. Số dư là bộ nhớ đệm của sổ cái; khôi
--      phục nó phải đi qua `apply_balance_adjustment` để sinh một giao dịch bù,
--      nếu không sổ cái và số dư lệch nhau vĩnh viễn.
--   2. Tiền và bán hàng KHÔNG khôi phục bằng một cú bấm. Đó là nghiệp vụ đã xảy
--      ra thật; sửa lại phải là một giao dịch điều chỉnh có lý do, do người có
--      trách nhiệm lập. Hàm này từ chối và nói rõ.
--   3. Mỗi lần khôi phục lại ĐƯỢC GHI vào nhật ký. Nhật ký không bao giờ bị sửa
--      hay xoá — kể cả việc khôi phục cũng là một thao tác phải truy được.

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
  v_old_code   text;
begin
  select * into v_log from activity_log where id = p_log_id;
  if not found then
    raise exception 'KHONG_TIM_THAY_NHAT_KY';
  end if;

  v_before := v_log.row_before;

  -- Thao tác 'create' không có trạng thái trước — hoàn tác nó là XOÁ đi, chỉ cần
  -- biết nó là cái gì (nằm ở entity_id). Mọi thao tác khác đều phải có ảnh chụp
  -- trước mới dựng lại được.
  if v_before is null and v_log.action <> 'create' then
    raise exception 'KHONG_CO_DU_LIEU_KHOI_PHUC';
  end if;

  -- Tiền và bán hàng: xem nguyên tắc 2 ở trên.
  if v_log.entity_type in ('transaction', 'order') then
    raise exception 'KHONG_HO_TRO_KHOI_PHUC';
  end if;

  if v_log.action = 'restore' then
    raise exception 'KHONG_HO_TRO_KHOI_PHUC';
  end if;

  -- ---------------------------------------------------------------------------
  -- Phạm nhân
  -- ---------------------------------------------------------------------------
  if v_log.entity_type = 'prisoner' then
    if v_log.action = 'create' then
      -- Hoàn tác việc tạo = xoá đi. Nhưng chỉ khi hồ sơ chưa phát sinh gì.
      if exists (select 1 from transactions where prisoner_id = (v_log.entity_id)::uuid)
         or exists (select 1 from orders where prisoner_id = (v_log.entity_id)::uuid) then
        raise exception 'KHONG_XOA_DUOC_VI_CO_GIAO_DICH';
      end if;
      delete from prisoners where id = (v_log.entity_id)::uuid;
      v_restored := 'hoàn tác việc tạo hồ sơ';

    elsif v_log.action = 'delete' then
      -- Dựng lại hồ sơ đã xoá. Số dư nhập bằng 0 rồi điều chỉnh, để sổ cái khớp.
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
      -- Buồng cũ có thể đã bị xoá; khi đó trả về "chưa xếp buồng" thay vì để
      -- khoá ngoại chặn cả thao tác khôi phục.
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

  -- ---------------------------------------------------------------------------
  -- Buồng giam
  -- ---------------------------------------------------------------------------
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

  -- ---------------------------------------------------------------------------
  -- Hàng hóa
  -- ---------------------------------------------------------------------------
  elsif v_log.entity_type = 'product' then
    if v_log.action = 'create' then
      delete from products where id = (v_log.entity_id)::uuid;
      v_restored := 'hoàn tác việc thêm hàng hóa';
    elsif v_log.action = 'delete' then
      insert into products (id, code, name, unit, price, stock_quantity, active)
      values (
        (v_log.entity_id)::uuid,
        nullif(v_before->>'code', ''),
        v_before->>'name',
        v_before->>'unit',
        (v_before->>'price')::bigint,
        (v_before->>'stock_quantity')::int,
        coalesce((v_before->>'active')::boolean, true)
      );
      v_restored := 'dựng lại hàng hóa đã xoá';
    else
      update products set
        code           = nullif(v_before->>'code', ''),
        name           = v_before->>'name',
        unit           = v_before->>'unit',
        price          = (v_before->>'price')::bigint,
        stock_quantity = (v_before->>'stock_quantity')::int,
        active         = coalesce((v_before->>'active')::boolean, true)
      where id = (v_log.entity_id)::uuid;

      if not found then
        raise exception 'KHONG_TIM_THAY_HANG_HOA';
      end if;
      v_restored := 'hàng hóa';
    end if;

  -- ---------------------------------------------------------------------------
  -- Cài đặt
  -- ---------------------------------------------------------------------------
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

revoke execute on function restore_activity(bigint) from public;
grant execute on function restore_activity(bigint) to service_role;
