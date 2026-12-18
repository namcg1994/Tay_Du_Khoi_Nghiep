"""Tạo icon ô kỹ năng "Nghỉ Trưa Nạp Năng Lượng": UI_Skill_NghiTrua_v01.png (256x256, hình tròn như UI_Skill_Coaching_v02).

Nguồn: tranh đùi gà cắn dở + huy hiệu khiên (trái) / kiếm (phải) + vòng quỹ đạo (SRC_Icon_NghiTrua_v01.png, 1254x1254).
Hai huy hiệu nằm sát góc nên cắt tròn trên cả khung sẽ ăn mất mép => lùi ảnh nhỏ lại (ART_SCALE < 1) và nền phần thừa lấy
từ chính ảnh nguồn phản xạ qua mép (tia nắng đỏ cam liền mạch). Chỉnh ART_SCALE nếu muốn zoom.
Dùng: python3 -I tools/build_nghitrua_icon.py
"""
import os

from PIL import Image, ImageDraw, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "ui", "main", "icons", "source", "SRC_Icon_NghiTrua_v01.png")
OUT = os.path.join(ROOT, "assets", "ui", "main", "icons", "UI_Skill_NghiTrua_v01.png")
S = 256
ART_SCALE = 0.86      # phần khung icon mà toàn bộ ảnh nguồn chiếm (1.0 = kín khung, badge bị vòng viền cắt)


def main():
    src = Image.open(SRC).convert("RGB")
    w = src.width
    # nền: phản xạ ảnh qua mép (3x3) rồi cắt vùng giữa rộng w / ART_SCALE
    big = Image.new("RGB", (w * 3, w * 3))
    for gy in range(3):
        for gx in range(3):
            t = src
            if gx != 1:
                t = ImageOps.mirror(t)
            if gy != 1:
                t = ImageOps.flip(t)
            big.paste(t, (gx * w, gy * w))
    side = int(round(w / ART_SCALE))
    c = w * 3 // 2
    art = big.crop((c - side // 2, c - side // 2, c - side // 2 + side, c - side // 2 + side)).resize((S, S), Image.LANCZOS)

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
