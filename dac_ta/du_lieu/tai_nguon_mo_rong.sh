#!/usr/bin/env bash
# Tải 5 nguồn mở rộng mà giấy phép không cho phân phối lại (m125, m150, m155, m165, m209), đúng commit đã ghim, thẳng từ kho gốc.
# Cách dùng:  bash tai_nguon_mo_rong.sh [thư_mục_đích]      (mặc định: ./nguon_mo_rong)
# Cần: git (bản 2.25 trở lên). Không cần tài khoản GitHub. Nguồn đã có thì bỏ qua.
OUT="${1:-nguon_mo_rong}"
export GIT_TERMINAL_PROMPT=0     # kho không còn thì báo lỗi luôn, đừng hỏi tên đăng nhập
mkdir -p "$OUT"
ok=0; fail=0
while read -r ma repo sha folder; do
  [ -z "$ma" ] && continue
  dest="$OUT/${ma}_${repo//\//__}/$sha"
  if [ -d "$dest/$folder" ]; then
    echo "[$ma] đã có: $repo"; ok=$((ok+1)); continue
  fi
  rm -rf "$dest"; mkdir -p "$dest"
  if git -C "$dest" init -q \
     && git -C "$dest" config core.autocrlf false \
     && git -C "$dest" remote add origin "https://github.com/$repo.git" \
     && git -C "$dest" sparse-checkout set --no-cone "$folder" \
     && git -C "$dest" fetch -q --depth 1 --filter=blob:none origin "$sha" \
     && git -C "$dest" checkout -q FETCH_HEAD; then
    n=$(ls "$dest/$folder"/*.sql 2>/dev/null | wc -l)
    echo "[$ma] OK  $repo @ ${sha:0:10}: $n file .sql"; ok=$((ok+1))
  else
    echo "[$ma] LỖI $repo @ $sha (kho bị xóa hoặc không truy cập được?)"; fail=$((fail+1))
    rm -rf "$(dirname "$dest")"
  fi
done <<'LIST'
m125 ilyaskhan12Q/ZYR0 f5b342dcf26333ef054e533891e3ed8a3aaef3e1 supabase/migrations
m150 kenithphilip/Anvil 931eb1438559e347d90e26eaa7bbcb2fcdc9b8aa supabase/migrations
m155 kingyepz-uopeople/FaidaFleet 02c1582f199e382bf2e33c8ecc542608f91e028d supabase/migrations
m165 Laszlo23/auraos a9a30b4d518b949442e9ac6a5156540f870d434f supabase/migrations
m209 NnnotAnwar/shiftella-app dfe10fd3ae6522d29c4ac5b74d8848d80d7943d1 supabase/migrations
LIST
echo "Xong: $ok nguồn có đủ, $fail nguồn lỗi. Thư mục: $OUT"
