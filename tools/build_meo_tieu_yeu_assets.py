"""Tách nền concept "Mèo Tiểu Yêu" (quái thường - mèo nhân viên văn phòng kiệt sức, kính phi công + thẻ nhân viên) thành sprite trong suốt.

Dùng: python3 -I tools/build_meo_tieu_yeu_assets.py [đường_dẫn_ảnh_gốc]
  Không truyền đường dẫn => dùng assets/enemies/meo_tieu_yeu/source/SRC_MeoTieuYeu_Concept_v01.png
  (truyền đường dẫn khác - png/webp đều được - thì ảnh được đọc rồi lưu PNG đè vào chỗ đó trước khi xử lý)

Ảnh gốc: 1024x1536, nền xám phẳng (~#CFCFCF), viền nhân vật nâu đậm. Cách tách:
  1. Flood-fill từ 4 mép ảnh qua các điểm gần màu nền => vùng "nền ngoài" (kẽ giữa tay-thân, giữa hai chân cũng
     được lấp vì thông ra mép; bụng áo/lông xám của mèo không bị ăn vì có viền nâu bao quanh).
  2. Chỉ ở dải 3px sát vùng nền ngoài mới ước lượng alpha theo khoảng cách màu so với nền + gỡ màu nền khỏi
     pixel bán trong, để viền không bị quầng xám khi đặt lên nền game.
  3. Cắt sát, chừa lề.

Đầu ra (assets/enemies/meo_tieu_yeu/):
  CHAR_MeoTieuYeu_Idle_v01.png      bản master, nguyên độ phân giải
  CHAR_MeoTieuYeu_IdleGame_v01.png  bản dùng trong game (cao 480px, đã lọc LANCZOS)
  exports/REF_MeoTieuYeu_Matte_v01.png  ảnh kiểm tra trên nền caro + nền sáng + nền đường tối
"""
import os
import sys
from collections import deque

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "enemies", "meo_tieu_yeu")
SRC_DIR = os.path.join(OUT_DIR, "source")
SRC = os.path.join(SRC_DIR, "SRC_MeoTieuYeu_Concept_v01.png")

BG_TOL = 26.0         # khoảng cách màu <= mức này (so với nền) mới được flood-fill lan qua
BAND = 3              # bề rộng dải bán trong sát nền ngoài (px)
NOISE_FLOOR = 10.0
FULL_AT = 70.0
PAD = 8
GAME_HEIGHT = 480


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


def outside_mask(im, bg):
    """Trả bytearray w*h: 1 = nền ngoài (nối với mép ảnh qua các pixel gần màu nền)."""
    w, h = im.size
    px = im.load()
    mask = bytearray(w * h)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            q.append((x, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if mask[i] or dist(px[x, y], bg) > BG_TOL:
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
    """Giãn vùng mask r px (hình vuông, tách 2 lượt ngang/dọc)."""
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


def trim(img, pad=PAD):
    box = img.getchannel("A").point(lambda v: 255 if v > 10 else 0).getbbox()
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
    if os.path.abspath(path) != os.path.abspath(SRC):
        Image.open(path).convert("RGB").save(SRC)
    im = Image.open(SRC).convert("RGB")

    master = trim(matte(im))
    master.save(os.path.join(OUT_DIR, "CHAR_MeoTieuYeu_Idle_v01.png"))
    print("ok master", master.size)

    k = GAME_HEIGHT / master.height
    game = master.resize((round(master.width * k), GAME_HEIGHT), Image.LANCZOS)
    game.save(os.path.join(OUT_DIR, "CHAR_MeoTieuYeu_IdleGame_v01.png"))
    print("ok game", game.size)

    # Ảnh kiểm tra: caro tím | nền sáng | nền đường tối
    tile_h = 700
    s = tile_h / master.height
    m = master.resize((round(master.width * s), tile_h), Image.LANCZOS)
    tw = m.width + 40
    sheet = Image.new("RGB", (tw * 3, tile_h + 40))
    for n, bgc in enumerate((checker((tw, tile_h + 40)), Image.new("RGB", (tw, tile_h + 40), (236, 228, 205)),
                             Image.new("RGB", (tw, tile_h + 40), (58, 52, 70)))):
        bgc.paste(m, (20, 20), m)
        sheet.paste(bgc, (n * tw, 0))
    os.makedirs(os.path.join(ROOT, "exports"), exist_ok=True)
    sheet.save(os.path.join(ROOT, "exports", "REF_MeoTieuYeu_Matte_v01.png"))


main()
