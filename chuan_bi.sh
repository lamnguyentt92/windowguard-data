#!/usr/bin/env bash
# Chuan bi du lieu: bo sung cac nguon con thieu, kiem tung file, ghi WG_NGUON vao ~/.bashrc.
# Cach dung (trong thu muc windowguard-data):  bash chuan_bi.sh
# Chay lai bao nhieu lan cung duoc.
set -u
cd "$(dirname "$0")" || exit 1
for cmd in git python3; do
  command -v "$cmd" >/dev/null || { echo "Thieu lenh: $cmd. Cai bang: sudo apt install -y $cmd"; exit 1; }
done
case "$PWD" in /mnt/[a-z]/*) echo "Thu muc nay nam tren o dia cua Windows ($PWD). Hay clone lai vao trong Linux, vi du: cd ~"; exit 1;; esac

echo "[1/3] Bo sung nguon con thieu ..."
bash dac_ta/du_lieu/tai_40_nguon.sh nguon | grep -v 'đã có'
bash dac_ta/du_lieu/tai_nguon_mo_rong.sh nguon_mo_rong | grep -v 'đã có'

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
