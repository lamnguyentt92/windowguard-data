-- =============================================================================
-- 0016 — Nhập danh sách hàng hóa từ file Excel
--
-- Một cổng ghi duy nhất cho thao tác nhập hàng loạt, giống `import_prisoners`.
-- Toàn bộ thân hàm chạy trong một transaction của Postgres: hoặc mọi thay đổi
-- được áp dụng, hoặc không thay đổi nào.
--
-- Không hàm nào ở đây đụng tới `transactions`, `orders` hay `prisoners`. Nhập
-- danh sách hàng hóa chỉ sửa bảng `products`.
--
-- CỐ Ý KHÔNG ĐỤNG `limit_stock`. Việc một mặt hàng có theo dõi tồn kho hay không
-- là quyết định của người dùng ở màn hình Hàng hóa, không phải thứ một file danh
-- sách nói lên. File thiếu cột đó thì mặt hàng giữ nguyên như đang có; mặt hàng
-- mới tạo thì để NULL = theo cài đặt chung của trại.
--
-- Chạy migration này SAU 0015. Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

create or replace function import_products(
  p_creates        jsonb,
  p_updates        jsonb,
  -- Mặt hàng đang bán nhưng vắng mặt trong file, và đã được tick cho ngừng bán.
  p_deactivate_ids uuid[] default '{}'
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_created     int := 0;
  v_updated     int := 0;
  v_deactivated int := 0;
  v_row         jsonb;
begin
  -- ---------------------------------------------------------------------------
  -- 1. Mặt hàng mới
  -- ---------------------------------------------------------------------------
  for v_row in select value from jsonb_array_elements(coalesce(p_creates, '[]'::jsonb))
  loop
    insert into products (
      code, name, unit, price, stock_quantity, active, image_url, icon
    ) values (
      nullif(v_row->>'code', ''),
      v_row->>'name',
      coalesce(nullif(v_row->>'unit', ''), 'cái'),
      -- Giá đã được tầng ứng dụng kiểm tra là có và >= 0. Không có giá thì mặt
      -- hàng bán 0 đồng, mà đó là lỗi im lặng tốn tiền thật.
      (v_row->>'price')::bigint,
      coalesce(nullif(v_row->>'stock_quantity', '')::int, 0),
      coalesce(nullif(v_row->>'active', '')::boolean, true),
      nullif(v_row->>'image_url', ''),
      nullif(v_row->>'icon', '')
    );

    v_created := v_created + 1;
  end loop;

  -- ---------------------------------------------------------------------------
  -- 2. Cập nhật mặt hàng đã có
  -- ---------------------------------------------------------------------------
  -- Giá trị đích đã được app trộn sẵn theo luật "ô trống = giữ nguyên", nên ở
  -- đây ghi thẳng. Dòng chỉ đổi giá mà không được tick thì app đã trả giá về giá
  -- trị cũ trước khi gọi.
  for v_row in select value from jsonb_array_elements(coalesce(p_updates, '[]'::jsonb))
  loop
    update products set
      code           = nullif(v_row->>'code', ''),
      name           = v_row->>'name',
      unit           = coalesce(nullif(v_row->>'unit', ''), unit),
      price          = (v_row->>'price')::bigint,
      stock_quantity = (v_row->>'stock_quantity')::int,
      active         = (v_row->>'active')::boolean,
      image_url      = nullif(v_row->>'image_url', ''),
      icon           = nullif(v_row->>'icon', '')
    where id = (v_row->>'id')::uuid;

    if found then
      v_updated := v_updated + 1;
    end if;
  end loop;

  -- ---------------------------------------------------------------------------
  -- 3. Mặt hàng vắng mặt trong file → ngừng bán (nếu được tick)
  -- ---------------------------------------------------------------------------
  if p_deactivate_ids is not null and array_length(p_deactivate_ids, 1) > 0 then
    update products
       set active = false
     where id = any(p_deactivate_ids)
       and active;

    get diagnostics v_deactivated = row_count;
  end if;

  return jsonb_build_object(
    'created',     v_created,
    'updated',     v_updated,
    'deactivated', v_deactivated
  );
end $$;

revoke execute on function import_products(jsonb, jsonb, uuid[]) from public;
grant execute on function import_products(jsonb, jsonb, uuid[]) to service_role;
