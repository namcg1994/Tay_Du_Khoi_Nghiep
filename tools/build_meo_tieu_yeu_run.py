"""Cắt sheet "Mèo Tiểu Yêu chạy" (4x2 = 8 khung, nhìn sang PHẢI, nền xám phẳng có bóng đổ) thành 1 dải ngang cho game.

Dùng: python3 -I tools/build_meo_tieu_yeu_run.py [đường_dẫn_sheet]
  Không truyền => dùng assets/enemies/meo_tieu_yeu/source/SRC_MeoTieuYeu_RunSheet_v01.png
  (truyền đường dẫn khác - png/webp đều được - thì sheet được lưu đè vào chỗ đó, đổi sang PNG)

Sheet gốc: 1536x1024, nền xám ~#DADADA KHÔNG trong suốt, dưới chân mỗi khung có bóng đổ xám (~#B0A9A9).
Các bước:
  1. Tách nền: flood-fill từ mép ảnh qua pixel "xám trung tính" (nền + bóng đổ, ít màu, đủ sáng). Viền nâu đậm của
     nhân vật chặn flood nên lông xám/áo trắng bên trong không bị ăn. Dải 3px sát nền ngoài được ước lượng alpha
     theo khoảng cách màu so với nền + gỡ màu nền khỏi pixel bán trong. Bóng đổ bị bỏ (game tự vẽ bóng).
  2. Chia ô đều 4x2, lấy bbox từng khung. Chân/ground giữ nguyên theo toạ độ ô (khung nhảy lên không bị hạ xuống đất).
     Trục x của khung = trọng tâm alpha của phần thân (bỏ đuôi và đầu) để khung không bị giật ngang khi chạy.
  3. Dồn mọi khung vào cùng một canvas: đáy-giữa canvas = chân nhân vật (gốc toạ độ của scene), thu nhỏ GAME_SCALE.

Đầu ra (assets/enemies/meo_tieu_yeu/):
  CHAR_MeoTieuYeu_Run_v01.png   dải 8 khung ngang (dùng Sprite2D hframes=8; nhân vật nhìn sang PHẢI, game lật lại)
  DATA_MeoTieuYeu_Run_v01.json  kích thước khung, số khung, fps gợi ý
  exports/REF_MeoTieuYeu_Run_v01.png  ảnh kiểm tra (nền tối + vạch đất + vạch gốc)
"""
import json
import os
import sys
from collections import deque

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "enemies", "meo_tieu_yeu")
SRC_DIR = os.path.join(OUT_DIR, "source")
SRC = os.path.join(SRC_DIR, "SRC_MeoTieuYeu_RunSheet_v01.png")

COLS, ROWS = 4, 2
GAME_SCALE = 0.4       # khung ~420px -> ~170px; Idle game cao 480 so với Chuột 196 nên scene tự scale theo display_height
ALPHA_FLOOR = 12
PAD = 6
FPS = 12

BG_TOL = 26.0          # gần màu nền hẳn
SHADOW_SAT = 16        # max(r,g,b)-min(r,g,b) <= mức này => xám trung tính (nền/bóng)
SHADOW_MIN_LUM = 150   # đủ sáng mới coi là bóng (lông xám nhân vật tối hơn và có viền nâu bao quanh)
BAND = 3
NOISE_FLOOR = 10.0
FULL_AT = 70.0


def dist(p, bg):
    d0, d1, d2 = p[0] - bg[0], p[1] - bg[1], p[2] - bg[2]
    return (d0 * d0 + d1 * d1 + d2 * d2) ** 0.5


