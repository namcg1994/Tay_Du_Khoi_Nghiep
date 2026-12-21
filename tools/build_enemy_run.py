#!/usr/bin/env python3
"""Biến run sheet AI (1 hàng x 4 khung, nhân vật NHÌN TRÁI, sinh bởi tools/gen_enemy_prompts.py) thành quái chơi được.

Dùng:  python3 -I tools/build_enemy_run.py <enemy_id> <đường_dẫn_sheet> [--bg gray|green|alpha] [--cols 4] [--rows 1]
       [--height 196] [--hit 56] [--scale 0.5]
  Ví dụ: python3 -I tools/build_enemy_run.py chon_viral "C:/Users/.../Downloads/chon_viral.png" --bg gray

Các bước:
  1. Xoá nền: nền xám/xanh phẳng => tách bằng flood-fill từ mép ảnh (không ăn vào màu bên trong nhân vật).
     --bg alpha = ảnh đã có nền trong suốt.
  2. Chia ô đều cols x rows, căn chân + trục thân giống tools/build_chuot_tieu_yeu_run.py (khung không giật ngang/dọc).
  3. Ghi vào assets/enemies/<id>/:
       source/SRC_<Ten>_RunSheet_v01.png   bản gốc
       CHAR_<Ten>_Run_v01.png              dải khung ngang cho game (giữ hướng TRÁI)
       DATA_<Ten>_Run_v01.json             frames, frame_size, fps, faces = "left"
       (bóng đổ xám vẽ sẵn dưới chân bị xoá, --keep-shadow để giữ)
       <id>.gd + <id>.tscn                 CHỈ tạo nếu chưa có: kế thừa chuot_tieu_yeu.gd với
                                           sheet_frames = số khung, sheet_faces_right = false (không lật)
     exports/REF_<Ten>_Run_v01.png         ảnh kiểm tra: vạch đất xanh, trục đỏ
  Thêm quái vào game: khai báo species trong assets/ui/main/battle_field.gd (preload .tscn + LOOK).
"""
import argparse
import json
import os
from collections import deque

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAD = 6
FPS = 10                 # 4 khung => 10 fps ~ một chu kỳ 0,4 s
BG_TOL = 38              # sai khác màu tối đa so với màu nền để coi là nền
HOLE_MIN = 400           # lỗ nền kẹp kín (--holes) phải đủ lớn (px ở ảnh gốc)


def pascal(eid):
    return "".join(w.capitalize() for w in eid.split("_"))


def remove_bg(im, tol=BG_TOL, hole_tol=0):
    """Flood-fill từ mọi pixel mép có màu gần màu nền (trung bình 4 góc) => alpha 0. Mép mềm: pixel sát nền giảm alpha."""
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    corners = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
    bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))

    def dist(c):
        return max(abs(c[0] - bg[0]), abs(c[1] - bg[1]), abs(c[2] - bg[2]))

    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        if dist(px[x, y]) > tol:
            continue
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                q.append((nx, ny))
    # lỗ nền bị kẹp kín (vd giữa 2 nhân vật đứng sát nhau): chỉ khi bật --holes <tol>. Vùng liền >= HOLE_MIN px
    # gần đúng màu nền => xoá. TẮT mặc định vì da/lông xám nhạt của nhân vật dễ bị ăn thủng.
    for sy in range(h):
        for sx in range(w):
            i = sy * w + sx
            if not hole_tol or seen[i] or px[sx, sy][3] == 0 or dist(px[sx, sy]) > hole_tol:
                continue
            comp, q2 = [], deque([(sx, sy)])
            seen[i] = 1
            while q2:
                x, y = q2.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    j = ny * w + nx
                    if 0 <= nx < w and 0 <= ny < h and not seen[j] and px[nx, ny][3] and dist(px[nx, ny]) <= hole_tol:
                        seen[j] = 1
                        q2.append((nx, ny))
            if len(comp) >= HOLE_MIN:
                for x, y in comp:
                    px[x, y] = (0, 0, 0, 0)
    # mép mềm: pixel đặc kề nền mà màu còn gần nền thì giảm alpha (bớt viền xám/xanh)
    out = im.copy()
    op = out.load()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if any(px[x + dx, y + dy][3] == 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                d = dist((r, g, b))
                if d < tol * 2.5:
                    op[x, y] = (r, g, b, int(255 * max(0.0, (d - tol) / (tol * 1.5))))
    return out


def strip_shadow(im, band=0.22, sat_max=14, lum_min=90):
    """Xoá bóng đổ xám AI vẽ dưới chân (game tự vẽ bóng): flood-fill từ vùng đã trong suốt, chỉ đi qua pixel
    xám trung tính (ít bão hoà) nằm trong dải đáy `band` của ảnh. Viền nâu/da hồng chặn lại nên không ăn vào nhân vật."""
    w, h = im.size
    px = im.load()
    bb = im.getchannel("A").getbbox()
    if bb is None:
        return im
    y0 = int(bb[3] - (bb[3] - bb[1]) * band)    # dải đáy của phần có hình (không phải của cả ảnh)

    def neutral(c):
        return c[3] > 0 and max(c[:3]) - min(c[:3]) <= sat_max and sum(c[:3]) / 3 >= lum_min

    seen = bytearray(w * h)
    q = deque((x, y) for y in range(y0, h) for x in range(w) if px[x, y][3] == 0)
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if not (0 <= nx < w and y0 <= ny < h) or seen[ny * w + nx]:
                continue
            seen[ny * w + nx] = 1
            if neutral(px[nx, ny]):
                px[nx, ny] = (0, 0, 0, 0)
                q.append((nx, ny))
    return im


def drop_specks(im, min_px=200, edge_frac=0.03):
    """Xoá cụm điểm rời: nhỏ hơn min_px (bụi bóng, nhiễu), hoặc chạm mép ô mà nhỏ hơn edge_frac x cụm lớn nhất
    (mẩu khói/hiệu ứng của khung bên cạnh bị cắt sang). Giữ đạo cụ rời lớn (gió, bỏng ngô...)."""
    w, h = im.size
    px = im.load()
    seen = bytearray(w * h)
    comps = []
    for sy in range(h):
        for sx in range(w):
            if seen[sy * w + sx] or px[sx, sy][3] == 0:
                continue
            comp, q = [], deque([(sx, sy)])
            seen[sy * w + sx] = 1
            edge = False
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                if x in (0, w - 1) or y in (0, h - 1):
                    edge = True
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny][3] > 0:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            comps.append((comp, edge))
    big = max((len(c) for c, _ in comps), default=0)
    for comp, edge in comps:
        if len(comp) < min_px or (edge and len(comp) < big * edge_frac):
            for x, y in comp:
                px[x, y] = (0, 0, 0, 0)
    return im


