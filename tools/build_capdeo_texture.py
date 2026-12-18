"""Tách nền ảnh concept Cặp Đeo (balo giao hàng cam-vàng) của Bát Giới thành texture 3D.

Dùng:  python3 -I tools/build_capdeo_texture.py [ảnh_nguồn]
Mặc định đọc exports/ref/REF_CapDeo_Concept_v01.webp (ảnh người dùng gửi 2026-12-17, 1312x1199, nền xám phẳng ~184).
Đầu ra (assets/characters/bat_gioi/):
  TEX_CapDeo_Back_v01.png    mặt lưng cặp (nắp + mặt trước có khoá kéo, dải phản quang), nền trong suốt, KHÔNG gồm quai và tay cầm
  TEX_CapDeo_Side_v01.png    mặt hông/trên/đáy cặp (tự vẽ theo màu ảnh: nắp vàng, thân cam, dải phản quang)
  TEX_CapDeo_Strap_v01.png   quai đeo (viền nâu, mép vàng, lõi cam, dải phản quang), lặp theo chiều dài quai
  DATA_CapDeo_Profile_v01.json  kích thước texture lưng + tỉ lệ khung để Godot dựng đúng tỉ lệ
Quai và tay cầm trong ảnh nằm ngoài khung này; Godot dựng chúng bằng mesh 3D nên không cần tách.
"""
import collections
import json
import os
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REF = os.path.join(ROOT, "exports", "ref", "REF_CapDeo_Concept_v01.webp")
SRC = sys.argv[1] if len(sys.argv) > 1 else REF
OUT_DIR = os.path.join(ROOT, "assets", "characters", "bat_gioi")

# Vùng thân cặp trên ảnh gốc (x0, y0, x1, y1): nắp + mặt trước, không gồm tay cầm (phía trên) và quai (hai bên).
BODY = (205, 195, 1115, 1105)
HANDLE_MASK = (412, 0, 908, 242)  # chân tay cầm (x0, y0, x1, y1) trên ảnh gốc
LID_BOTTOM = 440                 # dưới mức này mặt trước hẹp lại: cắt bỏ phần quai lòi ra hai bên
PANEL_X = (236, 1082)            # mép trái/phải của mặt trước (từ LID_BOTTOM trở xuống)
SCALE = 0.6                      # nhân vật chỉ cao ~235 px trên màn hình, 546 px là thừa

C_OUTLINE = (113, 40, 26)        # nâu đỏ, không dùng đen thuần theo art direction
C_ORANGE = (253, 102, 35)
C_YELLOW = (252, 199, 1)
C_CREAM = (244, 240, 239)


def is_bg(c):
    mx, mn = max(c), min(c)
    return (mx - mn) < 14 and 150 < mx < 215


def back_texture(im):
    w, h = im.size
    px = im.load()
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
    alpha = Image.new("L", (w, h), 255)
    ap = alpha.load()
    for y in range(h):
        for x in range(w):
            if seen[y * w + x]:
                ap[x, y] = 0
    # cắt quai hai bên (dưới nắp) bằng mặt nạ chữ nhật
    d = ImageDraw.Draw(alpha)
    d.rectangle((0, LID_BOTTOM, PANEL_X[0], h), fill=0)
    d.rectangle((PANEL_X[1], LID_BOTTOM, w, h), fill=0)
    d.rectangle(HANDLE_MASK, fill=0)                        # chân tay cầm + lỗ hổng dưới quai (tay cầm dựng bằng mesh 3D)
    # lọc viền xám lem: co 1 px rồi làm mềm
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    rgba = im.convert("RGBA")
    rgba.putalpha(alpha)
    rgba = rgba.crop(BODY)
    size = (round(rgba.width * SCALE), round(rgba.height * SCALE))
    return rgba.resize(size, Image.LANCZOS)


def side_texture():
    """Mặt hông: viền nâu, nắp vàng phía trên, khe kéo kem, thân cam, dải phản quang ở dưới (vẽ theo ảnh mặt trước)."""
    W, H = 128, 128
    im = Image.new("RGB", (W, H), C_ORANGE)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, 34), fill=C_YELLOW)                  # nắp
    d.rectangle((0, 34, W, 40), fill=C_CREAM)                  # khe khoá kéo
    d.rectangle((0, 84, W, 112), fill=C_YELLOW)                # khung dải phản quang
    d.rectangle((0, 90, W, 106), fill=C_CREAM)                 # dải phản quang
    d.rectangle((0, 0, W - 1, H - 1), outline=C_OUTLINE, width=4)
    d.line((0, 34, W, 34), fill=C_OUTLINE, width=2)
    return im


def strap_texture():
    """Quai đeo: u = bề ngang, v = dọc theo quai (lặp mỗi 20 cm)."""
    W, H = 64, 256
    im = Image.new("RGB", (W, H), C_ORANGE)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 10, H), fill=C_YELLOW)
    d.rectangle((W - 11, 0, W, H), fill=C_YELLOW)
    d.rectangle((14, 90, W - 15, 170), fill=C_CREAM)           # dải phản quang
    d.rectangle((14, 90, W - 15, 94), fill=C_YELLOW)
    d.rectangle((14, 166, W - 15, 170), fill=C_YELLOW)
    d.rectangle((0, 0, 3, H), fill=C_OUTLINE)
    d.rectangle((W - 4, 0, W, H), fill=C_OUTLINE)
    return im


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    if not os.path.exists(SRC):
        sys.exit("Không thấy ảnh nguồn " + SRC)
    if os.path.abspath(SRC) != os.path.abspath(REF):
        os.makedirs(os.path.dirname(REF), exist_ok=True)
        shutil.copyfile(SRC, REF)
    im = Image.open(SRC).convert("RGB")
    back = back_texture(im)
    back.save(os.path.join(OUT_DIR, "TEX_CapDeo_Back_v01.png"))
    side_texture().save(os.path.join(OUT_DIR, "TEX_CapDeo_Side_v01.png"))
    strap_texture().save(os.path.join(OUT_DIR, "TEX_CapDeo_Strap_v01.png"))
    bw, bh = BODY[2] - BODY[0], BODY[3] - BODY[1]
    prof = {
        "tex_w": back.width, "tex_h": back.height,
        "body_aspect_h_over_w": bh / bw,
        "src_body_px": list(BODY),
        "handle_src_px": [430, 75, 890, 240],
    }
    with open(os.path.join(OUT_DIR, "DATA_CapDeo_Profile_v01.json"), "w") as f:
        json.dump(prof, f, indent=2)
    print("saved back", back.size, "aspect", bh / bw)


if __name__ == "__main__":
    main()