def median_bg(im):
    w, h = im.size
    vals = []
    for x0, y0 in ((0, 0), (w - 12, 0), (0, h - 12), (w - 12, h - 12)):
        for y in range(y0, y0 + 12):
            for x in range(x0, x0 + 12):
                vals.append(im.getpixel((x, y)))
    return tuple(sorted(v[c] for v in vals)[len(vals) // 2] for c in range(3))


def is_bg_like(p, bg):
    if dist(p, bg) <= BG_TOL:
        return True
    return (max(p) - min(p) <= SHADOW_SAT) and (sum(p) / 3 >= SHADOW_MIN_LUM)


def outside_mask(im, bg):
    w, h = im.size
    px = im.load()
    mask = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0))
        q.append((x, h - 1))
    for y in range(h):
        q.append((0, y))
        q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if mask[i] or not is_bg_like(px[x, y], bg):
            continue
        mask[i] = 1
        if x > 0:
            q.append((x - 1, y))
        if x < w - 1:
            q.append((x + 1, y))
        if y > 0:
            q.append((x, y - 1))
        if y < h - 1:
            q.append((x, y + 1))
    return mask


def dilate(mask, w, h, r):
    tmp = bytearray(w * h)
    for y in range(h):
        row = y * w
        for x in range(w):
            if mask[row + x]:
                for xx in range(max(0, x - r), min(w, x + r + 1)):
                    tmp[row + xx] = 1
    out = bytearray(w * h)
    for x in range(w):
        for y in range(h):
            if tmp[y * w + x]:
                for yy in range(max(0, y - r), min(h, y + r + 1)):
                    out[yy * w + x] = 1
    return out


def matte(im):
    w, h = im.size
    bg = median_bg(im)
    print("màu nền", bg)
    out_mask = outside_mask(im, bg)
    band = dilate(out_mask, w, h, BAND)
    src = im.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    for y in range(h):
        row = y * w
        for x in range(w):
            i = row + x
            p = src[x, y]
            if out_mask[i]:
                dst[x, y] = (0, 0, 0, 0)
            elif not band[i]:
                dst[x, y] = (p[0], p[1], p[2], 255)
            else:
                d = dist(p, bg)
                a = min(1.0, max(0.0, (d - NOISE_FLOOR) / (FULL_AT - NOISE_FLOOR)))
                if a <= 0.0:
                    dst[x, y] = (0, 0, 0, 0)
                elif a >= 1.0:
                    dst[x, y] = (p[0], p[1], p[2], 255)
                else:
                    f = [max(0, min(255, round(bg[c] + (p[c] - bg[c]) / a))) for c in range(3)]
                    dst[x, y] = (f[0], f[1], f[2], round(a * 255))
    return out


def clean_specks(im, min_area=400):
    """Xoá đốm rời nhỏ (sót bóng/nhiễu): thành phần liên thông alpha>40 có diện tích < min_area."""
    w, h = im.size
    a = im.getchannel("A").load()
    seen = bytearray(w * h)
    px = im.load()
    for y in range(h):
        for x in range(w):
            if seen[y * w + x] or a[x, y] <= 40:
                continue
            comp, q = [], deque([(x, y)])
            seen[y * w + x] = 1
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and a[nx, ny] > 40:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if len(comp) < min_area:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
    return im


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
    raw = Image.open(path).convert("RGB")
    if os.path.abspath(path) != os.path.abspath(SRC):
        raw.save(SRC)
    sheet = clean_specks(matte(raw))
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
            print("khung", len(cells), "bbox", bb, "trục x", round(px, 1), "(biên ô:", cell.width, "x", cell.height, ")")

    ground = max(bb[3] for bb, _ in info)
    left = max(px - bb[0] for bb, px in info) + PAD
    right = max(bb[2] - px for bb, px in info) + PAD
    top = max(ground - bb[1] for bb, _ in info) + PAD
    half = max(left, right)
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
    game.save(os.path.join(OUT_DIR, "CHAR_MeoTieuYeu_Run_v01.png"))
    with open(os.path.join(OUT_DIR, "DATA_MeoTieuYeu_Run_v01.json"), "w") as fp:
        json.dump({"frames": n, "frame_size": [gw, gh], "fps": FPS, "faces": "right", "pivot": "bottom_center"}, fp, indent=2)
    print("ok", game.size, "khung", gw, "x", gh)

    cols = 4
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
    sheet_im.save(os.path.join(ROOT, "exports", "REF_MeoTieuYeu_Run_v01.png"))


main()
