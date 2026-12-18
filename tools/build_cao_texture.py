"""Tách ảnh concept Cào Ba Răng (Trư Bát Giới) thành: texture quấn trụ cho cán + tấm cắt (cutout) cho đầu cào.

- Cán: giống build_staff_texture.py (chỉ lấy ruột, bỏ viền tối, quấn 360 độ quanh trụ lathe) + profile bán kính theo hàng.
- Đầu cào: cắt theo màu nền (flood fill từ mép ảnh), XOÁ thẻ bài treo (tag) + dây buộc, xuất PNG có alpha.

Dùng: python3 -I tools/build_cao_texture.py [ảnh concept]
Đầu ra (assets/characters/bat_gioi/):
  TEX_CaoBaRang_Shaft_v01.png, TEX_CaoBaRang_Head_v01.png, DATA_CaoBaRang_Profile_v01.json
"""
import json
import math
import os
import sys
from collections import deque

from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "exports/ref/REF_CaoBaRang_Concept_v01.webp")
OUT_DIR = os.path.join(ROOT, "assets/characters/bat_gioi")

HEAD_Y0, HEAD_Y1 = 0, 412           # hàng ảnh của tấm đầu cào (cuối vùng này nằm trong cổ cán, trùng với lathe)
SHAFT_Y0, SHAFT_Y1 = 400, 1512      # hàng đầu/cuối của cán (đầu cán chui vào tấm đầu)
TEX_W = 512
BG_THRESHOLD = 60
DARK_LUM = 80
EDGE_MARGIN = 2
MIN_INNER = 6
TAG_X0, TAG_X1, TAG_CUT_Y = 600, 790, 380     # thẻ bài: xoá mọi thứ trong hộp này từ y >= TAG_CUT_Y (mũi răng dừng ở ~y 375)
RING_Y0 = 322                                  # dây buộc màu cam đỏ trên đầu răng (322..TAG_CUT_Y)


def lum(p):
    return 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]


