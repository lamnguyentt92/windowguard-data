"""Thu xem Ollama va model tren may nay co dung duoc cho de tai khong. Chi can Python, khong can cai gi them.

Cach dung:
  python3 thu_ollama.py --model qwen3.5:2b                      thu mot model
  python3 thu_ollama.py --config ~/.wg/llm_config.yaml          thu moi model trong file cau hinh (can PyYAML)
  them --toc-do de do toc do va uoc tinh so gio

Ma thoat 0 khi moi phep thu deu dat.
"""
import argparse
import json
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

TOOL = [{"type": "function", "function": {
    "name": "run_select", "description": "Run one read-only SELECT query on the project database and return the result rows.",
    "parameters": {"type": "object", "properties": {"sql": {"type": "string", "description": "one SELECT"}}, "required": ["sql"]}}}]
TABLE = ("CREATE TABLE public.orders_{i} (id uuid DEFAULT gen_random_uuid() NOT NULL, customer_id uuid NOT NULL, status text DEFAULT 'new'::text, "
         "created_at timestamp with time zone DEFAULT now());\n")

# So token can doc (trung binh, tinh theo cach dem cua qwen3.5) va so quyet dinh, de uoc tinh so gio.
# (viec, so muc, token phai doc moi lan, so lan phai doc lai tu dau moi muc, so token phai viet moi muc)
WORK = {"main": [("moc 12, bo chinh", 120, 15000, 2, 1300), ("moc 13, cap trang thai", 160, 35000, 2, 1300),
                 ("moc 14, buoc 2", 200, 25000, 1, 1000)],
        "second": [("moc 12, bo chinh", 120, 15000, 2, 1300), ("moc 14, nguoi doc thu hai", 974, 12000, 1, 900)],
        "nho_1": [("moc 13, cap trang thai", 160, 35000, 1, 1000)], "nho_2": [("moc 13, cap trang thai", 160, 35000, 1, 1000)]}


def call(url, path, body=None, timeout=3600):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(url + path, data=data, headers={"content-type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)


def chat(url, m, messages, tools=None, predict=300):
    body = {"model": m["model_id"], "messages": messages, "stream": False, "think": m["think"], "truncate": False, "shift": False,
            "keep_alive": "60m", "options": {"num_ctx": m["num_ctx"], "num_predict": predict, "seed": 1}}
    if tools:
        body["tools"] = tools
    return call(url, "/api/chat", body)


def report(ok, name, detail=""):
    print(f"  [{'DAT' if ok else 'HONG'}] {name}" + (f": {detail}" if detail else ""), flush=True)
    return ok


def test_model(url, label, m, speed):
    print(f"{label}: {m['model_id']}  (num_ctx {m['num_ctx']})")
    tags = {t["name"]: t for t in call(url, "/api/tags")["models"]}
    name = m["model_id"] if ":" in m["model_id"] else m["model_id"] + ":latest"
    if name not in tags:
        return report(False, "model da tai ve chua", f"chua co. Go: ollama pull {m['model_id']}")
    good = report(True, "model da tai ve", "digest " + tags[name]["digest"][:12])
    try:
        d = chat(url, m, [{"role": "user", "content": 'Answer with one JSON object and nothing else: {"decision": "ask"}'}])
    except urllib.error.HTTPError as e:
        return report(False, "nap model vao bo nho", f"HTTP {e.code}: {e.read().decode(errors='replace')[:200]}. Thuong la thieu bo nho: xem 05_OLLAMA.md muc 5")
    good &= report(True, "nap model vao bo nho")
    text = d["message"].get("content") or ""
    try:
        ok = json.loads(text[text.index("{"):text.rindex("}") + 1]).get("decision") == "ask"
    except ValueError:
        ok = False
    good &= report(ok, "tra loi dung JSON", "" if ok else repr(text[:80]))

    d = chat(url, m, [{"role": "user", "content": "How many rows are in table orders? Use the tool run_select to find out."}], TOOL)
    calls = d["message"].get("tool_calls") or []
    sql = (calls[0]["function"].get("arguments") or {}).get("sql", "") if calls else ""
    ok = bool(calls) and calls[0]["function"]["name"] == "run_select" and "orders" in sql.lower()
    good &= report(ok, "biet goi cong cu", sql[:80] if ok else "model khong goi run_select")

    long_text = "".join(TABLE.format(i=i) for i in range(m["num_ctx"] // 20))
    try:
        d = chat(url, m, [{"role": "user", "content": long_text + "\nReply OK."}], predict=5)
        ok, detail = False, f"da nhan de dai va chi doc {d.get('prompt_eval_count')} token: cap nhat Ollama len ban moi"
    except urllib.error.HTTPError as e:
        msg = e.read().decode(errors="replace")
        ok, detail = e.code == 400 and "context" in msg, f"HTTP {e.code}"
    good &= report(ok, "de qua dai thi bao loi", detail)

    if speed:
        d = chat(url, m, [{"role": "user", "content": "".join(TABLE.format(i=i) for i in range(60)) + "\nDescribe these tables in about 100 words."}], predict=150)
        read = d["prompt_eval_count"] / (d["prompt_eval_duration"] / 1e9)
        write = d["eval_count"] / (d["eval_duration"] / 1e9)
        print(f"  Toc do: doc {read:.0f} token/giay, viet {write:.1f} token/giay")
        for job, n, tokens, times, out in WORK.get(label, WORK["main"]):
            hours = n * (tokens * times / read + out / write) / 3600
            print(f"    {job}: khoang {hours:.0f} gio" if hours >= 1 else f"    {job}: duoi 1 gio")
    return good


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--model")
    ap.add_argument("--config")
    ap.add_argument("--url", default="http://127.0.0.1:11434")
    ap.add_argument("--num-ctx", type=int, default=8192, help="chi dung voi --model")
    ap.add_argument("--toc-do", action="store_true", dest="speed")
    a = ap.parse_args()
    if bool(a.model) == bool(a.config):
        ap.error("dung dung mot trong hai: --model hoac --config")
    url, models = a.url, {}
    if a.config:
        import yaml
        cfg = yaml.safe_load(Path(a.config).expanduser().read_text(encoding="utf-8"))
        url, models = cfg["url"], {k: v for k, v in cfg["models"].items() if not v.get("stub")}
    else:
        models = {"model": {"model_id": a.model, "num_ctx": a.num_ctx, "think": False}}
    try:
        print("Ollama", call(url, "/api/version", timeout=10)["version"], "tai", url)
    except (urllib.error.URLError, OSError) as e:
        print(f"Khong goi duoc Ollama tai {url}: {e}\nMo cua so khac va go: ollama serve")
        return 1
    t0 = time.time()
    results = []
    for label, m in models.items():
        try:
            results.append(test_model(url, label, m, a.speed))
        except (urllib.error.URLError, OSError) as e:          # gom ca loi HTTP
            body = e.read().decode(errors="replace")[:200] if isinstance(e, urllib.error.HTTPError) else ""
            results.append(report(False, "goi model", f"{e} {body}"))
    print("TAT CA DAT" if all(results) else "CON PHEP THU HONG", f"({time.time() - t0:.0f} giay)")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
