"""Cắt sheet VFX "Nghỉ Trưa Nạp Năng Lượng" (Bát Giới) thành 6 PNG trong suốt.

Dùng: python3 -I tools/build_nghitrua_vfx_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/bat_gioi/source/SRC_FX_NghiTrua_Sheet_v01.png

Sheet 1536x1024 = lưới 3x2 (ô 512x512), nền ĐEN thuần, hiệu ứng phát sáng => dùng lại key_black (alpha = kênh sáng nhất)
của tools/build_coaching_vfx_assets.py; vẽ blend CỘNG cho ra đúng ảnh gốc, blend thường không có hộp đen.
6 khung theo thứ tự: Mui (1: khói "?" thơm + 2 đùi gà, vòng nhỏ dưới đất) · Xoay (2: xoáy ánh sáng + tim + đùi gà) ·
Bung (3: quả cầu sáng + vòng + tim) · No (4: nổ sao + khói xoáy, KHUNG ÁP BUFF) · Vong (5: vòng elip rỗng, bao cả đội) · Tan (6: mờ dần).
Neo từng khung (canvas 640x640):
  Mui/Xoay/Bung: tâm vòng sáng dưới đất => đặt dưới chân Bát Giới. Tìm bằng hàng pixel sáng thấp nhất của ô (vòng elip đáy).
  No: điểm sáng nhất (tâm nổ).  Vong/Tan: tâm hộp bao nội dung (elip rỗng) => đặt giữa đội hình.
Đầu ra: assets/fx/bat_gioi/nghi_trua/FX_BatGioi_NghiTrua_<Tên>_v01.png
        exports/REF_FX_NghiTrua_Contact_v01.png (nền tối cộng + nền sáng blend thường; chấm đỏ = neo)
"""
import importlib.util
import os
import sys

from PIL import Image, ImageChops, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "fx", "bat_gioi", "source", "SRC_FX_NghiTrua_Sheet_v01.png")
OUT_DIR = os.path.join(ROOT, "assets", "fx", "bat_gioi", "nghi_trua")
CONTACT = os.path.join(ROOT, "exports", "REF_FX_NghiTrua_Contact_v01.png")

NAMES = ["Mui", "Xoay", "Bung", "No", "Vong", "Tan"]
MODES = ["ring", "ring", "ring", "core", "bbox", "bbox"]
CELL = 512
CANVAS = 640
ANCHORS = {"ring": (320, 500), "core": (320, 320), "bbox": (320, 320)}
RING_BAND = 46        # px tính từ hàng sáng thấp nhất lên: vùng chứa vòng elip đáy
RING_RISE = 20        # tâm vòng cao hơn mép đáy bấy nhiêu px
ALPHA_THR = 70


def load_helpers():
    p = os.path.join(ROOT, "tools", "build_coaching_vfx_assets.py")
    spec = importlib.util.spec_from_file_location("coach_fx", p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def ring_point(rgba):
    a = rgba.getchannel("A").point(lambda v: 255 if v > ALPHA_THR else 0)
    bb = a.getbbox()
    bottom = bb[3]
    band = a.crop((0, bottom - RING_BAND, a.width, bottom)).getbbox()
    return (band[0] + band[2]) // 2, bottom - RING_RISE


def bbox_center(rgba):
    a = rgba.getchannel("A").point(lambda v: 255 if v > ALPHA_THR else 0)
    bb = a.getbbox()
    return (bb[0] + bb[2]) // 2, (bb[1] + bb[3]) // 2


def main():
    h = load_helpers()
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    sheet = Image.open(path).convert("RGB")
    assert sheet.size == (1536, 1024), "sheet phải là 1536x1024, nhận %s" % (sheet.size,)
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONTACT), exist_ok=True)
    outs, anchors = [], []
    for i, (nm, mode) in enumerate(zip(NAMES, MODES)):
        cx, cy = (i % 3) * CELL, (i // 3) * CELL
        cell = sheet.crop((cx, cy, cx + CELL, cy + CELL))
        rgba = h.key_black(cell)
        if mode == "ring":
            px, py = ring_point(rgba)
        elif mode == "core":
            px, py = h.core_point(cell)
        else:
            px, py = bbox_center(rgba)
        anc = ANCHORS[mode]
        ox, oy = anc[0] - px, anc[1] - py
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        canvas.paste(rgba, (ox, oy))
        bb = canvas.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
        assert bb[0] >= 0 and bb[1] >= 0 and bb[2] <= CANVAS and bb[3] <= CANVAS
        f = os.path.join(OUT_DIR, "FX_BatGioi_NghiTrua_%s_v01.png" % nm)
        canvas.save(f)
        outs.append(canvas)
        anchors.append(anc)
        print("%-5s %-4s neo ô (%d,%d) dịch (%+d,%+d) bbox %s -> %s" % (nm, mode, px, py, ox, oy, bb, os.path.relpath(f, ROOT)))

    t = 320
    out = Image.new("RGB", (t * 6, t * 2), (30, 27, 58))
    ImageDraw.Draw(out).rectangle((0, t, t * 6, t * 2), fill=(200, 205, 215))
    for i, im in enumerate(outs):
        small = im.resize((t, t), Image.LANCZOS)
        a = small.getchannel("A")
        dark = Image.new("RGB", (t, t), (30, 27, 58))
        premult = Image.merge("RGB", [ImageChops.multiply(small.getchannel(c), a) for c in "RGB"])
        out.paste(ImageChops.add(dark, premult), (i * t, 0))
        light = Image.new("RGB", (t, t), (200, 205, 215))
        light.paste(small.convert("RGB"), (0, 0), a)
        out.paste(light, (i * t, t))
        d = ImageDraw.Draw(out)
        ax, ay = anchors[i][0] * t // CANVAS, anchors[i][1] * t // CANVAS
        for oy in (0, t):
            d.ellipse((i * t + ax - 4, oy + ay - 4, i * t + ax + 4, oy + ay + 4), fill=(255, 40, 40))
    out.save(CONTACT)
    print("contact ->", os.path.relpath(CONTACT, ROOT))


if __name__ == "__main__":
    main()
