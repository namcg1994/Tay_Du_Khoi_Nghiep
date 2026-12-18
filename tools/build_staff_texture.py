"""Tách ảnh concept Gậy Như Ý (2D) thành texture quấn trụ + profile bán kính để dựng mesh tiện (lathe) 3D.

Ảnh concept là hình chiếu thẳng, nên với mỗi hàng ảnh y có tâm cx(y) và bán kính r(y);
cột texture ứng với góc theta là x = cx + r*sin(theta) -> quấn lại quanh trụ (mặt sau là bản phản chiếu mặt trước).
Vùng kẹp điện thoại (hàng 488..605 của ảnh gốc) bị cắt bỏ; kẹp/điện thoại/đèn được dựng 3D riêng.

Dùng: python3 -I tools/build_staff_texture.py [ảnh concept]
Đầu ra: assets/characters/ngo_khong/TEX_GayNhuY_BaseColor_v01.png
        assets/characters/ngo_khong/DATA_GayNhuY_Profile_v01.json
"""
import json
import math
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "tools/ref/ART_GayNhuY_Concept_v01.png")
OUT_DIR = os.path.join(ROOT, "assets/characters/ngo_khong")

Y_TOP, Y_BOTTOM = 14, 1752          # hàng đầu/cuối của gậy trong ảnh gốc
CUT_A, CUT_B = 488, 606             # [CUT_A, CUT_B) là vùng kẹp điện thoại bị cắt
TEX_W = 512                         # số cột texture = 360 độ
BG_THRESHOLD = 60                   # |pixel - nền| tổng 3 kênh
DARK_LUM = 80                       # độ sáng dưới mức này coi là viền tối (viền concept ~43, ruột đỏ ~130)
EDGE_MARGIN = 2                     # lấn thêm vào trong sau khi bỏ viền (px)
MIN_INNER = 6                       # bề ngang ruột tối thiểu để dùng làm mẫu


def main():
    im = Image.open(SRC).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = px[40, 900]

    def is_fg(p):
        return sum(abs(p[i] - bg[i]) for i in range(3)) > BG_THRESHOLD

    src_rows = list(range(Y_TOP, CUT_A)) + list(range(CUT_B, Y_BOTTOM + 1))
    edges = []
    for y in src_rows:
        xs = [x for x in range(w) if is_fg(px[x, y])]
        if not xs:
            raise SystemExit(f"hàng {y}: không thấy gậy")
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

    # --- bỏ VIỀN TỐI quanh thân gậy ---
    # Ảnh concept có viền nâu đỏ đậm ~9 px ở hai mép. Khi quấn quanh trụ, hai mép bị nén thành dải tối rất rộng
    # chạy dọc thân gậy (nhìn như viền đen). Ta chỉ lấy mẫu phần RUỘT (đã cắt viền) cho toàn bộ 360 độ.
    def lum(p):
        return 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]

    inner = []                                   # (trái, phải) vùng ruột của từng hàng, None nếu hàng toàn viền
    for (l, r), y in zip(edges, src_rows):
        li = l + 1                               # bỏ pixel răng cưa lẫn nền
        while li < r and lum(px[li, y]) < DARK_LUM:
            li += 1
        ri = r - 1
        while ri > li and lum(px[ri, y]) < DARK_LUM:
            ri -= 1
        li += EDGE_MARGIN                        # lấn thêm vào trong để tránh pixel chuyển tiếp viền -> ruột
        ri -= EDGE_MARGIN
        inner.append((li, ri) if ri - li >= MIN_INNER else None)

    # hàng không có ruột (mép nắp, viền ngang) -> mượn hàng hợp lệ gần nhất
    valid = [j for j, v in enumerate(inner) if v is not None]
    src_of = []
    for j in range(len(inner)):
        if inner[j] is not None:
            src_of.append(j)
        else:
            src_of.append(min(valid, key=lambda v: abs(v - j)))
    icx = median_smooth([(inner[src_of[j]][0] + inner[src_of[j]][1] + 1) / 2.0 for j in range(len(inner))])
    irad = median_smooth([(inner[src_of[j]][1] - inner[src_of[j]][0] + 1) / 2.0 for j in range(len(inner))])

    tex = Image.new("RGB", (TEX_W, len(src_rows)))
    tpx = tex.load()
    for j in range(len(src_rows)):
        y = src_rows[src_of[j]]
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

    # --- xoá nốt các nét tối còn sót bên trong (viền họa tiết): thay bằng màu sáng gần nhất cùng hàng ---
    dark_before = 0
    dark_after = 0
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
    print("pixel tối trong texture: trước", dark_before, "-> sau", dark_after, "/", TEX_W * tex.height)

    os.makedirs(OUT_DIR, exist_ok=True)
    tex_path = os.path.join(OUT_DIR, "TEX_GayNhuY_BaseColor_v01.png")
    tex.save(tex_path)

    shaft_r = sorted(rad[len(rad) // 2 - 100:len(rad) // 2 + 100])[100]
    data = {
        "source": os.path.basename(SRC),
        "rows": len(src_rows),
        "seam_row": CUT_A - Y_TOP,          # hàng (trong texture) nơi đặt kẹp điện thoại
        "shaft_r_px": shaft_r,
        "radius_px": [round(v, 2) for v in rad],
    }
    with open(os.path.join(OUT_DIR, "DATA_GayNhuY_Profile_v01.json"), "w") as f:
        json.dump(data, f)
    print("texture", tex.size, "->", tex_path)
    print("rows", len(src_rows), "seam_row", data["seam_row"], "shaft_r_px", shaft_r)
    print("cx min/max", min(cx), max(cx), " r min/max", min(rad), max(rad))


if __name__ == "__main__":
    main()