def body_center_x(cell):
    a = cell.getchannel("A")
    box = a.point(lambda v: 255 if v > 40 else 0).getbbox()
    x0, y0, x1, y1 = box
    hh = y1 - y0
    band = a.crop((x0, y0 + int(hh * 0.45), x1, y0 + int(hh * 0.80))).point(lambda v: 255 if v > 40 else 0)
    p = band.load()
    sx = n = 0
    for y in range(band.height):
        for x in range(band.width):
            if p[x, y]:
                sx += x
                n += 1
    return x0 + (sx / n if n else (x1 - x0) / 2)


GD_TMPL = '''extends "res://assets/enemies/chuot_tieu_yeu/chuot_tieu_yeu.gd"
## Quái "{name}" - sinh bởi tools/build_enemy_run.py. Dùng nguyên logic Chuột Tiểu Yêu, chỉ khác sprite.
## Sheet {n} khung, vẽ sẵn NHÌN TRÁI => không lật.


func _init() -> void:
	display_height = {height}
	hit_radius = {hit}
	sheet_frames = {n}
	sheet_faces_right = false
	die_frame = {die}
'''

TSCN_TMPL = '''[gd_scene format=3]

[ext_resource type="Script" path="res://assets/enemies/{eid}/{eid}.gd" id="1_script"]
[ext_resource type="Texture2D" path="res://assets/enemies/{eid}/CHAR_{P}_Run_v01.png" id="2_tex"]

[node name="{P}" type="Node2D"]
script = ExtResource("1_script")

[node name="Shadow" type="Polygon2D" parent="."]

[node name="Rig" type="Node2D" parent="."]

[node name="Body" type="Node2D" parent="Rig"]

[node name="Sprite" type="Sprite2D" parent="Rig/Body"]
texture_filter = 5
texture = ExtResource("2_tex")
hframes = {n}
'''


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("enemy_id")
    ap.add_argument("sheet")
    ap.add_argument("--bg", choices=["gray", "green", "alpha"], default="gray")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--rows", type=int, default=1)
    ap.add_argument("--height", type=float, default=196.0, help="chiều cao hiển thị trong game (px)")
    ap.add_argument("--hit", type=float, default=56.0, help="hit_radius (px)")
    ap.add_argument("--scale", type=float, default=0.5, help="thu nhỏ khung khi xuất cho game")
    ap.add_argument("--holes", type=int, default=0, metavar="TOL",
                    help="xoá cả lỗ nền bị kẹp kín (2 nhân vật sát nhau), TOL ~10; kiểm tra lại ảnh REF sau khi bật")
    ap.add_argument("--shadow-band", type=float, default=0.22, help="phần đáy (theo chiều cao hình) quét bóng xám; 1.0 = cả ô (nhóm nhiều nhân vật có bóng lơ lửng)")
    ap.add_argument("--shadow-sat", type=int, default=14, help="độ bão hoà tối đa của bóng xám (bóng hơi ngả màu thì tăng lên ~28)")
    ap.add_argument("--keep-shadow", action="store_true", help="giữ bóng đổ vẽ sẵn (mặc định xoá, game tự vẽ bóng)")
    a = ap.parse_args()

    eid, P = a.enemy_id, pascal(a.enemy_id)
    out_dir = os.path.join(ROOT, "assets", "enemies", eid)
    src_dir = os.path.join(out_dir, "source")
    os.makedirs(src_dir, exist_ok=True)
    raw = Image.open(a.sheet).convert("RGBA")
    raw.save(os.path.join(src_dir, f"SRC_{P}_RunSheet_v01.png"))
    # source/ không cho Godot import
    open(os.path.join(src_dir, ".gdignore"), "a").close()

    sheet = raw if a.bg == "alpha" else remove_bg(raw, hole_tol=a.holes)
    cw, ch = sheet.width / a.cols, sheet.height / a.rows
    cells, info = [], []
    for r in range(a.rows):
        for c in range(a.cols):
            cell = sheet.crop((round(c * cw), round(r * ch), round((c + 1) * cw), round((r + 1) * ch)))
            if not a.keep_shadow:
                cell = strip_shadow(cell, band=a.shadow_band, sat_max=a.shadow_sat)          # theo từng ô: sheet 2x2 có bóng ở giữa ảnh
            cell = drop_specks(cell)
            bb = cell.getchannel("A").point(lambda v: 255 if v > 10 else 0).getbbox()
            if bb is None:
                raise SystemExit(f"Khung {len(cells) + 1} trống - kiểm tra --cols/--rows hoặc --bg")
            cells.append(cell)
            info.append((bb, body_center_x(cell)))
            print("khung", len(cells), "bbox", bb)

    ground = max(bb[3] for bb, _ in info)
    half = max(max(px - bb[0] for bb, px in info), max(bb[2] - px for bb, px in info)) + PAD
    fw, fh = round(half * 2), round(max(ground - bb[1] for bb, _ in info) + PAD)
    n = len(cells)
    gw, gh = round(fw * a.scale), round(fh * a.scale)
    game = Image.new("RGBA", (gw * n, gh))
    for i, (cell, (bb, px)) in enumerate(zip(cells, info)):
        frame = Image.new("RGBA", (fw, fh))
        frame.paste(cell, (round(fw / 2 - px), round(fh - ground)), cell)
        game.paste(frame.resize((gw, gh), Image.LANCZOS), (i * gw, 0))
    game.save(os.path.join(out_dir, f"CHAR_{P}_Run_v01.png"))
    with open(os.path.join(out_dir, f"DATA_{P}_Run_v01.json"), "w") as fp:
        json.dump({"frames": n, "frame_size": [gw, gh], "fps": FPS, "faces": "left", "pivot": "bottom_center"}, fp, indent=2)

    gd = os.path.join(out_dir, f"{eid}.gd")
    if not os.path.exists(gd):
        with open(gd, "w", encoding="utf-8") as fp:
            fp.write(GD_TMPL.format(name=eid, height=a.height, hit=a.hit, n=n, die=min(3, n - 1)))
    tscn = os.path.join(out_dir, f"{eid}.tscn")
    if not os.path.exists(tscn):
        with open(tscn, "w", encoding="utf-8") as fp:
            fp.write(TSCN_TMPL.format(eid=eid, P=P, n=n))

    ref = Image.new("RGB", (gw * n, gh), (46, 40, 62))
    d = ImageDraw.Draw(ref)
    for i in range(n):
        f = game.crop((i * gw, 0, (i + 1) * gw, gh))
        ref.paste(f, (i * gw, 0), f)
        d.line((i * gw, gh - 1, (i + 1) * gw, gh - 1), fill=(60, 220, 120))
        d.line((i * gw + gw // 2, 0, i * gw + gw // 2, gh), fill=(240, 70, 70))
        d.rectangle((i * gw, 0, (i + 1) * gw - 1, gh - 1), outline=(90, 84, 110))
    os.makedirs(os.path.join(ROOT, "exports"), exist_ok=True)
    ref.save(os.path.join(ROOT, "exports", f"REF_{P}_Run_v01.png"))
    print("ok", game.size, "khung", gw, "x", gh, "->", out_dir)


if __name__ == "__main__":
    main()
