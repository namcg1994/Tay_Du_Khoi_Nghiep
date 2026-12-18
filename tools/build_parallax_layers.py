"""Tách thêm 2 lớp parallax từ ảnh nền Main UI, mỗi lớp lặp ngang liền mạch (Pillow thuần).

Dùng: python3 -I tools/build_parallax_layers.py   (chạy sau build_road_assets.py)
Đầu ra: assets/ui/main/BG_MainUI_{City,Foreground}_Tile_v01.png

Lặp liền mạch bằng lật gương: tile rộng 2W = [ảnh | ảnh lật ngang]. (Thử crossfade nhưng sinh bóng ma.)
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "main")
SRC = os.path.join(OUT, "source", "BG_MainUI_Full_v01.png")

CITY_BOTTOM = 992        # hết vỉa hè trên (hàng 990 đã là nhựa phẳng)
FORE_TOP = 1310          # trùng ROAD_BOTTOM
FORE_FEATHER = 40        # mép trên foreground mờ dần để hoà vào nền/đường

im = Image.open(SRC).convert("RGB")
W, H = im.size


def make_tileable(img):
    """Tile = ảnh + bản lật gương: cột cuối tile trùng cột đầu => nối khít, không bóng ma."""
    w, h = img.size
    out = Image.new("RGB", (w * 2, h))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.FLIP_LEFT_RIGHT), (w, 0))
    return out


city = make_tileable(im.crop((0, 0, W, CITY_BOTTOM)))
city.save(os.path.join(OUT, "BG_MainUI_City_Tile_v01.png"))

fore = make_tileable(im.crop((0, FORE_TOP, W, H))).convert("RGBA")
px = fore.load()
for j in range(FORE_FEATHER):
    a = j / FORE_FEATHER
    a = a * a * (3 - 2 * a)
    for i in range(fore.width):
        r, g, b, _ = px[i, j]
        px[i, j] = (r, g, b, round(255 * a))
fore.save(os.path.join(OUT, "BG_MainUI_Foreground_Tile_v01.png"))

# Ảnh kiểm tra: mỗi tile ghép 2 lần cạnh nhau, nhìn mối nối ở giữa
for name, t in (("city", city), ("fore", fore)):
    chk = Image.new("RGBA", (t.width * 2, t.height), (0, 0, 0, 255))
    chk.alpha_composite(t.convert("RGBA"), (0, 0))
    chk.alpha_composite(t.convert("RGBA"), (t.width, 0))
    chk.convert("RGB").save(os.path.join(OUT, "source", f"check_{name}_x2.png"))
print("ok", city.size, fore.size)
