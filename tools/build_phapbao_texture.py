"""Tách nền ảnh concept Pháp Bảo (tablet vàng hoa sen + tua rua) của Đường Tăng thành texture 3D.

Dùng:  python3 -I tools/build_phapbao_texture.py [ảnh_nguồn]
Mặc định đọc exports/ref/REF_PhapBao_Concept_v01.webp (ảnh người dùng gửi 2026-12-17).
Đầu ra (assets/characters/duong_tang/):
  TEX_PhapBao_Front_v01.png     mặt trước (màn hình hoa sen), nền trong suốt, gồm cả vương miện sen + tua rua
  TEX_PhapBao_Back_v01.png      mặt sau: lật gương hình dạng, ruột màn hình thay bằng vàng tấm
  DATA_PhapBao_Profile_v01.json kích thước (px của texture) khung, bo góc, vị trí vòng treo... để Godot dựng mesh đúng tỉ lệ
Nền ảnh là xám phẳng (~ 188,189,191): loang từ mép + xoá các lỗ kín (lỗ vòng treo).
"""
import collections
import json
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "exports", "ref", "REF_PhapBao_Concept_v01.webp")
OUT_DIR = os.path.join(ROOT, "assets", "characters", "duong_tang")

# Toạ độ đo trên ảnh gốc 1199x1312
FRAME = (148, 78, 994, 1253)      # khung ngoài của tablet (x0, y0, x1, y1), chưa tính vương miện sen + tua rua
SCREEN = (240, 211, 908, 1090)    # ruột màn hình (trong viền)
RING = (905, 60, 1030, 170)       # vòng treo tua rua (x0, y0, x1, y1) để tham khảo
SCALE = 0.75                      # thu nhỏ texture (nhân vật chỉ ~ 60 px trên màn hình)
PAD = 6


def is_bg(c):
    mx, mn = max(c), min(c)
    return (mx - mn) < 14 and 150 < mx < 215


