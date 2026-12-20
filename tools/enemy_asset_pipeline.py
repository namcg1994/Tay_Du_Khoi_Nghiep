#!/usr/bin/env python3
"""Workflow tự động: TÊN ENEMY -> prompt -> OpenAI Images API (model ảnh của ChatGPT) -> tải ảnh về -> build asset game.

Chạy trên máy có OPENAI_API_KEY (lấy ở https://platform.openai.com/api-keys, tính tiền theo ảnh, KHÁC gói ChatGPT Plus).
  Windows (PowerShell):  $env:OPENAI_API_KEY = "sk-..."
                         python tools\\enemy_asset_pipeline.py "Chuột Deadline"
Chỉ dùng stdlib + Pillow (Pillow đã cần cho các tool build khác).

Các bước cho 1 enemy:
  1. Tìm enemy trong roster của tools/gen_enemy_prompts.py theo id hoặc tên (gõ có dấu/không dấu đều được).
     Quái chưa có trong roster: thêm --species "..." --look "..." (và --kind/--role nếu cần).
  2. CONCEPT (nếu chưa có source/SRC_<Ten>_Concept_v01.png): gọi API kèm ảnh tham chiếu style (Chuột + Mèo Tiểu Yêu),
     lưu ảnh, DỪNG để bạn duyệt (trừ khi --auto). Chạy lại lệnh khi đã ưng; muốn vẽ lại concept thì --redo-concept.
  3. RUN SHEET: gọi API kèm concept đã duyệt + run sheet Mèo làm tham chiếu, nhận ảnh 1x4 khung nhìn TRÁI.
     --n 2 => 2 phương án (_a, _b). Lưu vào source/.
  4. BUILD: chạy tools/build_enemy_run.py cho phương án được chọn (mặc định _a, đổi bằng --pick b):
     tách nền + bóng, căn khung, tạo CHAR/DATA/.gd/.tscn, ảnh kiểm tra exports/REF_*, và GIF xem trước exports/PREV_*.gif.
  Bước nối vào battle_field.gd (quái xuất hiện ở ải nào) vẫn làm tay.

Ví dụ:
  python tools/enemy_asset_pipeline.py --list
  python tools/enemy_asset_pipeline.py "Chồn Viral"                 # concept -> dừng chờ duyệt
  python tools/enemy_asset_pipeline.py chon_viral --n 2             # đã có concept -> 2 run sheet + build _a
  python tools/enemy_asset_pipeline.py chon_viral --build-only --pick b
  python tools/enemy_asset_pipeline.py chon_viral --dry-run          # chỉ in prompt + ảnh tham chiếu, không gọi API
  python tools/enemy_asset_pipeline.py "Yêu Thu Ngân" --species "small fox" --look "cashier fox with POS machine"
"""
import argparse
import base64
import json
import os
import subprocess
import sys
import time
import unicodedata
import urllib.error
import urllib.request
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import gen_enemy_prompts as G  # noqa: E402

API_URL = "https://api.openai.com/v1/images/edits"
DEFAULT_MODEL = "gpt-image-2.6-sunburst"
STYLE_REFS = [
    "assets/enemies/chuot_tieu_yeu/source/SRC_ChuotTieuYeu_Concept_v01.png",
    "assets/enemies/meo_tieu_yeu/source/SRC_MeoTieuYeu_Concept_v01.png",
]
RUN_REF = "assets/enemies/meo_tieu_yeu/source/SRC_MeoTieuYeu_RunSheet_v01.png"
REF_NOTE_CONCEPT = ("REFERENCE IMAGES: the attached images are approved characters of this game. "
                    "Copy their art style exactly (line weight, outline colour, shading, proportions, headband). "
                    "Do NOT copy their species or outfit: draw the NEW character described below.")
REF_NOTE_RUN = ("REFERENCE IMAGES: image 1 is the APPROVED CONCEPT of this exact character: keep its design, colours, "
                "props and proportions identical in all 4 frames. Image 2 is an approved run sheet of another minion: "
                "use it only for art style and run-cycle quality (it faces right; the new sheet must face LEFT).")


