#!/usr/bin/env python3
"""Vòng lặp làm asset quái: prompt -> ChatGPT (Claude in Chrome điều khiển) -> ảnh -> build -> duyệt -> nối vào game.

Script này KHÔNG tự mở ChatGPT. Phần trình duyệt do Claude (Claude Desktop + Claude in Chrome) làm theo
skill "enemy-asset-chatgpt-loop". Script chỉ giữ hàng đợi, nhận ảnh tải về, build sprite, làm preview
và (khi đã được duyệt) nối quái vào assets/ui/main/battle_field.gd.

Nguồn prompt: tools/enemy_prompts/chuong<N>.md (định dạng như các file prompt trước):
    ## <Tên quái>
    `<id>`: <ghi chú; có "thay Chuột Thực Tập" / "thay Mèo Quản Lý" / "thay Chuột Deadline" / "Đại Boss" / "Boss Ải">
    ```<prompt>```
    Negative:
    ```<negative>```
Prompt có "2 x 2 grid" thì sheet là lưới 2x2, còn lại là 1 hàng 4 khung.

Lệnh:
    python tools/asset_loop.py status [--chapter N]
    python tools/asset_loop.py next [--chapter N]            # in JSON quái kế tiếp cần gen (prompt, negative, ảnh tham chiếu)
    python tools/asset_loop.py latest-download [--since EPOCH] # ảnh PNG/WEBP mới nhất trong thư mục Downloads
    python tools/asset_loop.py ingest <id> <ảnh> [--holes TOL] [--shadow-band F]   # build sprite + preview GIF
    python tools/asset_loop.py redo <id>                      # bỏ kết quả, cho gen lại
    python tools/asset_loop.py approve <id>|--chapter N        # đánh dấu đã duyệt (người dùng nói "duyệt")
    python tools/asset_loop.py wire <N> [--dry-run]           # nối chương N vào battle_field.gd (chỉ quái đã duyệt)
Trạng thái lưu ở tools/asset_loop_state.json: todo -> built -> approved -> wired.
"""
import argparse
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
PROMPT_DIR = os.path.join(HERE, "enemy_prompts")
STATE = os.path.join(HERE, "asset_loop_state.json")
BATTLE_FIELD = os.path.join(ROOT, "assets", "ui", "main", "battle_field.gd")
REFS = [
    "assets/enemies/chuot_tieu_yeu/source/SRC_ChuotTieuYeu_Concept_v01.png",
    "assets/enemies/meo_tieu_yeu/source/SRC_MeoTieuYeu_RunSheet_v01.png",
]
ROLE_KEYS = [("Chuột Thực Tập", "thuc_tap"), ("Mèo Quản Lý", "quan_ly"), ("Chuột Deadline", "deadline"),
             ("Đại Boss", "boss"), ("Boss Ải", "stage_boss")]
ROLE_SCALE = {"thuc_tap": 0.9, "quan_ly": 1.12, "deadline": 1.0}
BOSS_SCALE = {1: 1.7, 2: 1.7, 3: 1.9}     # theo số nhân vật trong sprite boss


def pascal(eid):
    return "".join(p.capitalize() for p in eid.split("_"))


def load_state():
    if os.path.exists(STATE):
        with open(STATE, encoding="utf-8") as f:
            return json.load(f)
    return {}


def save_state(st):
    with open(STATE, "w", encoding="utf-8") as f:
        json.dump(st, f, ensure_ascii=False, indent=1)


def parse_md(path):
    chapter = int(re.search(r"chuong(\d+)", os.path.basename(path)).group(1))
    text = open(path, encoding="utf-8").read()
    out = []
    for sec in re.split(r"^## ", text, flags=re.M)[1:]:
        name = sec.splitlines()[0].strip()
        m = re.search(r"^`([a-z0-9_]+)`:\s*(.*)$", sec, flags=re.M)
        blocks = re.findall(r"```\n(.*?)\n```", sec, flags=re.S)
        if not m or len(blocks) < 2:
            continue
        note = m.group(2)
        role = next((r for k, r in ROLE_KEYS if k in note), "extra")
        grid = "2 x 2 grid" in blocks[0]
        count = 3 if re.search(r"\bTHREE\b", blocks[0]) else (2 if re.search(r"\bTWO\b| couple ", blocks[0]) else 1)
        out.append({"id": m.group(1), "name": name, "chapter": chapter, "role": role, "note": note,
                    "prompt": blocks[0], "negative": blocks[1], "cols": 2 if grid else 4, "rows": 2 if grid else 1,
                    "count": count})
    return out


