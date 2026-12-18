"""Cắt sheet VFX "Buổi Coaching Thức Tỉnh" (Đường Tăng) thành 6 PNG trong suốt.

Dùng: python3 -I tools/build_coaching_vfx_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/duong_tang/source/SRC_FX_Coaching_Sheet_v01.png

Sheet 1536x1024 = lưới 3x2 (ô 512x512) nền ĐEN thuần, toàn hiệu ứng phát sáng. Vì nền đen nên alpha = kênh sáng nhất
(giống "luminance key"), màu = màu gốc chia cho alpha. Như vậy:
  - vẽ blend CỘNG (BLEND_MODE_ADD) cho ra đúng ảnh gốc (src.rgb * src.a + nền = ảnh gốc + nền),
  - vẽ blend thường vẫn không có hộp đen.
Mỗi khung được dịch sao cho "lõi sen" (điểm sáng nhất sau khi làm mờ) rơi đúng điểm neo (ANCHOR) trong canvas 640x640,
nên đổi khung không bị nhảy; code Godot chỉ cần đặt neo tại chân Đường Tăng / giữa đội hình.

Đầu ra: assets/fx/duong_tang/coaching/FX_DuongTang_Coaching_<Tên>_v01.png
        exports/REF_FX_Coaching_Contact_v01.png  (ảnh kiểm tra trên nền tối + nền sáng)
Thứ tự khung: Sao (1), Hien (2), Lon (3), Rực (4 = Ruc), Vong (5), Tan (6).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "fx", "duong_tang", "source", "SRC_FX_Coaching_Sheet_v01.png")
OUT_DIR = os.path.join(ROOT, "assets", "fx", "duong_tang", "coaching")
CONTACT = os.path.join(ROOT, "exports", "REF_FX_Coaching_Contact_v01.png")

NAMES = ["Sao", "Hien", "Lon", "Ruc", "Vong", "Tan"]
CELL = 512
CANVAS = 640
ANCHOR = (320, 400)        # điểm neo (lõi sen) trong canvas đầu ra
NOISE_FLOOR = 6            # nhiễu nén webp trên nền đen
SPARKLE_BOX = (150, 160, 380, 380)   # vùng chứa ngôi sao ở ô 1 (toạ độ trong ô)


def key_black(cell):
    """RGB nền đen -> RGBA: alpha = max kênh, màu = màu/alpha."""
    w, h = cell.size
    src = cell.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = src[x, y]
            r = max(0, r - NOISE_FLOOR)
            g = max(0, g - NOISE_FLOOR)
            b = max(0, b - NOISE_FLOOR)
            m = max(r, g, b)
            if m == 0:
                dst[x, y] = (0, 0, 0, 0)
                continue
            k = 255.0 / m
            dst[x, y] = (min(255, round(r * k)), min(255, round(g * k)), min(255, round(b * k)),
                         min(255, round(m * 255.0 / (255 - NOISE_FLOOR))))
    return out


def core_point(cell, box=None):
    """Điểm sáng nhất sau khi làm mờ mạnh (lõi sen / tâm ngôi sao)."""
    g = cell.convert("L")
    if box:
        mask = Image.new("L", g.size, 0)
        mask.paste(g.crop(box), box[:2])
        g = mask
    g = g.filter(ImageFilter.GaussianBlur(14))
    px = g.load()
    best = (0, 0, -1)
    for y in range(0, g.size[1], 2):
        for x in range(0, g.size[0], 2):
            if px[x, y] > best[2]:
                best = (x, y, px[x, y])
    return best[0], best[1]


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    sheet = Image.open(path).convert("RGB")
    assert sheet.size == (1536, 1024), "sheet phải là 1536x1024, nhận %s" % (sheet.size,)
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONTACT), exist_ok=True)
    outs = []
    for i, nm in enumerate(NAMES):
        cx, cy = (i % 3) * CELL, (i // 3) * CELL
        cell = sheet.crop((cx, cy, cx + CELL, cy + CELL))
        px, py = core_point(cell, SPARKLE_BOX if i == 0 else None)
        rgba = key_black(cell)
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        ox, oy = ANCHOR[0] - px, ANCHOR[1] - py
        canvas.alpha_composite(rgba, (ox, oy)) if ox >= 0 and oy >= 0 and ox + CELL <= CANVAS and oy + CELL <= CANVAS \
            else canvas.paste(rgba, (ox, oy))
        f = os.path.join(OUT_DIR, "FX_DuongTang_Coaching_%s_v01.png" % nm)
        canvas.save(f)
        outs.append(canvas)
        print("%-5s lõi (%d,%d) dịch (%+d,%+d) -> %s" % (nm, px, py, ox, oy, os.path.relpath(f, ROOT)))

    # ảnh kiểm tra: hàng trên nền tối (cộng), hàng dưới nền sáng (blend thường)
    t = 320
    sheet_out = Image.new("RGB", (t * 6, t * 2), (30, 27, 58))
    d = ImageDraw.Draw(sheet_out)
    d.rectangle((0, t, t * 6, t * 2), fill=(200, 205, 215))
    for i, im in enumerate(outs):
        small = im.resize((t, t), Image.LANCZOS)
        dark = Image.new("RGB", (t, t), (30, 27, 58))
        add = Image.new("RGB", (t, t))
        a = small.split()[3]
        sr, sg, sb = (small.getchannel(c) for c in "RGB")
        from PIL import ImageChops
        premult = Image.merge("RGB", [ImageChops.multiply(ch, a) for ch in (sr, sg, sb)])
        add = ImageChops.add(dark, premult)
        sheet_out.paste(add, (i * t, 0))
        light = Image.new("RGB", (t, t), (200, 205, 215))
        light.paste(small.convert("RGB"), (0, 0), a)
        sheet_out.paste(light, (i * t, t))
    sheet_out.save(CONTACT)
    print("contact ->", os.path.relpath(CONTACT, ROOT))


if __name__ == "__main__":
    main()
