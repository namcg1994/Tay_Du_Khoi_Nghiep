"""Cắt sheet 4 POSE của Đường Tăng (skill "Buổi Coaching Thức Tỉnh") thành 4 PNG trong suốt.

Dùng: python3 -I tools/build_coaching_pose_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/duong_tang/source/SRC_Pose_Coaching_Sheet_v01.png

Sheet 2000x667 nền xám phẳng (~194), 4 pose theo thứ tự: 1 Anticipation (Lun) · 2 Cast (Vuon) · 3 Peak (Dinh) · 4 Recovery (Ha).
Tách nền: tô loang từ viền qua các điểm ảnh xám (ít bão hoà, sáng 175..210). Viền nhân vật màu nâu sẫm bao kín nên không loang vào trong
(giữ nguyên phích nước bạc, đồng hồ, kính...). Mảnh rời nhỏ (tia sáng "+" cạnh tablet pose 2) bị bỏ vì VFX tự có tia lửa riêng.

Mỗi pose được dịch sao cho TÂM GIỮA HAI BÀN CHÂN rơi đúng ANCHOR trong canvas 704x704 => đổi pose không bị nhảy chân.
In ra vị trí tâm tablet (tính từ ANCHOR, px ảnh) để dán vào POSE_TABLET trong coaching_vfx.gd.

Đầu ra: assets/characters/duong_tang/coaching/CHAR_DuongTang_Coaching_<Tên>_v01.png
        exports/REF_DuongTang_CoachingPoses_Contact_v01.png (kiểm tra trên nền tối + sáng, vạch đỏ = neo chân, chấm xanh = tâm tablet)
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "fx", "duong_tang", "source", "SRC_Pose_Coaching_Sheet_v01.png")
OUT_DIR = os.path.join(ROOT, "assets", "characters", "duong_tang", "coaching")
CONTACT = os.path.join(ROOT, "exports", "REF_DuongTang_CoachingPoses_Contact_v01.png")

NAMES = ["Lun", "Vuon", "Dinh", "Ha"]
# vùng cắt theo x trên sheet (mỗi pose một dải; pose 2 có tia "+" sát pose 3 nên ranh giới đặt sau tia)
COLS = [(0, 450), (450, 990), (990, 1550), (1550, 2000)]
# tâm tablet ước lượng trên sheet (x, y) để tính lệch so với chân
TABLET = [(270, 410), (850, 262), (1108, 132), (1700, 392)]
CANVAS = 704
ANCHOR = (352, 660)
BG_LUM = (178, 212)
BG_SAT = 10
HOLE_SAT = 5
HOLE_LUM = (186, 202)
HOLE_MIN_AREA = 120
MIN_PART = 0.02          # mảnh rời nhỏ hơn 2% mảnh lớn nhất bị bỏ


def bg_candidates(img):
    """Mặt nạ 255 = điểm ảnh 'giống nền xám'."""
    r, g, b = img.split()
    sat = ImageChops.subtract(ImageChops.lighter(ImageChops.lighter(r, g), b), ImageChops.darker(ImageChops.darker(r, g), b))
    lum = img.convert("L")
    m = ImageChops.multiply(sat.point(lambda v: 255 if v <= BG_SAT else 0), lum.point(lambda v: 255 if BG_LUM[0] <= v <= BG_LUM[1] else 0))
    return m


def enclosed_holes(img, bg):
    """Lỗ nền xám bị viền nhân vật bao kín (giữa khăn và tai, giữa tay và thân...): các mảng ĐÚNG màu nền (xám rất thuần, sáng 186..202) đủ lớn."""
    r, g, b = img.split()
    sat = ImageChops.subtract(ImageChops.lighter(ImageChops.lighter(r, g), b), ImageChops.darker(ImageChops.darker(r, g), b))
    lum = img.convert("L")
    tight = ImageChops.multiply(sat.point(lambda v: 255 if v <= HOLE_SAT else 0), lum.point(lambda v: 255 if HOLE_LUM[0] <= v <= HOLE_LUM[1] else 0))
    tight = ImageChops.multiply(tight, ImageChops.invert(bg))
    w, h = tight.size
    px = tight.load()
    seen = bytearray(w * h)
    out = Image.new("L", (w, h), 0)
    op = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y] and not seen[y * w + x]:
                stack = [(x, y)]
                seen[y * w + x] = 1
                pts = []
                while stack:
                    cx, cy = stack.pop()
                    pts.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and px[nx, ny] and not seen[ny * w + nx]:
                            seen[ny * w + nx] = 1
                            stack.append((nx, ny))
                if len(pts) >= HOLE_MIN_AREA:
                    for qx, qy in pts:
                        op[qx, qy] = 255
    return out.filter(ImageFilter.MaxFilter(3))


def cut_background(img):
    cand = bg_candidates(img)
    w, h = img.size
    for p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1), (450, 0), (990, 0), (1550, 0)]:
        if cand.getpixel(p) == 255:
            ImageDraw.floodfill(cand, p, 128)
    bg = cand.point(lambda v: 255 if v == 128 else 0)
    bg = ImageChops.lighter(bg, enclosed_holes(img, bg))
    fg = ImageChops.invert(bg)
    fg = fg.filter(ImageFilter.MinFilter(3))                 # bỏ 1 px viền pha xám
    alpha = fg.filter(ImageFilter.GaussianBlur(0.7)).point(lambda v: 0 if v < 40 else min(255, int(v * 1.25)))
    out = img.convert("RGBA")
    out.putalpha(alpha)
    return out


def drop_specks(rgba):
    """Bỏ mảnh rời nhỏ (tia sáng) bằng cách loang trên mặt nạ alpha > 0."""
    a = rgba.getchannel("A").point(lambda v: 255 if v > 20 else 0)
    w, h = a.size
    px = a.load()
    seen = bytearray(w * h)
    comps = []
    for y in range(h):
        for x in range(w):
            if px[x, y] and not seen[y * w + x]:
                stack = [(x, y)]
                seen[y * w + x] = 1
                pts = []
                while stack:
                    cx, cy = stack.pop()
                    pts.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and px[nx, ny] and not seen[ny * w + nx]:
                            seen[ny * w + nx] = 1
                            stack.append((nx, ny))
                comps.append(pts)
    if not comps:
        return rgba, 0
    big = max(len(c) for c in comps)
    keep = Image.new("L", (w, h), 0)
    kp = keep.load()
    dropped = 0
    for c in comps:
        if len(c) >= big * MIN_PART:
            for x, y in c:
                kp[x, y] = 255
        else:
            dropped += 1
    keep = keep.filter(ImageFilter.MaxFilter(5))             # giữ luôn viền mềm quanh mảnh được giữ
    out = rgba.copy()
    out.putalpha(ImageChops.multiply(rgba.getchannel("A"), keep))
    return out, dropped


def feet_anchor(rgba):
    """(tâm x hai bàn chân, y đáy): lấy 28 hàng dưới cùng của hình."""
    a = rgba.getchannel("A")
    x0, y0, x1, y1 = a.point(lambda v: 255 if v > 40 else 0).getbbox()
    band = a.crop((0, y1 - 28, a.width, y1)).point(lambda v: 255 if v > 40 else 0).getbbox()
    return (band[0] + band[2]) / 2.0, y1


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    sheet = Image.open(path).convert("RGB")
    assert sheet.size == (2000, 667), "sheet phải là 2000x667, nhận %s" % (sheet.size,)
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONTACT), exist_ok=True)
    full = cut_background(sheet)
    outs, tablets = [], []
    for nm, (c0, c1), tab in zip(NAMES, COLS, TABLET):
        strip = Image.new("RGBA", full.size, (0, 0, 0, 0))
        strip.paste(full.crop((c0, 0, c1, full.height)), (c0, 0))
        strip, dropped = drop_specks(strip)
        fx, fy = feet_anchor(strip)
        ox, oy = round(ANCHOR[0] - fx), round(ANCHOR[1] - fy)
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        canvas.paste(strip, (ox, oy))
        assert canvas.getchannel("A").getbbox()[0] > 0 and canvas.getchannel("A").getbbox()[2] < CANVAS, "pose %s tràn canvas ngang" % nm
        f = os.path.join(OUT_DIR, "CHAR_DuongTang_Coaching_%s_v01.png" % nm)
        canvas.save(f)
        outs.append(canvas)
        tp = (tab[0] + ox - ANCHOR[0], tab[1] + oy - ANCHOR[1])
        tablets.append(tp)
        bb = canvas.getchannel("A").getbbox()
        print("%-5s chân (%.0f,%d) dịch (%+d,%+d) bbox %s bỏ %d mảnh; tablet so với neo %s -> %s" % (
            nm, fx, fy, ox, oy, bb, dropped, tp, os.path.relpath(f, ROOT)))
    print("POSE_TABLET =", tablets)

    t = 352
    sheet_out = Image.new("RGB", (t * 4, t * 2), (30, 27, 58))
    ImageDraw.Draw(sheet_out).rectangle((0, t, t * 4, t * 2), fill=(200, 205, 215))
    for i, im in enumerate(outs):
        small = im.resize((t, t), Image.LANCZOS)
        a = small.getchannel("A")
        for oy, bg in ((0, (30, 27, 58)), (t, (200, 205, 215))):
            tile = Image.new("RGB", (t, t), bg)
            tile.paste(small.convert("RGB"), (0, 0), a)
            d = ImageDraw.Draw(tile)
            ax, ay = ANCHOR[0] * t // CANVAS, ANCHOR[1] * t // CANVAS
            d.line((ax - 14, ay, ax + 14, ay), fill=(255, 40, 40), width=1)
            d.line((ax, ay - 14, ax, ay + 14), fill=(255, 40, 40), width=1)
            tx, ty = (ANCHOR[0] + tablets[i][0]) * t // CANVAS, (ANCHOR[1] + tablets[i][1]) * t // CANVAS
            d.ellipse((tx - 4, ty - 4, tx + 4, ty + 4), outline=(40, 220, 255), width=2)
            sheet_out.paste(tile, (i * t, oy))
    sheet_out.save(CONTACT)
    print("contact ->", os.path.relpath(CONTACT, ROOT))


if __name__ == "__main__":
    main()
