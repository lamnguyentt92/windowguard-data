#!/usr/bin/env bash
# Chuan bi du lieu: tai 8 du an khong co san, kiem tung file, ghi WG_NGUON vao ~/.bashrc.
# Cach dung (trong thu muc windowguard-data):  bash chuan_bi.sh
# Chay lai bao nhieu lan cung duoc.
set -u
cd "$(dirname "$0")" || exit 1
for cmd in git python3; do
  command -v "$cmd" >/dev/null || { echo "Thieu lenh: $cmd. Cai bang: sudo apt install -y $cmd"; exit 1; }
done
case "$PWD" in /mnt/[a-z]/*) echo "Thu muc nay nam tren o dia cua Windows ($PWD). Hay clone lai vao trong Linux, vi du: cd ~"; exit 1;; esac

[ -d nguon ] && [ -d nguon_mo_rong ] && [ -d bo_de ] || { echo "Day khong phai kho windowguard-data (chua co du lieu). Hay clone kho truoc: xem README.md, muc Bat dau"; exit 1; }

# 346 trong 354 du an da nam san trong kho nay. 8 du an duoi day co giay phep cam chep lai cho nguoi khac,
# nen lenh nay lay chung tu kho cua tac gia, dung commit da ghim.
echo "[1/3] Tai 8 du an khong co san trong kho ..."
export GIT_TERMINAL_PROMPT=0
while read -r dir repo sha; do
  dest="$dir/$sha"
  [ -d "$dest/supabase/migrations" ] && continue
  rm -rf "$dest"; mkdir -p "$dest"
  if git -C "$dest" init -q \
     && git -C "$dest" config core.autocrlf false \
     && git -C "$dest" remote add origin "https://github.com/$repo.git" \
     && git -C "$dest" sparse-checkout set --no-cone supabase/migrations \
     && git -C "$dest" fetch -q --depth 1 --filter=blob:none origin "$sha" \
     && git -C "$dest" checkout -q FETCH_HEAD; then
    rm -rf "$dest/.git"; echo "  OK   $dir"
  else
    rm -rf "$dir"; echo "  LOI  $dir (mang bi ngat, hoac kho cua tac gia khong con)"
  fi
done <<'LIST'
nguon/12_merveealpay__agentguard-starter merveealpay/agentguard-starter 1620ee72c1fb75fac06ea470394f3160438f617f
nguon/18_liamcrettol__rerolled liamcrettol/rerolled ceaa521aa9cc64ddc7d9bb3e612f8c4029ff85d2
nguon/35_khairyKY__kais-flow khairyKY/kais-flow 00eca11db981fcf7c807fe2508cd180c4b99a97a
nguon_mo_rong/m125_ilyaskhan12Q__ZYR0 ilyaskhan12Q/ZYR0 f5b342dcf26333ef054e533891e3ed8a3aaef3e1
nguon_mo_rong/m150_kenithphilip__Anvil kenithphilip/Anvil 931eb1438559e347d90e26eaa7bbcb2fcdc9b8aa
nguon_mo_rong/m155_kingyepz-uopeople__FaidaFleet kingyepz-uopeople/FaidaFleet 02c1582f199e382bf2e33c8ecc542608f91e028d
nguon_mo_rong/m165_Laszlo23__auraos Laszlo23/auraos a9a30b4d518b949442e9ac6a5156540f870d434f
nguon_mo_rong/m209_NnnotAnwar__shiftella-app NnnotAnwar/shiftella-app dfe10fd3ae6522d29c4ac5b74d8848d80d7943d1
LIST

echo "[2/3] Kiem tung file ..."
python3 kiem_tra_nguon.py || { echo "CHUA XONG: xem cac dong CHUA CO hoac SAI MA o tren (00_DOC_TRUOC.md muc 7)"; exit 1; }

echo "[3/3] Ghi cho de du lieu ..."
line="export WG_NGUON=\"$PWD/nguon\""
touch ~/.bashrc
if ! grep -qxF "$line" ~/.bashrc; then
  sed -i '/^export WG_NGUON=/d' ~/.bashrc
  echo "$line" >> ~/.bashrc
fi
echo "XONG: du lieu day du, WG_NGUON da duoc ghi vao ~/.bashrc"
