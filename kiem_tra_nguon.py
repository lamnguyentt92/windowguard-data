"""Kiem tra du lieu tren may co dung tung byte khong.

Cach dung:
  python3 kiem_tra_nguon.py             kiem ca ba phan
  python3 kiem_tra_nguon.py 40          chi 40 nguon chinh        (nguon/)
  python3 kiem_tra_nguon.py mo_rong     chi cac nguon mo rong     (nguon_mo_rong/)
  python3 kiem_tra_nguon.py bo_de       chi cac bo de             (bo_de/)
Ma thoat 0 khi moi phan duoc kiem deu dung.
"""
import csv
import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DL = ROOT / "dac_ta/du_lieu"


def folder_sha256(folder):
    h = hashlib.sha256()
    for name in sorted(p.name for p in folder.glob("*.sql")):
        h.update(name.encode("utf-8") + b"\0" + (folder / name).read_bytes() + b"\0")
    return h.hexdigest()


def rows_of(name):
    with open(DL / name, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def check_sources(items):
    """items: (ma hien thi, thu muc, sha256 mong doi)"""
    good = 0
    for code, folder, want in items:
        if not folder.is_dir():
            state = "CHUA CO"
        elif folder_sha256(folder) != want:
            state = "SAI MA SHA-256"
        else:
            state, good = "OK", good + 1
        if state != "OK":
            print(f"  {code:<60} {state}")
    return good


def main_40():
    rows = rows_of("40_nguon.csv")
    good = check_sources([(f"{r['stt']} {r['ma_ho']}",
                           ROOT / "nguon" / (f"{int(r['stt']):02d}_" + r["kho_github"].replace("/", "__")) / r["commit"] / r["thu_muc"],
                           r["sha256_nguon"]) for r in rows])
    print(f"{good}/{len(rows)} nguon dung")
    return good == len(rows)


def main_mo_rong():
    rows = rows_of("nguon_mo_rong.csv")
    good = check_sources([(f"{r['ma_nguon']} {r['kho_github']}",
                           ROOT / "nguon_mo_rong" / (f"{r['ma_nguon']}_" + r["kho_github"].replace("/", "__")) / r["commit"] / r["thu_muc"],
                           r["sha256_nguon"]) for r in rows])
    print(f"{good}/{len(rows)} nguon mo rong dung")
    return good == len(rows)


def main_bo_de():
    want = dict(reversed(line.split("  ", 1)) for line in (DL / "bo_de_sha256.txt").read_text(encoding="utf-8").splitlines() if line)
    have = {p.relative_to(ROOT).as_posix() for p in (ROOT / "bo_de").rglob("*") if p.is_file()}
    good = 0
    for name, sha in want.items():
        if name not in have:
            print(f"  {name}  THIEU")
        elif hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != sha:
            print(f"  {name}  SAI MA SHA-256")
        else:
            good += 1
    extra = sorted(have - set(want))
    for name in extra:
        print(f"  {name}  THUA (khong co trong danh sach)")
    print(f"{good}/{len(want)} file bo de dung")
    return good == len(want) and not extra


PARTS = {"40": main_40, "mo_rong": main_mo_rong, "bo_de": main_bo_de}

if __name__ == "__main__":
    names = sys.argv[1:] or list(PARTS)
    if any(n not in PARTS for n in names):
        sys.exit(__doc__)
    results = [PARTS[n]() for n in names]
    sys.exit(0 if all(results) else 1)