def roster(chapter=None):
    items = []
    for p in sorted(glob.glob(os.path.join(PROMPT_DIR, "chuong*.md")), key=lambda s: int(re.search(r"(\d+)", os.path.basename(s)).group(1))):
        items += parse_md(p)
    return [e for e in items if chapter is None or e["chapter"] == chapter]


def find(eid):
    for e in roster():
        if e["id"] == eid:
            return e
    sys.exit(f"không thấy '{eid}' trong {PROMPT_DIR}/chuong*.md")


def status_of(st, eid):
    return st.get(eid, {}).get("status", "todo")


def cmd_status(a):
    st = load_state()
    for e in roster(a.chapter):
        print(f"ch{e['chapter']}  {status_of(st, e['id']):9s} {e['role']:10s} {e['id']:24s} {e['name']}")


def cmd_next(a):
    st = load_state()
    for e in roster(a.chapter):
        if status_of(st, e["id"]) == "todo":
            e = dict(e, refs=[os.path.join(ROOT, r) for r in REFS if os.path.exists(os.path.join(ROOT, r))],
                     downloads=downloads_dir(), started=int(time.time()))
            print(json.dumps(e, ensure_ascii=False, indent=1))
            return
    print(json.dumps({"done": True, "chapter": a.chapter}))


def downloads_dir():
    return os.path.join(os.path.expanduser("~"), "Downloads")


def cmd_latest(a):
    files = [f for ext in ("png", "webp", "jpg", "jpeg") for f in glob.glob(os.path.join(downloads_dir(), f"*.{ext}"))]
    files = [f for f in files if os.path.getmtime(f) >= (a.since or 0)]
    if not files:
        sys.exit("chưa có ảnh mới trong Downloads")
    print(max(files, key=os.path.getmtime))


def make_preview(eid, scale):
    from PIL import Image
    d = os.path.join(ROOT, "assets", "enemies", eid)
    strip = Image.open(os.path.join(d, f"CHAR_{pascal(eid)}_Run_v01.png")).convert("RGBA")
    n = 4
    w = strip.width // n
    k = 150 * scale / strip.height
    frames = []
    for i in range(8):
        f = strip.crop(((i % n) * w, 0, (i % n + 1) * w, strip.height)).resize((max(1, int(w * k)), max(1, int(strip.height * k))))
        bg = Image.new("RGBA", (f.width + 60, f.height + 50), (52, 36, 78, 255))
        bg.alpha_composite(f, (30, bg.height - 25 - f.height))
        frames.append(bg.convert("RGB"))
    os.makedirs(os.path.join(ROOT, "exports"), exist_ok=True)
    out = os.path.join(ROOT, "exports", f"PREV_{pascal(eid)}_Run.gif")
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=100, loop=0)
    return out


def cmd_ingest(a):
    e = find(a.id)
    src = os.path.abspath(a.image)
    if not os.path.exists(src):
        sys.exit(f"không có file {src}")
    d = os.path.join(ROOT, "assets", "enemies", e["id"])
    if os.path.isdir(d) and status_of(load_state(), e["id"]) == "todo" and not load_state().get(e["id"], {}).get("redo"):
        sys.exit(f"{d} đã có sẵn (quái cũ?). Xoá hoặc đổi id trước khi ingest.")
    holes = a.holes if a.holes is not None else (14 if e["count"] > 1 else 0)
    band = a.shadow_band if a.shadow_band is not None else (1.0 if e["count"] > 2 else 0.22)
    cmd = [sys.executable, os.path.join(HERE, "build_enemy_run.py"), e["id"], src,
           "--cols", str(e["cols"]), "--rows", str(e["rows"]), "--shadow-band", str(band)]
    if holes:
        cmd += ["--holes", str(holes)]
    subprocess.run(cmd, check=True)
    scale = BOSS_SCALE.get(e["count"], 1.7) if e["role"] == "boss" else ROLE_SCALE.get(e["role"], 1.4)
    prev = make_preview(e["id"], scale)
    st = load_state()
    st[e["id"]] = {"status": "built", "sheet": src, "holes": holes, "shadow_band": band, "preview": prev,
                   "scale": scale, "time": int(time.time())}
    save_state(st)
    print(json.dumps({"id": e["id"], "status": "built", "preview": prev,
                      "ref": os.path.join(ROOT, "exports", f"REF_{pascal(e['id'])}_Run_v01.png")}, ensure_ascii=False))


def cmd_redo(a):
    st = load_state()
    st[a.id] = {"status": "todo", "redo": True}
    save_state(st)
    print(f"{a.id} -> todo (ingest lần sau ghi đè sprite, giữ .gd/.tscn)")


