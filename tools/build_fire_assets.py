"""Dựng asset hiệu ứng lửa cho nền Main UI (Pillow thuần).

Dùng: python3 -I tools/build_fire_assets.py   (chạy sau build_parallax_layers.py)

Đầu ra:
  assets/ui/main/FX_MainUI_FireMask_City_v01.png        mặt nạ lửa cho lớp City (nửa độ phân giải, tile lật gương như lớp City)
  assets/ui/main/FX_MainUI_FireMask_Foreground_v01.png  tương tự cho lớp Foreground
  assets/ui/main/fire_spots.gd                          toạ độ các đám lửa để đặt tàn lửa (ember)

Kênh mặt nạ:  R = thân lửa (méo/nhấp nháy)  G = quầng sáng toả quanh lửa  B = pha nhấp nháy riêng từng đám
"""
import os
import random
from collections import deque

from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "main")
SRC = os.path.join(OUT, "source", "BG_MainUI_Full_v01.png")

CITY_BOTTOM = 992
FORE_TOP = 1310
CELL = 8                    # lưới tìm đám lửa
MIN_PIXELS = 500            # đám nhỏ hơn bỏ (chỉ là đốm lửa lẻ)
IGNORE = [(700, 670, 810, 740)]   # đầu đèn đường màu cam, không phải lửa (x0,y0,x1,y1 trong ảnh gốc)

im = Image.open(SRC).convert("RGB")
W, H = im.size
px = im.load()

# 1) Mặt nạ thô: pixel đỏ/cam/vàng sáng, ít xanh dương
raw = Image.new("L", (W, H), 0)
rp = raw.load()
for y in range(H):
    for x in range(W):
        r, g, b = px[x, y]
        if r > 190 and r - b > 100 and g > 60 and (r - g) < 200 and g > b + 20:
            rp[x, y] = 255
for x0, y0, x1, y1 in IGNORE:
    raw.paste(0, (x0, y0, x1, y1))

# 2) Tìm các đám lửa (flood fill trên lưới CELL px, gộp các ô gần nhau)
small = raw.reduce(CELL)                       # giá trị 0..255 = % pixel lửa trong ô
sw, sh = small.size
sp = small.load()
active = small.point(lambda v: 255 if v > 6 else 0).filter(ImageFilter.MaxFilter(5))
ap = active.load()
label = [[-1] * sw for _ in range(sh)]
blobs = []
for sy in range(sh):
    for sx in range(sw):
        if ap[sx, sy] and label[sy][sx] < 0:
            idx = len(blobs)
            q = deque([(sx, sy)])
            label[sy][sx] = idx
            cells = []
            while q:
                cx, cy = q.popleft()
                cells.append((cx, cy))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < sw and 0 <= ny < sh and ap[nx, ny] and label[ny][nx] < 0:
                        label[ny][nx] = idx
                        q.append((nx, ny))
            blobs.append(cells)

rng = random.Random(7)
phase_small = Image.new("L", (sw, sh), 0)
pp = phase_small.load()
spots = {"CITY": [], "FOREGROUND": []}
for cells in blobs:
    real = [(cx, cy) for cx, cy in cells if sp[cx, cy] > 6]
    pixels = sum(sp[cx, cy] for cx, cy in real) * CELL * CELL / 255.0
    phase = rng.randint(1, 255)
    for cx, cy in cells:
        pp[cx, cy] = phase
    if pixels < MIN_PIXELS or not real:
        continue
    # hình học lấy từ các ô lửa đặc (bỏ đốm tàn lửa rơi lẻ tẻ làm bbox phình ra)
    strong = [(cx, cy) for cx, cy in real if sp[cx, cy] > 25] or real
    x0 = min(c[0] for c in strong) * CELL
    x1 = (max(c[0] for c in strong) + 1) * CELL
    y0 = min(c[1] for c in strong) * CELL
    y1 = (max(c[1] for c in strong) + 1) * CELL
    bw, bh = x1 - x0, y1 - y0
    # ember xuất phát từ phần thân lửa (nửa dưới của đám)
    spot = [round((x0 + x1) / 2), round(y0 + bh * 0.65), max(24, round(bw * 0.8)), max(12, round(bh * 0.35)), round(pixels)]
    cy_mid = (y0 + y1) / 2
    if cy_mid < CITY_BOTTOM:
        spots["CITY"].append(spot)
    elif cy_mid > FORE_TOP:
        spots["FOREGROUND"].append(spot)

# 3) Ba kênh: R thân lửa, G quầng sáng, B pha
core = raw.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2.5))
glow = raw.filter(ImageFilter.GaussianBlur(26)).point(lambda v: min(255, v * 5))
phase = phase_small.resize((W, H), Image.NEAREST)
mask = Image.merge("RGB", (core, glow, phase))


def tile_half(img):
    """Cắt, lật gương nối đôi (giống build_parallax_layers), rồi giảm nửa độ phân giải."""
    out = Image.new("RGB", (img.width * 2, img.height))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.FLIP_LEFT_RIGHT), (img.width, 0))
    return out.resize((out.width // 2, out.height // 2), Image.BILINEAR)


def fade_glow(img, top=0, bottom=0):
    """Quầng sáng (kênh G) bị cắt cụt ở mép lớp sẽ lộ đường thẳng => cho mờ dần về 0 gần mép đó."""
    r, g, b = img.split()
    gp = g.load()
    w, h = g.size
    for y in range(h):
        k = 1.0
        if top and y < top:
            k = min(k, y / top)
        if bottom and y > h - bottom:
            k = min(k, (h - y) / bottom)
        if k < 1.0:
            for x in range(w):
                gp[x, y] = round(gp[x, y] * k)
    return Image.merge("RGB", (r, g, b))


city_mask = tile_half(fade_glow(mask.crop((0, 0, W, CITY_BOTTOM)), bottom=70))
fore_mask = tile_half(fade_glow(mask.crop((0, FORE_TOP, W, H)), top=70))
city_mask.save(os.path.join(OUT, "FX_MainUI_FireMask_City_v01.png"))
fore_mask.save(os.path.join(OUT, "FX_MainUI_FireMask_Foreground_v01.png"))

# 4) Toạ độ đám lửa cho script ember (ảnh gốc 941x1672; nửa lật gương do fire_embers.gd tự suy ra)
lines = [
    "class_name FireSpots",
    "## SINH TỰ ĐỘNG bởi tools/build_fire_assets.py - đừng sửa tay.",
    "## Mỗi đám lửa: [x giữa, y phát tàn lửa, rộng, cao, số pixel lửa] trong toạ độ ảnh gốc 941x1672.",
    "",
]
for name in ("CITY", "FOREGROUND"):
    lines.append(f"const {name} := [")
    for s in sorted(spots[name]):
        lines.append(f"\t{s},")
    lines.append("]")
    lines.append("")
with open(os.path.join(OUT, "fire_spots.gd"), "w") as f:
    f.write("\n".join(lines))

print("ok", city_mask.size, fore_mask.size, {k: len(v) for k, v in spots.items()})
for k, v in spots.items():
    for s in sorted(v):
        print(k, s)
