"""Cắt sheet VFX "Phân Thân Chạy Deadline" (Ngộ Không) thành 9 PNG trong suốt.

Dùng: python3 -I tools/build_phanthan_vfx_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/ngo_khong/source/SRC_FX_PhanThan_Sheet_v01.png

Sheet 3x3 nền xám phẳng (~#BBBBBB) ngăn cách bằng rãnh trắng. Tách nền bằng khoảng cách màu so với nền
xám của ô (nội suy song tuyến từ 4 góc, vì nền hơi ngả sáng/tối), rồi gỡ màu nền khỏi vùng bán trong
(quầng sáng) để quầng không bị ám xám khi chồng lên nền game.

Đầu ra: assets/fx/ngo_khong/phan_than/FX_NgoKhong_PhanThan_<Tên>_v01.png
        exports/REF_FX_PhanThan_Contact_v01.png  (ảnh kiểm tra trên nền caro + nền tối)
"""
import os
import shutil
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FX = os.path.join(ROOT, "assets", "fx", "ngo_khong")
SRC_DIR = os.path.join(FX, "source")
OUT_DIR = os.path.join(FX, "phan_than")
SRC = os.path.join(SRC_DIR, "SRC_FX_PhanThan_Sheet_v01.png")

# Hàng-trái-sang-phải, trên-xuống-dưới. Rãnh trắng: x 0-3, 417-420, 832-836, 1250-1253 (cùng cho y).
NAMES = ["Khoi", "Xoay", "VetTocDo", "ChemTrang", "NoSao", "VongSung", "DongHo", "GiayTo", "GiotMoHoi"]
CELL_X = [(4, 417), (421, 832), (837, 1250)]
CELL_Y = [(4, 417), (421, 833), (837, 1250)]

NOISE_FLOOR = 9.0     # khoảng cách màu nhỏ hơn mức này coi là nền (nhiễu nén webp)
FULL_AT = 62.0        # khoảng cách từ mức này trở lên là đặc hoàn toàn
PAD = 6
INSET = 4
EDGE_FADE = 14.0


def corner_median(im, x0, y0, size=14):
    vals = []
    for y in range(y0, y0 + size):
        for x in range(x0, x0 + size):
            vals.append(im.getpixel((x, y)))
    out = []
    for c in range(3):
        ch = sorted(v[c] for v in vals)
        out.append(ch[len(ch) // 2])
    return out


def matte_cell(cell):
    """cell: ảnh RGB của một ô. Trả ảnh RGBA đã tách nền."""
    w, h = cell.size
    m = 3
    tl = corner_median(cell, m, m)
    tr = corner_median(cell, w - 14 - m, m)
    bl = corner_median(cell, m, h - 14 - m)
    br = corner_median(cell, w - 14 - m, h - 14 - m)
    src = cell.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    for y in range(h):
        v = y / (h - 1)
        for x in range(w):
            u = x / (w - 1)
            bg = [(tl[c] * (1 - u) + tr[c] * u) * (1 - v) + (bl[c] * (1 - u) + br[c] * u) * v for c in range(3)]
            p = src[x, y]
            d = [p[c] - bg[c] for c in range(3)]
            dist = (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]) ** 0.5
            if dist <= NOISE_FLOOR:
                dst[x, y] = (0, 0, 0, 0)
                continue
            a = min(1.0, (dist - NOISE_FLOOR) / (FULL_AT - NOISE_FLOOR))
            if a >= 1.0:
                dst[x, y] = (p[0], p[1], p[2], 255)
                continue
            # P = a*F + (1-a)*B  =>  F = B + (P-B)/a   (giữ hướng màu, kéo ra xa nền)
            f = [max(0, min(255, round(bg[c] + d[c] / a))) for c in range(3)]
            # Một số hình (vòng sáng, vệt tốc độ) bị sheet gốc cắt sát mép ô: cho mờ dần ở mép để không lộ đường cắt thẳng
            k = min(1.0, min(x, w - 1 - x, y, h - 1 - y) / EDGE_FADE)
            dst[x, y] = (f[0], f[1], f[2], round(a * k * 255))
    return out


def trim(img, pad=PAD):
    box = img.getchannel("A").point(lambda v: 255 if v > 10 else 0).getbbox()
    if not box:
        return img
    x0, y0, x1, y1 = box
    x0, y0 = max(0, x0 - pad), max(0, y0 - pad)
    x1, y1 = min(img.width, x1 + pad), min(img.height, y1 + pad)
    return img.crop((x0, y0, x1, y1))


def checker(size, a=(70, 66, 84), b=(92, 88, 108), step=16):
    im = Image.new("RGB", size, a)
    d = ImageDraw.Draw(im)
    for y in range(0, size[1], step):
        for x in range(0, size[0], step):
            if (x // step + y // step) % 2:
                d.rectangle((x, y, x + step - 1, y + step - 1), fill=b)
    return im


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    if os.path.abspath(path) != os.path.abspath(SRC):
        shutil.copyfile(path, SRC)
    sheet = Image.open(SRC).convert("RGB")
    results = []
    i = 0
    for ry in CELL_Y:
        for rx in CELL_X:
            # thụt vào INSET px: mép ô còn lẫn viền trắng của rãnh
            cell = sheet.crop((rx[0] + INSET, ry[0] + INSET, rx[1] - INSET, ry[1] - INSET))
            fx = trim(matte_cell(cell))
            name = "FX_NgoKhong_PhanThan_%s_v01.png" % NAMES[i]
            fx.save(os.path.join(OUT_DIR, name))
            results.append((name, fx))
            print("ok", name, fx.size)
            i += 1

    # Ảnh kiểm tra: mỗi ô 3 lớp (caro tím / nền đường tối), lưới 3x3
    tile = 360
    contact = Image.new("RGB", (tile * 3, tile * 3), (30, 28, 40))
    for n, (name, fx) in enumerate(results):
        bgc = checker((tile, tile))
        k = min((tile - 24) / fx.width, (tile - 24) / fx.height, 1.0)
        f = fx.resize((max(1, round(fx.width * k)), max(1, round(fx.height * k))), Image.LANCZOS)
        bgc.paste(f, ((tile - f.width) // 2, (tile - f.height) // 2), f)
        contact.paste(bgc, ((n % 3) * tile, (n // 3) * tile))
    os.makedirs(os.path.join(ROOT, "exports"), exist_ok=True)
    contact.save(os.path.join(ROOT, "exports", "REF_FX_PhanThan_Contact_v01.png"))


main()