def main():
    os.makedirs(os.path.dirname(SRC), exist_ok=True)
    im = Image.open(SRC).convert("RGB")
    w, h = im.size
    px = im.load()

    # 1) loang nền từ mép
    seen = bytearray(w * h)
    dq = collections.deque()
    for x in range(w):
        dq.append((x, 0))
        dq.append((x, h - 1))
    for y in range(h):
        dq.append((0, y))
        dq.append((w - 1, y))
    while dq:
        x, y = dq.popleft()
        if x < 0 or y < 0 or x >= w or y >= h:
            continue
        i = y * w + x
        if seen[i] or not is_bg(px[x, y]):
            continue
        seen[i] = 1
        dq.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    # 2) lỗ kín cùng màu nền (trong vòng treo) cũng trong suốt
    for y in range(h):
        for x in range(w):
            if not seen[y * w + x] and is_bg(px[x, y]):
                seen[y * w + x] = 1
    mask = Image.new("L", (w, h), 255)
    mp = mask.load()
    for y in range(h):
        for x in range(w):
            if seen[y * w + x]:
                mp[x, y] = 0
    # co 1 px để bỏ viền xám lẫn trong anti-alias, rồi làm mềm nhẹ
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    rgba = im.copy().convert("RGBA")
    rgba.putalpha(mask)

    bbox = mask.point(lambda v: 255 if v > 40 else 0).getbbox()
    x0, y0, x1, y1 = bbox
    x0 = max(x0 - PAD, 0)
    y0 = max(y0 - PAD, 0)
    x1 = min(x1 + PAD, w)
    y1 = min(y1 + PAD, h)
    crop = rgba.crop((x0, y0, x1, y1))

    # 3) mặt sau: ruột màn hình -> vàng tấm có gradient + rãnh chìm
    back = crop.copy()
    sx0, sy0, sx1, sy1 = [v - o for v, o in zip(SCREEN, (x0, y0, x0, y0))]
    cw, ch = crop.size
    grad = Image.new("RGB", (cw, ch))
    gp = grad.load()
    for y in range(sy0, sy1 + 1):
        for x in range(sx0, sx1 + 1):
            t = ((x - sx0) / (sx1 - sx0) * 0.6 + (y - sy0) / (sy1 - sy0) * 0.4)
            # vàng sáng góc trên trái -> vàng cam đậm hơn góc dưới phải
            r = int(255 - 18 * t)
            g = int(214 - 52 * t)
            b = int(70 - 42 * t)
            gp[x, y] = (r, g, b)
    rad = 70
    sm = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(sm).rounded_rectangle((sx0, sy0, sx1, sy1), radius=rad, fill=255)
    back = Image.composite(grad.convert("RGBA"), back, sm)
    # rãnh chìm viền màn hình (vệt tối mảnh) + 1 vệt sáng bóng chéo
    d = ImageDraw.Draw(back)
    d.rounded_rectangle((sx0, sy0, sx1, sy1), radius=rad, outline=(170, 95, 10, 255), width=6)
    d.rounded_rectangle((sx0 + 14, sy0 + 14, sx1 - 14, sy1 - 14), radius=rad - 14, outline=(255, 236, 150, 255), width=4)
    # biểu tượng hoa sen chìm: lấy lại hoa sen ở mặt trước, nhuộm vàng cam đậm hơn nền
    bx0, by0, bx1, by1 = 330 - x0, 260 - y0, 830 - x0, 640 - y0
    lot = crop.crop((bx0, by0, bx1, by1)).convert("RGB")
    lp = lot.load()
    lm = Image.new("L", lot.size, 0)
    lmp = lm.load()
    for yy in range(lot.size[1]):
        for xx in range(lot.size[0]):
            r, g, b = lp[xx, yy]
            sat = (max(r, g, b) - min(r, g, b)) / max(max(r, g, b), 1)
            if sat > 0.55:                       # chỉ lấy cánh sen vàng/cam, bỏ nền kem + quầng sáng
                lmp[xx, yy] = 255
    lm = lm.filter(ImageFilter.GaussianBlur(1.2)).point(lambda v: int(v * 0.5))
    emboss = Image.new("RGBA", lot.size, (190, 105, 12, 255))
    emboss.putalpha(lm)
    back.alpha_composite(emboss, (bx0, by0 + 120))   # dời xuống giữa ruột màn hình
    # lật gương toàn bộ (mặt sau nhìn từ phía đối diện)
    back = back.transpose(Image.FLIP_LEFT_RIGHT)

    nw, nh = int(cw * SCALE), int(ch * SCALE)
    front_out = crop.resize((nw, nh), Image.LANCZOS)
    back_out = back.resize((nw, nh), Image.LANCZOS)
    # chống viền sáng khi lọc tuyến tính: lấp màu RGB của pixel trong suốt bằng màu viền gần nhất (đã co mask nên đủ)
    front_out.save(os.path.join(OUT_DIR, "TEX_PhapBao_Front_v01.png"))
    back_out.save(os.path.join(OUT_DIR, "TEX_PhapBao_Back_v01.png"))

    s = SCALE
    fx0, fy0, fx1, fy1 = [(a - o) * s for a, o in zip(FRAME, (x0, y0, x0, y0))]
    prof = {
        "tex_w": nw,
        "tex_h": nh,
        "frame_px": [fx0, fy0, fx1, fy1],             # khung tablet trong texture (px)
        "corner_r_px": 110.0 * s,
        "ring_px": [(RING[0] - x0) * s, (RING[1] - y0) * s, (RING[2] - x0) * s, (RING[3] - y0) * s],
        "src": os.path.basename(SRC),
    }
    with open(os.path.join(OUT_DIR, "DATA_PhapBao_Profile_v01.json"), "w") as f:
        json.dump(prof, f, indent=1)
    print("crop", (x0, y0, x1, y1), "-> texture", (nw, nh))
    print("frame px", [round(v, 1) for v in prof["frame_px"]])


if __name__ == "__main__":
    main()