def fold(s):
    s = unicodedata.normalize("NFD", s.replace("đ", "d").replace("Đ", "D"))
    return "".join(c for c in s if unicodedata.category(c) != "Mn").lower().strip().replace(" ", "_")


def slug(name):
    return "".join(c if c.isalnum() else "_" for c in fold(name)).strip("_")


def find_enemy(q, a):
    key = fold(q)
    for e in G.ROSTER:
        if key in (e["id"], slug(e["name"])) or fold(e["name"]).startswith(key):
            return e
    if not (a.species and a.look):
        sys.exit(f"Không thấy '{q}' trong roster. Dùng --list, hoặc thêm --species và --look để tạo quái mới.")
    return dict(id=slug(q), ch=a.chapter or 0, kind=a.kind, role=a.role, name=q, species=a.species, look=a.look)


def multipart(fields, files):
    b = uuid.uuid4().hex
    out = []
    for k, v in fields.items():
        out += [f"--{b}\r\n".encode(), f'Content-Disposition: form-data; name="{k}"\r\n\r\n'.encode(), str(v).encode(), b"\r\n"]
    for k, path in files:
        with open(path, "rb") as f:
            data = f.read()
        out += [f"--{b}\r\n".encode(),
                f'Content-Disposition: form-data; name="{k}"; filename="{os.path.basename(path)}"\r\n'.encode(),
                b"Content-Type: image/png\r\n\r\n", data, b"\r\n"]
    out.append(f"--{b}--\r\n".encode())
    return b"".join(out), f"multipart/form-data; boundary={b}"


def call_api(prompt, refs, a, size, n):
    key = os.environ.get("OPENAI_API_KEY")
    if not key:
        sys.exit("Chưa có OPENAI_API_KEY. PowerShell: $env:OPENAI_API_KEY = \"sk-...\"")
    fields = {"model": a.model, "prompt": prompt, "n": n, "size": size, "quality": a.quality,
              "background": "opaque", "output_format": "png"}
    body, ctype = multipart(fields, [("image[]", p) for p in refs])
    req = urllib.request.Request(API_URL, data=body, method="POST",
                                 headers={"Authorization": f"Bearer {key}", "Content-Type": ctype})
    for attempt in range(4):
        try:
            print(f"  gọi API ({a.model}, {size}, n={n})... có thể mất 1-2 phút")
            with urllib.request.urlopen(req, timeout=600) as r:
                return [base64.b64decode(d["b64_json"]) for d in json.load(r)["data"]]
        except urllib.error.HTTPError as e:
            msg = e.read().decode("utf-8", "replace")
            if e.code in (429, 500, 502, 503) and attempt < 3:
                print(f"  lỗi {e.code}, thử lại sau {5 * 2 ** attempt}s"); time.sleep(5 * 2 ** attempt); continue
            sys.exit(f"API lỗi {e.code}: {msg[:800]}")
        except urllib.error.URLError as e:
            if attempt < 3:
                time.sleep(5 * 2 ** attempt); continue
            sys.exit(f"Không kết nối được API: {e}")


def full_prompt(p, note):
    return f"{note}\n\n{p['prompt']}\n\nAVOID: {p['negative_prompt']}"


