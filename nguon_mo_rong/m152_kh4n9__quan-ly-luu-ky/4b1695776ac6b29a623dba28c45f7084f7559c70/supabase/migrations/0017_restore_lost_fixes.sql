-- =============================================================================
-- 0017 — Trả lại ba thứ bị rơi khi thêm cột mới
--
-- Khi thêm một cột, cách làm là chép lại hàm cũ rồi thêm dòng. Chép từ bản CŨ HƠN
-- bản mới nhất thì âm thầm xoá mất những gì các migration sau đã sửa trong hàm
-- đó — không lỗi cú pháp, không ai báo, chỉ là một tính năng đã chạy tốt bỗng
-- biến mất. Đúng ba chỗ đã bị như vậy:
--
--   1. `import_prisoners` (0013 và 0014 chép từ 0005) — RƠI khoá chống trùng mã
--      phạm nhân mà 0012 đã thêm. Hai cán bộ nhập hai file cùng lúc lại có thể
--      sinh cùng một mã PN-xxxx; bên commit sau dính ràng buộc UNIQUE và MẤT TOÀN
--      BỘ lần nhập của mình, kể cả các thay đổi hồ sơ đã tính xong.
--
--   2. `log_product_change` (0017 bản đầu chép từ 0008) — RƠI phần so sánh Ảnh và
--      Icon mà 0009 đã thêm. Sửa chỉ ảnh hoặc chỉ icon sẽ không sinh dòng nhật ký
--      nào.
--
--   3. Cả hai hàm nhật ký đều so một DANH SÁCH TRƯỜNG CỐ ĐỊNH, nên các cột mới
--      (birth_year, crime, address, limit_stock) không được ghi: sửa CHỈ một
--      trong số đó thì `v_changes` rỗng và trigger `return new` sớm — thay đổi
--      biến mất khỏi nhật ký hoàn toàn.
--
-- Bài học cho lần sau: trước khi chép lại một hàm, tìm mọi bản định nghĩa của nó
-- trong `supabase/migrations/` và chép từ bản CUỐI CÙNG:
--
--   grep -n "create or replace function <tên hàm>" supabase/migrations/*.sql
--
-- Chạy SAU 0013–0016. Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. import_prisoners — trả lại khoá chống trùng mã, giữ nguyên các cột mới
-- -----------------------------------------------------------------------------
--
-- Bản này = bản ở 0012 (có khoá) + address/crime của 0013 + birth_year của 0014.
-- Giữ nguyên danh sách tham số nên `create or replace` là đủ.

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
  -- Khoá trước khi đọc số lớn nhất. Xem chú thích ở đầu mục 2 của 0012.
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
      code, full_name, date_of_birth, birth_year, gender, arrival_date,
      cell_block, status, monthly_limit, note, address, crime
    ) values (
      v_code,
      v_row->>'full_name',
      nullif(v_row->>'date_of_birth', '')::date,
      nullif(v_row->>'birth_year', '')::smallint,
      nullif(v_row->>'gender', ''),
      nullif(v_row->>'arrival_date', '')::date,
      nullif(v_row->>'cell_block', ''),
      coalesce(nullif(v_row->>'status', ''), 'active'),
      nullif(v_row->>'monthly_limit', '')::bigint,
      nullif(v_row->>'note', ''),
      nullif(v_row->>'address', ''),
      nullif(v_row->>'crime', '')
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
      birth_year    = nullif(v_row->>'birth_year', '')::smallint,
      gender        = nullif(v_row->>'gender', ''),
      arrival_date  = nullif(v_row->>'arrival_date', '')::date,
      cell_block    = nullif(v_row->>'cell_block', ''),
      status        = v_row->>'status',
      monthly_limit = nullif(v_row->>'monthly_limit', '')::bigint,
      note          = nullif(v_row->>'note', ''),
      address       = nullif(v_row->>'address', ''),
      crime         = nullif(v_row->>'crime', '')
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
-- 2. log_prisoner_change — thêm Năm sinh, Tội danh, Địa chỉ
-- -----------------------------------------------------------------------------
--
-- Bản này = bản ở 0008 (bản duy nhất) + ba cột mới.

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

  -- Năm sinh chỉ so khi CẢ HAI vế đều không có ngày sinh đầy đủ.
  --
  -- Có ngày sinh thì `birth_year` chỉ là hệ quả của ngày (bất biến: hễ có ngày
  -- sinh thì năm sinh luôn bằng năm của ngày đó). So thêm ở đó sẽ sinh hai dòng
  -- nói cùng một chuyện — "Ngày sinh: 12/03/1988 → 01/05/1990" kèm "Năm sinh:
  -- 1988 → 1990" — và ở chiều ngược lại (hồ sơ chỉ có năm, nay bổ sung ngày đầy
  -- đủ) thì sinh một dòng SAI: "Năm sinh: 1988 → (trống)".
  v_changes := v_changes || coalesce(diff_field('birth_year',    'Năm sinh',
    case when old.date_of_birth is null and new.date_of_birth is null then old.birth_year::text end,
    case when old.date_of_birth is null and new.date_of_birth is null then new.birth_year::text end), '[]'::jsonb);

  v_changes := v_changes || coalesce(diff_field('gender',        'Giới tính',     vn_gender(old.gender),      vn_gender(new.gender)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('crime',         'Tội danh',      old.crime,            new.crime), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('address',       'Địa chỉ',       old.address,          new.address), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('arrival_date',  'Ngày vào trại', vn_day(old.arrival_date),   vn_day(new.arrival_date)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('cell_block',    'Buồng giam',    old.cell_block,       new.cell_block), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('status',        'Trạng thái',    vn_status(old.status), vn_status(new.status)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('monthly_limit', 'Hạn mức tháng', vn_money(old.monthly_limit), vn_money(new.monthly_limit)), '[]'::jsonb);
  v_changes := v_changes || coalesce(diff_field('note',          'Ghi chú',       old.note,             new.note), '[]'::jsonb);

  -- Chỉ đổi số dư thì không ghi — xem chú thích ở mục Phạm nhân trong 0008.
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

-- -----------------------------------------------------------------------------
-- 3. log_product_change — trả lại Ảnh/Icon của 0009, thêm Giới hạn tồn kho
-- -----------------------------------------------------------------------------
--
-- Bản này = bản ở 0009 (bản cuối cùng) + limit_stock.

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

  -- Ba trạng thái: NULL = theo cài đặt chung của trại, không phải "không".
  v_changes := v_changes || coalesce(diff_field('limit_stock',    'Giới hạn tồn kho',
    case when old.limit_stock is null then 'Theo cài đặt chung'
         when old.limit_stock then 'Có' else 'Không' end,
    case when new.limit_stock is null then 'Theo cài đặt chung'
         when new.limit_stock then 'Có' else 'Không' end), '[]'::jsonb);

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