def cmd_approve(a):
    st = load_state()
    ids = [e["id"] for e in roster(a.chapter)] if a.chapter else [a.id]
    for i in ids:
        if status_of(st, i) == "built":
            st[i]["status"] = "approved"
            print("approved", i)
    save_state(st)


def cmd_wire(a):
    st = load_state()
    items = {e["role"]: e for e in roster(a.chapter) if e["role"] in ("thuc_tap", "quan_ly", "deadline", "boss")}
    ready = {r: e for r, e in items.items() if status_of(st, e["id"]) in ("approved", "wired")}
    missing = [e["id"] for r, e in items.items() if r not in ready]
    if not ready:
        sys.exit("chưa có quái nào được duyệt cho chương này")
    src = open(BATTLE_FIELD, encoding="utf-8").read()
    s = src
    # 1) ENEMY_SCENES: thêm trước dấu } đóng của dict
    m = re.search(r"const ENEMY_SCENES[^{]*\{(.*?)\n\}", s, flags=re.S)
    if not m:
        sys.exit("không tìm thấy ENEMY_SCENES trong battle_field.gd")
    add = ""
    for e in ready.values():
        if f'"{e["id"]}":' not in m.group(1):
            add += f'\t"{e["id"]}": "res://assets/enemies/{e["id"]}/{e["id"]}.tscn",\n'
    if add:
        add = f"\t# Chương {a.chapter} (tools/asset_loop.py)\n" + add
        s = s[:m.end(1)] + "\n" + add.rstrip("\n") + s[m.end(1):]
    # 2) LOOK_BY_CHAPTER: thay/ thêm khối "<N>: {...},"
    m = re.search(r"const LOOK_BY_CHAPTER[^{]*\{(.*?)\n\}", s, flags=re.S)
    if not m:
        sys.exit("không tìm thấy LOOK_BY_CHAPTER trong battle_field.gd")
    lines = []
    for r in ("thuc_tap", "quan_ly", "deadline", "boss"):
        if r in ready:
            sc = st[ready[r]["id"]].get("scale") or (ROLE_SCALE.get(r) or BOSS_SCALE.get(ready[r]["count"], 1.7))
            lines.append(f'\t\t"{r}": {{"species": "{ready[r]["id"]}", "scale": {sc}, "tint": Color(1.0, 1.0, 1.0)}},')
    block = f"\t{a.chapter}: {{\n" + "\n".join(lines) + "\n\t},"
    body = m.group(1)
    old = re.search(rf"\n\t{a.chapter}: \{{.*?\n\t\}},", body, flags=re.S)
    body2 = body[:old.start()] + "\n" + block + body[old.end():] if old else body + "\n" + block
    s = s[:m.start(1)] + body2 + s[m.end(1):]
    if a.dry_run:
        import difflib
        sys.stdout.writelines(difflib.unified_diff(src.splitlines(True), s.splitlines(True), "battle_field.gd", "battle_field.gd (mới)"))
        return
    shutil.copy2(BATTLE_FIELD, BATTLE_FIELD + ".bak")
    with open(BATTLE_FIELD, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    for e in ready.values():
        st[e["id"]]["status"] = "wired"
    save_state(st)
    print(json.dumps({"chapter": a.chapter, "wired": [e["id"] for e in ready.values()], "missing": missing,
                      "backup": BATTLE_FIELD + ".bak"}, ensure_ascii=False))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("status"); p.add_argument("--chapter", type=int); p.set_defaults(f=cmd_status)
    p = sub.add_parser("next"); p.add_argument("--chapter", type=int); p.set_defaults(f=cmd_next)
    p = sub.add_parser("latest-download"); p.add_argument("--since", type=float); p.set_defaults(f=cmd_latest)
    p = sub.add_parser("ingest"); p.add_argument("id"); p.add_argument("image")
    p.add_argument("--holes", type=int); p.add_argument("--shadow-band", type=float); p.set_defaults(f=cmd_ingest)
    p = sub.add_parser("redo"); p.add_argument("id"); p.set_defaults(f=cmd_redo)
    p = sub.add_parser("approve"); p.add_argument("id", nargs="?"); p.add_argument("--chapter", type=int); p.set_defaults(f=cmd_approve)
    p = sub.add_parser("wire"); p.add_argument("chapter", type=int); p.add_argument("--dry-run", action="store_true"); p.set_defaults(f=cmd_wire)
    a = ap.parse_args()
    a.f(a)


if __name__ == "__main__":
    main()
