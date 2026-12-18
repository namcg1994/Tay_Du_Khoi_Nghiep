"""Cắt sheet VFX "Buff phòng thủ" (quả cầu khiên tổ ong vàng) thành 6 PNG trong suốt dùng chung cho mọi đồng đội.

Dùng: python3 -I tools/build_buffdef_vfx_assets.py [đường_dẫn_sheet]
  Không truyền đường dẫn => dùng assets/fx/common/buff_def/source/SRC_FX_BuffDef_Sheet_v01.png

Sheet 1536x1024 = lưới 3x2 (ô 512x512), nền ĐEN thuần => dùng key_black (alpha = kênh sáng nhất) của build_coaching_vfx_assets.py,
vẽ blend CỘNG. 6 khung theo thứ tự (đọc trái->phải, trên->dưới): 1 vòng đất + tia sáng bốc lên · 2 nửa quả cầu hiện · 3 quả cầu đầy + huy hiệu khiên ·
4 bật lấp lánh + vòng xoay quanh cầu · 5 cầu rung nhẹ (đỡ đòn) + vệt rung · 6 cầu ổn định.
Mọi khung neo cùng một điểm = TÂM VÒNG ĐẤT (elip sáng dưới đáy quả cầu) => đặt dưới chân đồng đội, các khung xếp chồng không nhảy.
Tâm vòng = giữa bề ngang dải sáng 46 px thấp nhất (đáy vòng elip), cao hơn đáy RING_RISE px.
Đầu ra: assets/fx/common/buff_def/FX_BuffDef_F<1..6>_v01.png (640x640)
        exports/REF_FX_BuffDef_Contact_v01.png (nền tối cộng + nền sáng blend thường; chấm đỏ = neo)
"""
import importlib.util
import os
import sys

from PIL import Image, ImageChops, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "fx", "common", "buff_def", "source", "SRC_FX_BuffDef_Sheet_v01.png")
OUT_DIR = os.path.join(ROOT, "assets", "fx", "common", "buff_def")
CONTACT = os.path.join(ROOT, "exports", "REF_FX_BuffDef_Contact_v01.png")

COUNT = 6
CELL = 512
CANVAS = 640
ANCHOR = (320, 500)
RING_BAND = 46
RING_RISE = 14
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


def main():
    h = load_helpers()
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    sheet = Image.open(path).convert("RGB")
    assert sheet.size == (1536, 1024), "sheet phải là 1536x1024, nhận %s" % (sheet.size,)
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(CONTACT), exist_ok=True)
    outs = []
    for i in range(COUNT):
        cx, cy = (i % 3) * CELL, (i // 3) * CELL
        cell = sheet.crop((cx, cy, cx + CELL, cy + CELL))
        rgba = h.key_black(cell)
        px, py = ring_point(rgba)
        ox, oy = ANCHOR[0] - px, ANCHOR[1] - py
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        canvas.paste(rgba, (ox, oy))
        bb = canvas.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
        assert bb[0] >= 0 and bb[1] >= 0 and bb[2] <= CANVAS and bb[3] <= CANVAS, bb
        f = os.path.join(OUT_DIR, "FX_BuffDef_F%d_v01.png" % (i + 1))
        canvas.save(f)
        outs.append(canvas)
        print("F%d neo ô (%d,%d) dịch (%+d,%+d) bbox %s -> %s" % (i + 1, px, py, ox, oy, bb, os.path.relpath(f, ROOT)))

    t = 320
    out = Image.new("RGB", (t * COUNT, t * 2), (30, 27, 58))
    ImageDraw.Draw(out).rectangle((0, t, t * COUNT, t * 2), fill=(200, 205, 215))
    d = ImageDraw.Draw(out)
    for i, im in enumerate(outs):
        small = im.resize((t, t), Image.LANCZOS)
        a = small.getchannel("A")
        dark = Image.new("RGB", (t, t), (30, 27, 58))
        premult = Image.merge("RGB", [ImageChops.multiply(small.getchannel(c), a) for c in "RGB"])
        out.paste(ImageChops.add(dark, premult), (i * t, 0))
        light = Image.new("RGB", (t, t), (200, 205, 215))
        light.paste(small.convert("RGB"), (0, 0), a)
        out.paste(light, (i * t, t))
        ax, ay = ANCHOR[0] * t // CANVAS, ANCHOR[1] * t // CANVAS
        for oy in (0, t):
            d.ellipse((i * t + ax - 4, oy + ay - 4, i * t + ax + 4, oy + ay + 4), fill=(255, 40, 40))
    out.save(CONTACT)
    print("contact ->", os.path.relpath(CONTACT, ROOT))


if __name__ == "__main__":
    main()
