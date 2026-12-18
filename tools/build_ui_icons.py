"""Tách icon UI Main Screen từ 2 sheet nguồn (Pillow thuần).

Dùng: python3 -I tools/build_ui_icons.py [thư_mục_sheet]
  Mặc định đọc từ assets/ui/main/source/ (tự copy từ ~/Downloads nếu chưa có).

Đầu ra: assets/ui/main/icons/UI_Icon_*_v01.png (tài nguyên) và UI_Nav_*_v01.png (thanh menu).
Cách làm: sheet có nền trong suốt nhưng viền bán trong suốt dính màu rác (đỏ/xám) =>
chỉ giữ pixel alpha > ngưỡng, gán thành phần liên thông vào icon theo vị trí x, rồi làm mềm mép 1px.
"""
import os
import shutil
import sys
from collections import deque

from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "main", "icons")
SRC = os.path.join(ROOT, "assets", "ui", "main", "source")
DL = os.path.expanduser("~/Downloads")

SHEET_NAV = "SRC_UI_NavIcons_v01.png"
SHEET_RES = "SRC_UI_ResIcons_v01.png"
FALLBACK = {
    SHEET_NAV: os.path.join(DL, "Journey to the West Icon Collection.png"),
    SHEET_RES: os.path.join(DL, "Asset game  Tây Du", "Golden Chibi Icons_ Coins, Lotus, Baozi & Boba.png"),
}

ALPHA_MIN = 200
MIN_AREA = 120            # thành phần nhỏ hơn bỏ (bụi)
# (tên, x_min, x_max) trong ảnh gốc 2172x724: thành phần được gán theo tâm x
NAV = [("NhanSu", 0, 436), ("HanhTrang", 436, 861), ("ThinhKinh", 861, 1297), ("TapDoan", 1297, 1722), ("CuaHang", 1722, 2172)]
RES = [("Gold", 0, 556), ("Merit", 556, 1100), ("Banhbao", 1100, 1657), ("Stamina", 1657, 2172)]
SIZE = {"Nav": 320, "Icon": 192, "Side": 192}

# Sheet 6 icon menu phụ (1536x1024, lưới 3x2, nền trong suốt): (tên, x_min, x_max, y_min, y_max)
SHEET_SIDE = "SRC_UI_SideIcons_v01.png"
SIDE = [
    ("Livestream", 0, 512, 0, 512), ("Arena", 512, 1024, 0, 512), ("Summon", 1024, 1536, 0, 512),
    ("Quest", 0, 512, 512, 1024), ("Settings", 512, 1024, 512, 1024), ("Mail", 1024, 1536, 512, 1024),
]


def components(mask_img):
    w, h = mask_img.size
    data = mask_img.load()
    seen = bytearray(w * h)
    comps = []
    for y in range(h):
        for x in range(w):
            if data[x, y] and not seen[y * w + x]:
                q = deque([(x, y)])
                seen[y * w + x] = 1
                pts = []
                while q:
                    cx, cy = q.popleft()
                    pts.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and data[nx, ny] and not seen[ny * w + nx]:
                            seen[ny * w + nx] = 1
                            q.append((nx, ny))
                if len(pts) >= MIN_AREA:
                    comps.append(pts)
    return comps