def make_gif(eid, P):
    from PIL import Image
    strip = Image.open(os.path.join(ROOT, "assets", "enemies", eid, f"CHAR_{P}_Run_v01.png")).convert("RGBA")
    n = json.load(open(os.path.join(ROOT, "assets", "enemies", eid, f"DATA_{P}_Run_v01.json")))["frames"]
    fw = strip.width // n
    frames = []
    for i in range(n * 2):
        bg = Image.new("RGBA", (fw + 40, strip.height + 30), (58, 52, 78, 255))
        f = strip.crop(((i % n) * fw, 0, (i % n + 1) * fw, strip.height))
        bg.alpha_composite(f, (20, 10))
        frames.append(bg.convert("RGB"))
    out = os.path.join(ROOT, "exports", f"PREV_{P}_Run_v01.gif")
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=100, loop=0)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("enemy", nargs="?", help="id hoặc tên enemy")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--n", type=int, default=1, help="số phương án run sheet (1-4)")
    ap.add_argument("--pick", default="a", help="phương án đem build (a, b, ...)")
    ap.add_argument("--auto", action="store_true", help="không dừng chờ duyệt concept")
    ap.add_argument("--redo-concept", action="store_true")
    ap.add_argument("--build-only", action="store_true", help="không gọi API, chỉ build từ sheet đã tải")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--model", default=DEFAULT_MODEL)
    ap.add_argument("--quality", default="high", choices=["low", "medium", "high", "xhigh", "max", "auto"])
    ap.add_argument("--run-size", default="2048x1024", help="nếu model báo lỗi cỡ, dùng 1536x1024")
    ap.add_argument("--height", type=float, help="chiều cao trong game px (mặc định 196, boss 275)")
    ap.add_argument("--species"); ap.add_argument("--look"); ap.add_argument("--chapter", type=int)
    ap.add_argument("--kind", default="mob", choices=["mob", "stage_boss", "chapter_boss"])
    ap.add_argument("--role", default="swarm", choices=["swarm", "bruiser", "striker"])
    a = ap.parse_args()

    if a.list or not a.enemy:
        for e in G.ROSTER:
            print(f"ch{e['ch']}  {e['kind']:<13} {e['id']:<24} {e['name']}")
        return
    e = find_enemy(a.enemy, a)
    eid, P = e["id"], "".join(w.capitalize() for w in e["id"].split("_"))
    src = os.path.join(ROOT, "assets", "enemies", eid, "source")
    os.makedirs(src, exist_ok=True)
    open(os.path.join(src, ".gdignore"), "a").close()
    concept = os.path.join(src, f"SRC_{P}_Concept_v01.png")
    print(f"== {e['name']} ({eid}), chương {e['ch']}, {e['kind']}")

    if not a.build_only:
        # ---- 1. concept
        if a.redo_concept or not os.path.exists(concept):
            p = G.build(e, "concept", "gray")
            refs = [os.path.join(ROOT, r) for r in STYLE_REFS]
            prompt = full_prompt(p, REF_NOTE_CONCEPT)
            if a.dry_run:
                print("[concept] ảnh tham chiếu:", refs, "\n", prompt); return
            img = call_api(prompt, refs, a, "1024x1536", 1)[0]
            open(concept, "wb").write(img)
            print("  concept:", concept)
            if not a.auto:
                print("\nDuyệt concept rồi chạy lại cùng lệnh để vẽ run sheet (hoặc --redo-concept để vẽ lại).")
                return
        # ---- 2. run sheet
        p = G.build(e, "run", "gray")
        refs = [concept, os.path.join(ROOT, RUN_REF)]
        prompt = full_prompt(p, REF_NOTE_RUN)
        if a.dry_run:
            print("[run] ảnh tham chiếu:", refs, "\n", prompt); return
        imgs = call_api(prompt, refs, a, a.run_size, max(1, min(4, a.n)))
        for i, img in enumerate(imgs):
            path = os.path.join(src, f"SRC_{P}_RunSheet_v01_{'abcd'[i]}.png")
            open(path, "wb").write(img)
            print("  run sheet:", path)

    # ---- 3. build
    sheet = os.path.join(src, f"SRC_{P}_RunSheet_v01_{a.pick}.png")
    if not os.path.exists(sheet):
        sys.exit(f"Chưa có {sheet}")
    height = a.height or (275.0 if e["kind"] != "mob" else 196.0)
    cmd = [sys.executable, "-I", os.path.join(HERE, "build_enemy_run.py"), eid, sheet, "--bg", "gray",
           "--height", str(height), "--hit", str(round(height * 0.29))]
    subprocess.run(cmd, check=True)
    gif = make_gif(eid, P)
    print(f"\nXong. Xem: exports/REF_{P}_Run_v01.png và {os.path.relpath(gif, ROOT)}")
    print(f"Scene: assets/enemies/{eid}/{eid}.tscn (nối vào assets/ui/main/battle_field.gd để quái xuất hiện).")


if __name__ == "__main__":
    main()
