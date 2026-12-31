-- =============================================================================
-- 0014 — Năm sinh, cho hồ sơ chỉ biết năm
--
-- Thực tế của trại: nhiều hồ sơ chỉ ghi NĂM SINH, không có ngày tháng. Trước
-- migration này thì không nhập được gì cả — ô "Ngày sinh" là kiểu ngày đầy đủ,
-- còn bộ đọc file gặp ô ghi "1988" thì báo lỗi "Ngày không đọc được".
--
-- Cách làm: thêm cột `birth_year` BÊN CẠNH `date_of_birth`, không thay thế. Ai có
-- đủ ngày tháng thì giữ nguyên ngày; ai chỉ có năm thì ghi năm.
--
-- Bất biến, do tầng ứng dụng giữ (xem `.transform()` trong lib/validations/schemas.ts):
--   có `date_of_birth`  →  `birth_year` LUÔN bằng năm của ngày đó.
-- Nên hai cột không bao giờ mâu thuẫn, và câu "năm sinh của hồ sơ" chỉ có một
-- cách tính: `coalesce(birth_year, extract(year from date_of_birth))`.
--
-- Chạy migration này SAU 0013. Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

alter table prisoners add column if not exists birth_year smallint;

-- Cùng khoảng năm với bộ đọc file (buildDate trong lib/import/parse.ts chặn
-- 1900–2200), để dữ liệu nhập tay và dữ liệu nhập từ Excel không lệch luật nhau.
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'prisoners_birth_year_range'
  ) then
    alter table prisoners
      add constraint prisoners_birth_year_range
      check (birth_year is null or (birth_year between 1900 and 2200));
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- import_prisoners — bản mới, ghi thêm `birth_year`
-- -----------------------------------------------------------------------------
--
-- Chép nguyên bản ở 0013, chỉ thêm một cột. Giữ nguyên danh sách tham số nên
-- `create or replace` là đủ.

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
