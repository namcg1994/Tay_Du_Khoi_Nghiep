"""Cắt sheet 4 KEY POSE của Bát Giới (skill "Nghỉ Trưa Nạp Năng Lượng") thành 4 PNG trong suốt.

Dùng: python3 -I tools/build_nghitrua_pose_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/bat_gioi/source/SRC_Pose_NghiTrua_Sheet_v01.png

Sheet 2000x667 nền xám phẳng (~209), 4 pose theo thứ tự: 1 Anticipation (Rut: rút đùi gà, giơ trước mặt) · 2 Eat (An: cắn một miếng to) ·
3 Satisfied (No: vỗ bụng, ợ hơi) · 4 Share (Chia: giơ đùi gà cao, xoè tay chia sẻ cho đồng đội).
Tái dùng bộ tách nền của build_coaching_pose_assets.py (tô loang từ viền qua điểm ảnh xám, viền nâu bao kín nên không loang vào trong).
Mảnh rời nhỏ (tia sáng "+", giọt mỡ) bị bỏ vì VFX tự có hạt vụn/tia riêng; cụm khói ợ hơi lớn hơn ngưỡng nên được giữ.

Mỗi pose dịch sao cho TÂM GIỮA HAI BÀN CHÂN rơi đúng ANCHOR trong canvas 704x704 => đổi pose không bị nhảy chân.
In ra vị trí đùi gà (tính từ ANCHOR, px ảnh) và miệng để dán vào POSE_DRUM / POSE_MOUTH trong nghi_trua_vfx.gd.

Đầu ra: assets/characters/bat_gioi/nghi_trua/CHAR_BatGioi_NghiTrua_<Tên>_v01.png
        exports/REF_BatGioi_NghiTruaPoses_Contact_v01.png (nền tối + sáng; vạch đỏ = neo chân, vòng xanh = đùi gà, chấm vàng = miệng)
"""
import importlib.util
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "fx", "bat_gioi", "source", "SRC_Pose_NghiTrua_Sheet_v01.png")
OUT_DIR = os.path.join(ROOT, "assets", "characters", "bat_gioi", "nghi_trua")
CONTACT = os.path.join(ROOT, "exports", "REF_BatGioi_NghiTruaPoses_Contact_v01.png")

NAMES = ["Rut", "An", "No", "Chia"]
# vùng cắt theo x trên sheet (ranh giới đặt ở khe trống giữa các pose)
COLS = [(0, 470), (470, 940), (940, 1432), (1432, 2000)]
# (tâm đùi gà, miệng) ước lượng trên sheet (x, y)
DRUM = [(370, 190), (800, 255), (1040, 370), (1895, 95)]
MOUTH = [(250, 195), (775, 235), (1330, 135), (1650, 195)]
CANVAS = 704
ANCHOR = (352, 660)


def load_helpers():
    p = os.path.join(ROOT, "tools", "build_coaching_pose_assets.py")
    spec = importlib.util.spec_from_file_location("coach_pose", p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    m.BG_LUM = (178, 218)      # nền sheet này sáng hơn một chút (~209)
    m.HOLE_LUM = (190, 218)
    return m


def main():
    h = load_helpers()
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    sheet = Image.open(path).convert("RGB")
    assert sheet.size == (2000, 667), "sheet phải là 2000x667, nhận %s" % (sheet.size,)
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONTACT), exist_ok=True)
    full = h.cut_background(sheet)
    outs, drums, mouths = [], [], []
    for nm, (c0, c1), dr, mo in zip(NAMES, COLS, DRUM, MOUTH):
        strip = Image.new("RGBA", full.size, (0, 0, 0, 0))
        strip.paste(full.crop((c0, 0, c1, full.height)), (c0, 0))
        strip, dropped = h.drop_specks(strip)
        fx, fy = h.feet_anchor(strip)
        ox, oy = round(ANCHOR[0] - fx), round(ANCHOR[1] - fy)
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        canvas.paste(strip, (ox, oy))
        bb = canvas.getchannel("A").getbbox()
        assert bb[0] > 0 and bb[2] < CANVAS and bb[1] > 0, "pose %s tràn canvas: %s" % (nm, bb)
        f = os.path.join(OUT_DIR, "CHAR_BatGioi_NghiTrua_%s_v01.png" % nm)
        canvas.save(f)
        outs.append(canvas)
        drums.append((dr[0] + ox - ANCHOR[0], dr[1] + oy - ANCHOR[1]))
        mouths.append((mo[0] + ox - ANCHOR[0], mo[1] + oy - ANCHOR[1]))
        print("%-5s chân (%.0f,%d) dịch (%+d,%+d) bbox %s bỏ %d mảnh -> %s" % (nm, fx, fy, ox, oy, bb, dropped, os.path.relpath(f, ROOT)))
    print("POSE_DRUM =", drums)
    print("POSE_MOUTH =", mouths)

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
            tx, ty = (ANCHOR[0] + drums[i][0]) * t // CANVAS, (ANCHOR[1] + drums[i][1]) * t // CANVAS
            d.ellipse((tx - 5, ty - 5, tx + 5, ty + 5), outline=(40, 220, 255), width=2)
            mx, my = (ANCHOR[0] + mouths[i][0]) * t // CANVAS, (ANCHOR[1] + mouths[i][1]) * t // CANVAS
            d.ellipse((mx - 3, my - 3, mx + 3, my + 3), fill=(255, 220, 40))
            sheet_out.paste(tile, (i * t, oy))
    sheet_out.save(CONTACT)
    print("contact ->", os.path.relpath(CONTACT, ROOT))


if __name__ == "__main__":
    main()
