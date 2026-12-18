"""Cắt sheet VFX KHIÊN ĐỒNG ĐỘI của skill "Buổi Coaching Thức Tỉnh" thành 6 PNG trong suốt.

Dùng: python3 -I tools/build_coaching_shield_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/duong_tang/source/SRC_FX_CoachingShield_Sheet_v01.png

Sheet 1536x1024 = lưới 3x2 (ô 512x512), nền đen thuần (giống sheet hoa sen) => alpha = kênh sáng nhất, vẽ blend CỘNG.
Khung: 1 Vong (vòng nền) · 2 Hien (vòm trong suốt hiện) · 3 Lon (vòm đặc + sen) · 4 No (bùng sáng, dấu +) ·
       5 Lap (duy trì, vòng xoáy + dấu +) · 6 Tan (mờ dần, tia lấp lánh).
Mỗi khung được dịch sao cho TÂM MÉP ĐÁY vòm (giữa mép dưới, trên đường mép) rơi đúng ANCHOR trong canvas 640x640
=> đổi khung không bị nhảy; Godot chỉ cần đặt ANCHOR tại giữa chân đội hình.

Đầu ra: assets/fx/duong_tang/coaching/FX_DuongTang_Khien_<Tên>_v01.png
        exports/REF_FX_CoachingShield_Contact_v01.png (kiểm tra trên nền tối + nền sáng, vạch đỏ = neo)
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "fx", "duong_tang", "source", "SRC_FX_CoachingShield_Sheet_v01.png")
OUT_DIR = os.path.join(ROOT, "assets", "fx", "duong_tang", "coaching")
CONTACT = os.path.join(ROOT, "exports", "REF_FX_CoachingShield_Contact_v01.png")

NAMES = ["Vong", "Hien", "Lon", "No", "Lap", "Tan"]
CELL = 512
CANVAS = 640
ANCHOR = (320, 400)         # tâm elip mép đáy vòm trong canvas đầu ra
NOISE_FLOOR = 6
RIM_LUM = 110               # ngưỡng "sáng" để tìm mép đáy
RIM_BAND = 26               # bề dày dải mép đáy (px) dùng để đo tâm ngang
RIM_HALF_H = 42             # nửa chiều cao elip mép đáy (px, trong ô 512)


def key_black(cell):
    w, h = cell.size
    src = cell.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = (max(0, c - NOISE_FLOOR) for c in src[x, y])
            m = max(r, g, b)
            if m == 0:
                dst[x, y] = (0, 0, 0, 0)
                continue
            k = 255.0 / m
            dst[x, y] = (min(255, round(r * k)), min(255, round(g * k)), min(255, round(b * k)),
                         min(255, round(m * 255.0 / (255 - NOISE_FLOOR))))
    return out


def rim_anchor(cell):
    """(x, y) tâm mép đáy: y = hàng sáng thấp nhất có bề ngang đáng kể, x = giữa các điểm sáng trong dải mép quanh đó."""
    g = cell.convert("L")
    px = g.load()
    w, h = g.size
    rows = []
    for y in range(h):
        xs = [x for x in range(w) if px[x, y] > RIM_LUM]
        rows.append(xs)
    bottom = 0
    for y in range(h - 1, -1, -1):
        if len(rows[y]) >= 40:
            bottom = y
            break
    xs_all = []
    for y in range(max(0, bottom - RIM_BAND), bottom + 1):
        xs_all += rows[y]
    cx = (min(xs_all) + max(xs_all)) / 2.0
    # mép đáy là elip dẹt cao ~85 px: tâm elip cao hơn điểm thấp nhất ~42 px
    return round(cx), bottom - RIM_HALF_H


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    sheet = Image.open(path).convert("RGB")
    assert sheet.size == (1536, 1024), "sheet phải là 1536x1024, nhận %s" % (sheet.size,)
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONTACT), exist_ok=True)
    outs, anchors = [], []
    for i, nm in enumerate(NAMES):
        cx, cy = (i % 3) * CELL, (i // 3) * CELL
        cell = sheet.crop((cx, cy, cx + CELL, cy + CELL))
        ax, ay = rim_anchor(cell)
        rgba = key_black(cell)
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        ox, oy = ANCHOR[0] - ax, ANCHOR[1] - ay
        canvas.paste(rgba, (ox, oy))
        f = os.path.join(OUT_DIR, "FX_DuongTang_Khien_%s_v01.png" % nm)
        canvas.save(f)
        outs.append(canvas)
        print("%-5s neo (%d,%d) dịch (%+d,%+d) -> %s" % (nm, ax, ay, ox, oy, os.path.relpath(f, ROOT)))

    t = 320
    sheet_out = Image.new("RGB", (t * 6, t * 2), (30, 27, 58))
    ImageDraw.Draw(sheet_out).rectangle((0, t, t * 6, t * 2), fill=(200, 205, 215))
    for i, im in enumerate(outs):
        small = im.resize((t, t), Image.LANCZOS)
        a = small.split()[3]
        prem = Image.merge("RGB", [ImageChops.multiply(small.getchannel(c), a) for c in "RGB"])
        add = ImageChops.add(Image.new("RGB", (t, t), (30, 27, 58)), prem)
        light = Image.new("RGB", (t, t), (200, 205, 215))
        light.paste(small.convert("RGB"), (0, 0), a)
        for tile, oy in ((add, 0), (light, t)):
            d = ImageDraw.Draw(tile)
            ax, ay = ANCHOR[0] * t // CANVAS, ANCHOR[1] * t // CANVAS
            d.line((ax - 12, ay, ax + 12, ay), fill=(255, 40, 40), width=1)
            d.line((ax, ay - 12, ax, ay + 12), fill=(255, 40, 40), width=1)
            sheet_out.paste(tile, (i * t, oy))
    sheet_out.save(CONTACT)
    print("contact ->", os.path.relpath(CONTACT, ROOT))


if __name__ == "__main__":
    main()
