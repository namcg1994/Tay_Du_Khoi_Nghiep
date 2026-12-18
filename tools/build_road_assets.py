"""Tách ảnh nền Main UI thành 3 lớp + tile đường lặp ngang liền mạch (Pillow thuần).

Dùng: python3 -I tools/build_road_assets.py
Đầu ra: assets/ui/main/BG_MainUI_{Static,Road_Tile}_v01.png + layout.json
"""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "main")
SRC = os.path.join(OUT, "source", "BG_MainUI_Full_v01.png")

ROAD_TOP, ROAD_BOTTOM = 1040, 1310   # dải đường chạy (nhựa phẳng, không vật thể)
TILE_W = 210                         # = chu kỳ vạch kẻ gốc (~205-214px)

im = Image.open(SRC).convert("RGB")
W, H = im.size
px = im.load()


# 1) Vạch kẻ gốc (đã đo): x 193..336, y 1124..1137
DASH_X0, DASH_X1 = 193, 336
DY0, DY1 = 1124, 1137
PAD = 4  # lề nhựa quanh vạch trong tile

# 2) Nền nhựa: median từng hàng (loại bỏ phản chiếu cục bộ -> tile phẳng, ghép liền).
#    Hàng có vạch: nội suy tuyến tính giữa hàng ngay trên và ngay dưới vạch.
road_h = ROAD_BOTTOM - ROAD_TOP


def row_median(y):
    return tuple(sorted(px[x, y][c] for x in range(W))[W // 2] for c in range(3))


med = {}
for y in range(ROAD_TOP, ROAD_BOTTOM):
    if not (DY0 <= y <= DY1):
        med[y] = row_median(y)
up, dn = row_median(DY0 - 2), row_median(DY1 + 2)
for y in range(DY0, DY1 + 1):
    t = (y - (DY0 - 2)) / ((DY1 + 2) - (DY0 - 2))
    med[y] = tuple(round(up[c] * (1 - t) + dn[c] * t) for c in range(3))

tile = Image.new("RGB", (TILE_W, road_h))
tpx = tile.load()
for j in range(road_h):
    col = med[ROAD_TOP + j]
    for i in range(TILE_W):
        tpx[i, j] = col

# 3) Dán vạch bằng mặt nạ theo kênh G (vạch G~99, nhựa G~70; phản chiếu hồng không đổi G)
dash_w = DASH_X1 - DASH_X0 + 1
ox = (TILE_W - dash_w) // 2
for y in range(DY0 - 1, DY1 + 2):
    bgG = med[y][1]
    for k in range(-PAD, dash_w + PAD):
        sx, tx = DASH_X0 + k, ox + k
        if not (0 <= tx < TILE_W):
            continue
        r, g, b = px[sx, y]
        t = max(0.0, min(1.0, (g - bgG) / (99 - bgG)))
        bgc = med[y]
        tpx[tx, y - ROAD_TOP] = tuple(round(bgc[c] * (1 - t) + (r, g, b)[c] * t) for c in range(3))

# 4) Mép tile mờ dần (feather, smoothstep) để hoà vào nền tĩnh, không lộ vệt ngang
FEATHER = 40
tile = tile.convert("RGBA")
tpx = tile.load()
for j in range(road_h):
    d = min(j, road_h - 1 - j)
    a = 1.0 if d >= FEATHER else d / FEATHER
    a = a * a * (3 - 2 * a)
    for i in range(TILE_W):
        r, g, b, _ = tpx[i, j]
        tpx[i, j] = (r, g, b, round(255 * a))
tile.save(os.path.join(OUT, "BG_MainUI_Road_Tile_v01.png"))

# 5) Nền tĩnh = ảnh gốc xoá vạch kẻ: nội suy dọc giữa hàng DY0-2 và DY1+2 (giữ nguyên phản chiếu ngang)
static = im.copy()
spx = static.load()
ya, yb = DY0 - 2, DY1 + 2
for y in range(ya + 1, yb):
    t = (y - ya) / (yb - ya)
    for x in range(W):
        p0, p1 = px[x, ya], px[x, yb]
        spx[x, y] = tuple(round(p0[c] * (1 - t) + p1[c] * t) for c in range(3))
static.save(os.path.join(OUT, "BG_MainUI_Static_v01.png"))

# 6) Ảnh kiểm tra: 3 tile ghép + dựng lại toàn cảnh (tile ở 2 pha khác nhau)
strip = Image.new("RGBA", (TILE_W * 3, road_h), (0, 0, 0, 0))
for k in range(3):
    strip.paste(tile, (k * TILE_W, 0))
strip.save(os.path.join(OUT, "source", "check_tile_x3.png"))


def compose(shift):
    out = static.convert("RGBA")
    for x in range(-TILE_W, W + TILE_W, TILE_W):
        out.alpha_composite(tile, (0, 0)) if False else None
    road = Image.new("RGBA", (W + TILE_W, road_h), (0, 0, 0, 0))
    for x in range(0, W + TILE_W, TILE_W):
        road.paste(tile, (x, 0))
    road = road.crop((shift, 0, shift + W, road_h))
    out.alpha_composite(road, (0, ROAD_TOP))
    return out.convert("RGB")


compose(0).save(os.path.join(OUT, "source", "check_recon.png"))
compose(TILE_W // 2).save(os.path.join(OUT, "source", "check_recon_shift.png"))

with open(os.path.join(OUT, "layout.json"), "w") as f:
    json.dump({"width": W, "height": H,
               "road": {"top": ROAD_TOP, "bottom": ROAD_BOTTOM, "tile_width": TILE_W}}, f, indent=2)
print("ok", tile.size)
