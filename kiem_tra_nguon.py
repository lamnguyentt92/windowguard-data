"""Kiem tra 40 nguon: so file .sql va ma SHA-256 cua tung thu muc migration.

Cach dung:  python3 kiem_tra_nguon.py
Ma thoat 0 khi du 40 nguon va moi nguon dung ma.
"""
import csv
import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def folder_sha256(folder):
    h = hashlib.sha256()
    for name in sorted(p.name for p in folder.glob("*.sql")):
        h.update(name.encode("utf-8") + b"\0" + (folder / name).read_bytes() + b"\0")
    return h.hexdigest()


def main():
    with open(ROOT / "dac_ta/du_lieu/40_nguon.csv", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    good = 0
    for r in rows:
        name = f"{int(r['stt']):02d}_" + r["kho_github"].replace("/", "__")
        folder = ROOT / "nguon" / name / r["commit"] / r["thu_muc"]
        if not folder.is_dir():
            state = "CHUA CO"
        elif folder_sha256(folder) != r["sha256_nguon"]:
            state = "SAI MA SHA-256"
        else:
            state, good = "OK", good + 1
        if state != "OK":
            print(f"{r['stt']:>3}  {r['ma_ho']:<32} {state}")
    print(f"{good}/{len(rows)} nguon dung")
    return 0 if good == len(rows) else 1


if __name__ == "__main__":
    sys.exit(main())