def extract(sheet_path, slots, kind):
    im = Image.open(sheet_path).convert("RGBA")
    alpha = im.getchannel("A")
    strong = alpha.point(lambda v: 255 if v >= ALPHA_MIN else 0)
    comps = components(strong)
    for slot in slots:
        name, x0, x1 = slot[:3]
        y0, y1 = (slot[3], slot[4]) if len(slot) > 3 else (0, 1 << 30)
        keep = Image.new("L", im.size, 0)
        kp = keep.load()
        n = 0
        for pts in comps:
            cx = sum(p[0] for p in pts) / len(pts)
            cy = sum(p[1] for p in pts) / len(pts)
            if x0 <= cx < x1 and y0 <= cy < y1:
                n += 1
                for x, y in pts:
                    kp[x, y] = 255
        # lấp lỗ nhỏ + làm mềm mép
        keep = keep.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
        icon = im.copy()
        icon.putalpha(keep)
        bbox = keep.point(lambda v: 255 if v > 8 else 0).getbbox()
        icon = icon.crop(bbox)
        # pixel trong suốt hoàn toàn: đặt rgb = rgb lân cận để không viền rác khi lọc bilinear
        side = max(icon.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(icon, ((side - icon.width) // 2, (side - icon.height) // 2))
        t = SIZE[kind]
        sq = sq.resize((t, t), Image.LANCZOS)
        fn = f"UI_{kind}_{name}_v01.png"
        sq.save(os.path.join(OUT, fn))
        print("ok", fn, "components:", n, "bbox:", bbox)


ASSET_DL = os.path.join(DL, "Asset game  Tây Du")
# (tên đầu ra, ảnh nguồn trong source/, ảnh gốc trong Downloads, vùng đầu trong ảnh gốc 1199x1312, vùng xoá (gậy selfie...))
AVATARS = [
    ("DuongTang", "SRC_Char_DuongTang_Portrait_v01.png", os.path.join(ASSET_DL, "Chibi Monk with Sunglasses and Lotus Crown.png"),
     (290, 0, 910, 640), None),
    # đầu + tóc + băng đô + ngực áo khoác (giống khung Đường Tăng); giữ nguyên gậy selfie/điện thoại bên vai phải vì là một phần thiết kế
    ("NgoKhong", "SRC_Char_NgoKhong_Portrait_v01.png", os.path.join(ASSET_DL, "Chibi Monkey Hero Streetwear Render.png"),
     (268, 10, 903, 645), None),
]


def extract_avatar(base, name, src_name, fallback, head, erase):
    """Ảnh nhân vật nền xám phẳng => flood-fill nền từ 4 góc (dung sai màu) rồi cắt vùng đầu."""
    p = os.path.join(base, src_name)
    if not os.path.exists(p):
        if not os.path.exists(fallback):
            print("skip avatar", name, "(không có ảnh nguồn)")
            return
        shutil.copy(fallback, os.path.join(SRC, src_name))
        p = os.path.join(SRC, src_name)
    im = Image.open(p).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = Image.new("L", (w, h), 0)
    bp = bg.load()
    q = deque()
    for pt in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        q.append(pt)
        bp[pt] = 255
    tol = 28
    while q:
        x, y = q.popleft()
        r, g, b = px[x, y]
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not bp[nx, ny]:
                r2, g2, b2 = px[nx, ny]
                if abs(r2 - r) < 6 and abs(g2 - g) < 6 and abs(b2 - b) < 6 and abs(r2 - 214) < tol and abs(g2 - 214) < tol and abs(b2 - 214) < tol:
                    bp[nx, ny] = 255
                    q.append((nx, ny))
    alpha = bg.point(lambda v: 0 if v else 255).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    out = im.convert("RGBA")
    if erase:
        for r in erase:
            alpha.paste(0, r)
    out.putalpha(alpha)
    out = out.crop(head)
    side = max(out.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(out, ((side - out.width) // 2, 0))
    fn = "UI_Avatar_%s_v01.png" % name
    sq.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, fn))
    print("ok", fn)


# Icon kỹ năng: tranh vuông có nền => cắt tròn (vòng kỹ năng là hình tròn), siêu lấy mẫu 4x cho mép mượt
# (tên đầu ra, ảnh nguồn trong source/, ảnh gốc trong Downloads)
SKILL_ICONS = [
    ("PhanThan", "SRC_Skill_PhanThan_v01.png", os.path.join(DL, "Monkey King Clockwork Dash.png")),
]


def extract_skill_icon(base, name, src_name, fallback):
    p = os.path.join(base, src_name)
    if not os.path.exists(p):
        if not os.path.exists(fallback):
            print("skip skill icon", name, "(không có ảnh nguồn)")
            return
        shutil.copy(fallback, os.path.join(SRC, src_name))
        p = os.path.join(SRC, src_name)
    im = Image.open(p).convert("RGB")
    side = min(im.size)
    im = im.crop(((im.width - side) // 2, (im.height - side) // 2, (im.width + side) // 2, (im.height + side) // 2))
    t = 256
    big = Image.new("L", (t * 4, t * 4), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(big).ellipse((0, 0, t * 4 - 1, t * 4 - 1), fill=255)
    mask = big.resize((t, t), Image.LANCZOS)
    out = im.resize((t, t), Image.LANCZOS).convert("RGBA")
    out.putalpha(mask)
    fn = "UI_Skill_%s_v01.png" % name
    out.save(os.path.join(OUT, fn))
    print("ok", fn)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(SRC, exist_ok=True)
    base = sys.argv[1] if len(sys.argv) > 1 else SRC
    for name in (SHEET_NAV, SHEET_RES):
        p = os.path.join(base, name)
        if not os.path.exists(p):
            shutil.copy(FALLBACK[name], os.path.join(SRC, name))
            p = os.path.join(SRC, name)
        if name == SHEET_NAV:
            extract(p, NAV, "Nav")
        else:
            extract(p, RES, "Icon")
    p = os.path.join(base, SHEET_SIDE)
    if os.path.exists(p):
        extract(p, SIDE, "Side")
    for a in AVATARS:
        extract_avatar(base, *a)
    for s in SKILL_ICONS:
        extract_skill_icon(base, *s)


main()
