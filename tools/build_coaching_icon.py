"""Tạo icon ô kỹ năng "Buổi Coaching Thức Tỉnh": UI_Skill_Coaching_v02.png (256x256, hình tròn như UI_Skill_PhanThan_v01).

Nguồn: tranh Đường Tăng giơ tablet hoa sen (SRC_Icon_Coaching_v01.png, 1254x1254). Cắt vùng quanh đầu + tablet + thân trên,
cắt tròn, thêm viền vàng mảnh. Chỉnh CROP_* nếu muốn dịch/zoom khung.
Dùng: python3 -I tools/build_coaching_icon.py
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "ui", "main", "icons", "source", "SRC_Icon_Coaching_v01.png")
OUT = os.path.join(ROOT, "assets", "ui", "main", "icons", "UI_Skill_Coaching_v02.png")
S = 256
# khung cắt vuông trên ảnh nguồn: tâm (cx, cy), cạnh `side`
CROP_CX, CROP_CY, CROP_SIDE = 610, 560, 940


def main():
    src = Image.open(SRC).convert("RGB")
    x0 = CROP_CX - CROP_SIDE // 2
    y0 = CROP_CY - CROP_SIDE // 2
    art = src.crop((x0, y0, x0 + CROP_SIDE, y0 + CROP_SIDE)).resize((S, S), Image.LANCZOS)

    k = 4
    mask = Image.new("L", (S * k, S * k), 0)
    ImageDraw.Draw(mask).ellipse((2 * k, 2 * k, S * k - 2 * k - 1, S * k - 2 * k - 1), fill=255)
    mask = mask.resize((S, S), Image.LANCZOS)
    out = art.convert("RGBA")
    out.putalpha(mask)

    ring = Image.new("RGBA", (S * k, S * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(ring)
    d.ellipse((2 * k, 2 * k, S * k - 2 * k - 1, S * k - 2 * k - 1), outline=(255, 214, 110, 255), width=9 * k // 2)
    d.ellipse((7 * k, 7 * k, S * k - 7 * k - 1, S * k - 7 * k - 1), outline=(120, 50, 10, 110), width=3 * k // 2)
    out.alpha_composite(ring.resize((S, S), Image.LANCZOS))
    out.save(OUT)
    print("->", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
