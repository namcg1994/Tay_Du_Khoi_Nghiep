"""Cắt sheet "Chuột Tiểu Yêu chạy" (4x2 = 8 khung, nhìn sang PHẢI, nền trong suốt) thành 1 dải ngang cho game.

Dùng: python3 -I tools/build_chuot_tieu_yeu_run.py [đường_dẫn_sheet]
  Không truyền => dùng assets/enemies/chuot_tieu_yeu/source/SRC_ChuotTieuYeu_RunSheet_v01.png
  (truyền đường dẫn khác thì sheet được lưu đè vào chỗ đó, đổi sang PNG)

Các bước:
  1. Dọn nhiễu alpha (webp để lại hàng trăm nghìn pixel alpha rất thấp) và gỡ quầng trắng ở mép bán trong.
  2. Chia ô đều 4x2, lấy bbox từng khung. Chân/ground giữ nguyên theo toạ độ ô (khung nhảy lên không bị hạ xuống đất).
     Trục x của khung = trọng tâm alpha của phần thân (bỏ đuôi và mào) để khung không bị giật ngang khi chạy.
  3. Dồn mọi khung vào cùng một canvas: đáy-giữa canvas = chân nhân vật (gốc toạ độ của scene), thu nhỏ GAME_SCALE.

Đầu ra (assets/enemies/chuot_tieu_yeu/):
  CHAR_ChuotTieuYeu_Run_v01.png   dải 8 khung ngang (dùng Sprite2D hframes=8; nhân vật nhìn sang PHẢI, game lật lại)
  DATA_ChuotTieuYeu_Run_v01.json  kích thước khung, số khung, fps gợi ý
  exports/REF_ChuotTieuYeu_Run_v01.png  ảnh kiểm tra (nền tối + vạch đất + vạch gốc)
"""
import json
import os
import shutil
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "enemies", "chuot_tieu_yeu")
SRC_DIR = os.path.join(OUT_DIR, "source")
SRC = os.path.join(SRC_DIR, "SRC_ChuotTieuYeu_RunSheet_v01.png")

COLS, ROWS = 4, 2
GAME_SCALE = 0.5
ALPHA_FLOOR = 12      # alpha nhỏ hơn mức này coi là nhiễu
PAD = 6
FPS = 12


def clean(im):
    """Xoá alpha nhiễu, bỏ quầng trắng: pixel bán trong gần trắng thì kéo màu về màu viền nâu lân cận."""
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < ALPHA_FLOOR:
                px[x, y] = (0, 0, 0, 0)
    return im


def defringe(im):
    """Pixel bán trong (alpha<255) mà sáng hơn hẳn pixel đặc lân cận => ám trắng; lấy màu pixel đặc gần nhất."""
    px = im.load()
    w, h = im.size
    out = im.copy()
    op = out.load()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0 or a >= 250:
                continue
            best = None
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
                q = px[x + dx, y + dy]
                if q[3] >= 250 and (best is None or sum(q[:3]) < sum(best[:3])):
                    best = q
            if best is not None and sum((r, g, b)) > sum(best[:3]) + 150:
                op[x, y] = (best[0], best[1], best[2], a)
    return out


def body_center_x(cell):
    """Trọng tâm x theo alpha của dải thân + hông (45%..80% chiều cao) để trục rơi giữa hai bàn chân, không bám vào đầu."""
    a = cell.getchannel("A")
    box = a.point(lambda v: 255 if v > 40 else 0).getbbox()
    x0, y0, x1, y1 = box
    hh = y1 - y0
    top = a.crop((x0, y0 + int(hh * 0.45), x1, y0 + int(hh * 0.80))).point(lambda v: 255 if v > 40 else 0)
    px = top.load()
    sx = n = 0
    for y in range(top.height):
        for x in range(top.width):
            if px[x, y]:
                sx += x
                n += 1
    return x0 + (sx / n if n else (x1 - x0) / 2)


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    os.makedirs(SRC_DIR, exist_ok=True)
    sheet = Image.open(path).convert("RGBA")
    if os.path.abspath(path) != os.path.abspath(SRC):
        sheet.save(SRC)
    sheet = defringe(clean(sheet))
    cw, ch = sheet.width / COLS, sheet.height / ROWS

    cells, info = [], []
    for r in range(ROWS):
        for c in range(COLS):
            box = (round(c * cw), round(r * ch), round((c + 1) * cw), round((r + 1) * ch))
            cell = sheet.crop(box)
            bb = cell.getchannel("A").point(lambda v: 255 if v > 10 else 0).getbbox()
            px = body_center_x(cell)
            cells.append(cell)
            info.append((bb, px))
            print("khung", len(cells), "bbox", bb, "trục x", round(px, 1))

    ground = max(bb[3] for bb, _ in info)
    left = max(px - bb[0] for bb, px in info) + PAD
    right = max(bb[2] - px for bb, px in info) + PAD
    top = max(ground - bb[1] for bb, _ in info) + PAD
    half = max(left, right)                      # đối xứng quanh trục để gốc nằm giữa đáy
    fw, fh = round(half * 2), round(top)
    print("canvas khung", fw, "x", fh, "ground", ground)

    n = len(cells)
    strip = Image.new("RGBA", (fw * n, fh))
    for i, (cell, (bb, px)) in enumerate(zip(cells, info)):
        frame = Image.new("RGBA", (fw, fh))
        frame.paste(cell, (round(fw / 2 - px), round(fh - ground)), cell)
        strip.paste(frame, (i * fw, 0))

    gw, gh = round(fw * GAME_SCALE), round(fh * GAME_SCALE)
    game = Image.new("RGBA", (gw * n, gh))
    for i in range(n):
        f = strip.crop((i * fw, 0, (i + 1) * fw, fh)).resize((gw, gh), Image.LANCZOS)
        game.paste(f, (i * gw, 0))
    game.save(os.path.join(OUT_DIR, "CHAR_ChuotTieuYeu_Run_v01.png"))
    with open(os.path.join(OUT_DIR, "DATA_ChuotTieuYeu_Run_v01.json"), "w") as fp:
        json.dump({"frames": n, "frame_size": [gw, gh], "fps": FPS, "faces": "right", "pivot": "bottom_center"}, fp, indent=2)
    print("ok", game.size, "khung", gw, "x", gh)

    # ảnh kiểm tra: 2 hàng x 4 khung, nền tối, vạch đất (xanh) + vạch trục (đỏ)
    cols = 4
    sc = 1.0
    sheet_im = Image.new("RGB", (gw * cols, gh * 2), (46, 40, 62))
    d = ImageDraw.Draw(sheet_im)
    for i in range(n):
        ox, oy = (i % cols) * gw, (i // cols) * gh
        f = game.crop((i * gw, 0, (i + 1) * gw, gh))
        sheet_im.paste(f, (ox, oy), f)
        d.line((ox, oy + gh - 1, ox + gw, oy + gh - 1), fill=(60, 220, 120))
        d.line((ox + gw // 2, oy, ox + gw // 2, oy + gh), fill=(240, 70, 70))
        d.rectangle((ox, oy, ox + gw - 1, oy + gh - 1), outline=(90, 84, 110))
    os.makedirs(os.path.join(ROOT, "exports"), exist_ok=True)
    sheet_im.save(os.path.join(ROOT, "exports", "REF_ChuotTieuYeu_Run_v01.png"))


main()
