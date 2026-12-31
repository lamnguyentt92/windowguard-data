-- =============================================================================
-- 0004 — Nhập danh sách phạm nhân từ file Excel
--
-- Một cổng ghi duy nhất cho thao tác nhập hàng loạt. Toàn bộ thân hàm chạy trong
-- một transaction của Postgres, nên hoặc mọi thay đổi được áp dụng, hoặc không
-- thay đổi nào — không bao giờ có trạng thái nửa vời.
--
-- Không hàm nào ở đây đụng tới `balance`, `transactions` hay `orders`. Nhập danh
-- sách chỉ sửa hồ sơ, không đụng tới tiền.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

create or replace function import_prisoners(
  -- Mảng hồ sơ mới. KHÔNG kèm `code` — hàm tự cấp mã PN-xxxx.
  p_creates      jsonb,
  -- Mảng {id, ...đủ cột}. Trạng thái đích đã được app tính sẵn (đã trộn với
  -- giá trị cũ theo luật "ô trống = giữ nguyên"), nên ở đây ghi thẳng.
  p_updates      jsonb,
  -- Hồ sơ đang có trong hệ thống nhưng vắng mặt trong file.
  p_transfer_ids uuid[] default '{}',
  -- Ghi chú nối thêm vào hồ sơ bị chuyển, để sau còn tra được vì sao.
  p_note         text default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_created     int := 0;
  v_updated     int := 0;
  v_transferred int := 0;
  v_next        int;
  v_row         jsonb;
  v_code        text;
begin
  -- Số lớn nhất trong các mã PN-xxxx hiện có.
  -- nullif + coalesce để chịu được mã không chứa chữ số: khi đó
  -- regexp_replace trả chuỗi rỗng và ép kiểu rỗng sang int sẽ lỗi.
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

    -- lpad CẮT BỚT khi chuỗi dài hơn độ dài đích: lpad('12345', 4, '0') = '1234'.
    -- Quá 9999 hồ sơ thì mã sẽ bị cắt và đụng ràng buộc UNIQUE, nên phải chừa
    -- trường hợp đó ra.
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
    );

    v_created := v_created + 1;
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
  -- Chỉ đụng vào hồ sơ đang 'active'. Người đã ra trại hoặc đã chuyển từ trước
  -- thì không còn gì để đổi, và việc ghi đè trạng thái của họ sẽ là sai.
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

  return jsonb_build_object(
    'created',     v_created,
    'updated',     v_updated,
    'transferred', v_transferred
  );
end $$;

revoke execute on function import_prisoners(jsonb, jsonb, uuid[], text) from public;
grant execute on function import_prisoners(jsonb, jsonb, uuid[], text) to service_role;