def main():
    im = Image.open(SRC).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = px[40, 900]

    def is_bg(p):
        return sum(abs(p[i] - bg[i]) for i in range(3)) <= BG_THRESHOLD

    # ---------------- ĐẦU CÀO ----------------
    work = im.copy()
    wp = work.load()
    # xoá thẻ bài (phần thân thẻ nằm dưới mũi răng, y >= TAG_CUT_Y)
    for y in range(TAG_CUT_Y, HEAD_Y1):
        for x in range(TAG_X0, TAG_X1):
            wp[x, y] = bg
    # xoá tàn dư vòng dây dưới mũi răng giữa-phải (mũi răng này kết thúc ~y 347)
    for y in range(349, TAG_CUT_Y):
        for x in range(655, 745):
            wp[x, y] = bg
    # vẽ lại mũi răng bị cắt phẳng: đoạn non-bg ở hàng 348 trong x 655..745 -> thu nhọn xuống 14 px
    run = [x for x in range(655, 745) if not is_bg(wp[x, 348])]
    if run:
        xa, xb = run[0], run[-1]
        outline = (104, 33, 14)
        for k in range(1, 15):
            t = k / 15.0
            inset = int(round((xb - xa) * 0.5 * t * t))
            for x in range(xa + inset, xb - inset + 1):
                edge = x - (xa + inset) < 4 or (xb - inset) - x < 4 or k > 7
                wp[x, 348 + k] = outline if edge else wp[min(max(x, xa + 5), xb - 5), 347]
    # xoá dây buộc cam đỏ (đỏ cam, không phải vàng của răng) + viền tối của vòng dây bên phải mũi răng
    for y in range(RING_Y0, TAG_CUT_Y):
        for x in range(660, 745):
            p = wp[x, y]
            if p[0] > 150 and p[1] < 140 and p[2] < 90:
                wp[x, y] = bg
            elif x >= 708 and not is_bg(p) and p[1] < 150:
                wp[x, y] = bg

    hw, hh = w, HEAD_Y1 - HEAD_Y0
    outside = [[False] * hw for _ in range(hh)]
    dq = deque()
    for x in range(hw):
        for y in (0, hh - 1):
            if is_bg(wp[x, y + HEAD_Y0]) and not outside[y][x]:
                outside[y][x] = True
                dq.append((x, y))
    for y in range(hh):
        for x in (0, hw - 1):
            if is_bg(wp[x, y + HEAD_Y0]) and not outside[y][x]:
                outside[y][x] = True
                dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < hw and 0 <= ny < hh and not outside[ny][nx] and is_bg(wp[nx, ny + HEAD_Y0]):
                outside[ny][nx] = True
                dq.append((nx, ny))
    # đáy vùng cắt (y = HEAD_Y1) đi ngang qua cán -> không để cán bị khoét: bỏ qua, alpha ở hàng cuối giữ nguyên

    alpha = Image.new("L", (hw, hh), 0)
    ap = alpha.load()
    for y in range(hh):
        for x in range(hw):
            ap[x, y] = 0 if outside[y][x] else 255
    alpha = alpha.filter(ImageFilter.MinFilter(3))          # ăn mòn 1 px: bỏ viền xám lẫn nền
    head = work.crop((0, HEAD_Y0, w, HEAD_Y1)).convert("RGBA")
    head.putalpha(alpha)
    bbox = alpha.getbbox()
    head = head.crop(bbox)
    bx0, by0, bx1, by1 = bbox
    os.makedirs(OUT_DIR, exist_ok=True)
    head.save(os.path.join(OUT_DIR, "TEX_CaoBaRang_Head_v01.png"))
    print("đầu cào", head.size, "bbox", bbox)

    # ---------------- CÁN ----------------
    rows_y = list(range(SHAFT_Y0, SHAFT_Y1 + 1))

    def is_fg(p):
        return not is_bg(p)

    edges = []
    for y in rows_y:
        xs = [x for x in range(w) if is_fg(px[x, y])]
        if not xs:
            raise SystemExit(f"hàng {y}: không thấy cán")
        left = xs[0]
        right = left
        for x in xs[1:]:
            if x == right + 1:
                right = x
            else:
                break
        edges.append((left, right))

    def median_smooth(vals, k=3):
        out = []
        for i in range(len(vals)):
            seg = sorted(vals[max(0, i - k):i + k + 1])
            out.append(seg[len(seg) // 2])
        return out

    cx = median_smooth([(l + r + 1) / 2.0 for l, r in edges])
    rad = median_smooth([(r - l + 1) / 2.0 for l, r in edges])

    inner = []
    for (l, r), y in zip(edges, rows_y):
        li = l + 1
        while li < r and lum(px[li, y]) < DARK_LUM:
            li += 1
        ri = r - 1
        while ri > li and lum(px[ri, y]) < DARK_LUM:
            ri -= 1
        li += EDGE_MARGIN
        ri -= EDGE_MARGIN
        inner.append((li, ri) if ri - li >= MIN_INNER else None)
    valid = [j for j, v in enumerate(inner) if v is not None]
    src_of = [j if inner[j] is not None else min(valid, key=lambda v: abs(v - j)) for j in range(len(inner))]
    icx = median_smooth([(inner[src_of[j]][0] + inner[src_of[j]][1] + 1) / 2.0 for j in range(len(inner))])
    irad = median_smooth([(inner[src_of[j]][1] - inner[src_of[j]][0] + 1) / 2.0 for j in range(len(inner))])

    tex = Image.new("RGB", (TEX_W, len(rows_y)))
    tpx = tex.load()
    for j in range(len(rows_y)):
        y = rows_y[src_of[j]]
        r_eff = irad[j] - 0.5
        for k in range(TEX_W):
            theta = (k + 0.5) / TEX_W * 2.0 * math.pi - math.pi
            x = icx[j] + r_eff * math.sin(theta)
            x0 = int(math.floor(x - 0.5))
            t = x - 0.5 - x0
            x0 = min(max(x0, 0), w - 1)
            x1 = min(x0 + 1, w - 1)
            p0, p1 = px[x0, y], px[x1, y]
            tpx[k, j] = tuple(int(round(p0[c] * (1 - t) + p1[c] * t)) for c in range(3))

    dark_before = dark_after = 0
    for j in range(tex.height):
        row = [tpx[k, j] for k in range(TEX_W)]
        bad = [lum(p) < DARK_LUM for p in row]
        dark_before += sum(bad)
        if all(bad):
            continue
        fixed = list(row)
        for k in range(TEX_W):
            if not bad[k]:
                continue
            for d in range(1, TEX_W):
                a, b = (k - d) % TEX_W, (k + d) % TEX_W
                if not bad[a]:
                    fixed[k] = row[a]
                    break
                if not bad[b]:
                    fixed[k] = row[b]
                    break
        for k in range(TEX_W):
            tpx[k, j] = fixed[k]
            if lum(fixed[k]) < DARK_LUM:
                dark_after += 1
    print("pixel tối trong texture cán: trước", dark_before, "-> sau", dark_after, "/", TEX_W * tex.height)
    tex.save(os.path.join(OUT_DIR, "TEX_CaoBaRang_Shaft_v01.png"))

    shaft_r = sorted(rad[len(rad) // 2 - 100:len(rad) // 2 + 100])[100]
    data = {
        "source": os.path.basename(SRC),
        "shaft_rows": len(rows_y),
        "shaft_y0": SHAFT_Y0,
        "shaft_r_px": shaft_r,
        "radius_px": [round(v, 2) for v in rad],
        "shaft_cx_px": round(sum(cx) / len(cx), 1),
        # tấm đầu: bbox (px ảnh gốc) sau khi cắt
        "head_bbox": [bx0, by0 + HEAD_Y0, bx1, by1 + HEAD_Y0],
    }
    with open(os.path.join(OUT_DIR, "DATA_CaoBaRang_Profile_v01.json"), "w") as f:
        json.dump(data, f)
    print("cán", tex.size, "shaft_r_px", shaft_r, "r min/max", min(rad), max(rad), "cx min/max", min(cx), max(cx))


if __name__ == "__main__":
    main()
