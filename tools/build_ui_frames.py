"""Dựng bộ khung viền UI (vàng kim kiểu Tây Du) cho màn hình chính -> assets/ui/main/frames/.

Chạy: python3 -I tools/build_ui_frames.py
Nguồn: assets/ui/main/source/SRC_UI_FrameRef_v01.png (mockup 992x1585, người dùng gửi 2026-12-17).

Hai nhóm khung:
  1. TRÍCH TỪ MOCKUP (khung cầu kỳ, có hoa văn): panel dưới, ruy băng tiêu đề, bảng chương, bảng tên, thanh menu.
     Tách khung bằng "độ vàng" (HSV) + thành phần liên thông + lấp lỗ nhỏ, rồi ghép 9-slice từ 4 góc và 4 dải thẳng.
     Chữ / icon trong mockup nằm ở vùng giữa nên không lọt vào khung (góc + dải được lấy ở chỗ sạch).
  2. VẼ BẰNG CODE (khung đơn giản lặp lại nhiều): pill, thẻ tướng, nút xanh/đỏ/tím, vòng kỹ năng, khung avatar, nhãn menu.
     Vẽ 4x rồi thu nhỏ để mượt, viền ngoài nâu đậm (không đen thuần), vành vàng chuyển sắc.
Tất cả xuất ở đúng kích thước canvas 941x1672 (mockup được thu 941/992).
"""
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets/ui/main/source/SRC_UI_FrameRef_v01.png")
OUT = os.path.join(ROOT, "assets/ui/main/frames")
K = 941.0 / 992.0          # mockup -> canvas

OUTLINE = (58, 28, 14)     # nâu đậm #3a1c0e
GOLD_HI = (255, 236, 150)
GOLD_MID = (247, 178, 32)
GOLD_LO = (176, 98, 12)


# ---------------------------------------------------------------- phần 1: trích từ mockup
def gold_mask(img: Image.Image) -> Image.Image:
	"""Mặt nạ 0/255 cho pixel vàng/cam bão hoà (vành khung). Không lấy đỏ: tránh dính lửa/ruy băng nền."""
	h, s, v = img.convert("HSV").split()
	mh = h.point(lambda x: 255 if x <= 44 else 0)
	ms = s.point(lambda x: 255 if x >= 105 else 0)
	mv = v.point(lambda x: 255 if x >= 90 else 0)
	return ImageChops.multiply(ImageChops.multiply(mh, ms), mv)


def component_from_seed(mask: Image.Image, seed: tuple) -> Image.Image:
	"""Giữ thành phần liên thông (sau khi nở 1px để nối khe) chứa điểm seed."""
	w, h = mask.size
	dil = mask.filter(ImageFilter.MaxFilter(3))
	px = dil.load()
	sx, sy = seed
	# tìm pixel vàng gần seed nhất
	found = None
	for r in range(0, 30):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				x, y = sx + dx, sy + dy
				if 0 <= x < w and 0 <= y < h and px[x, y]:
					found = (x, y)
					break
			if found:
				break
		if found:
			break
	if not found:
		sys.exit("không tìm thấy vàng gần seed %s" % (seed,))
	seen = bytearray(w * h)
	stack = [found]
	seen[found[1] * w + found[0]] = 1
	while stack:
		x, y = stack.pop()
		for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny]:
				seen[ny * w + nx] = 1
				stack.append((nx, ny))
	out = Image.frombytes("L", (w, h), bytes(255 if b else 0 for b in seen))
	return out


def fill_interior(img: Image.Image, top: tuple, bottom: tuple) -> Image.Image:
	"""Tô nền chuyển sắc dọc vào phần LÒNG khung (vùng trong suốt không thông ra ngoài viền ảnh).
	Nhờ vậy chữ/icon/nội dung của mockup bị thay bằng nền sạch, còn hình dạng bảng (đầu nhọn...) được giữ."""
	w, h = img.size
	a = img.getchannel("A").load()
	outside = bytearray(w * h)
	stack = []
	for x in range(w):
		for y in (0, h - 1):
			if a[x, y] < 100 and not outside[y * w + x]:
				outside[y * w + x] = 1
				stack.append((x, y))
	for y in range(h):
		for x in (0, w - 1):
			if a[x, y] < 100 and not outside[y * w + x]:
				outside[y * w + x] = 1
				stack.append((x, y))
	while stack:
		x, y = stack.pop()
		for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if 0 <= nx < w and 0 <= ny < h and not outside[ny * w + nx] and a[nx, ny] < 100:
				outside[ny * w + nx] = 1
				stack.append((nx, ny))
	# vùng lòng = alpha thấp mà không thuộc "ngoài"; nở 2px để nền chui dưới mép vành (không hở viền)
	inner = Image.frombytes("L", (w, h), bytes(255 if (a[i % w, i // w] < 100 and not outside[i]) else 0 for i in range(w * h)))
	inner = inner.filter(ImageFilter.MaxFilter(5))
	bg = _grad(w, h, [(0, top), (1, bottom)])
	under = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	under.paste(bg, (0, 0), inner)
	under.alpha_composite(img)
	return under


def keyed(ref: Image.Image, box: tuple, seed: tuple, close: int = 7, erase: list = None, fill: tuple = None) -> Image.Image:
	"""Cắt vùng `box` của mockup thành RGBA: chỉ giữ khung nối với seed, lấp lỗ nhỏ, làm mềm mép.
	erase: các hình chữ nhật (toạ độ mockup) xoá khỏi mặt nạ trước khi tìm thành phần (bỏ icon dính vành).
	fill: (màu trên, màu dưới) tô lòng khung."""
	crop = ref.crop(box)
	m = gold_mask(crop)
	if erase:
		d = ImageDraw.Draw(m)
		for (ex0, ey0, ex1, ey1) in erase:
			d.rectangle((ex0 - box[0], ey0 - box[1], ex1 - box[0], ey1 - box[1]), fill=0)
	comp = component_from_seed(m, (seed[0] - box[0], seed[1] - box[1]))
	region = ImageChops.multiply(comp.filter(ImageFilter.MaxFilter(3)), Image.new("L", crop.size, 255))
	# đóng (nở rồi co) để lấp các nét tối trong vành vàng
	region = region.filter(ImageFilter.MaxFilter(close)).filter(ImageFilter.MinFilter(close))
	alpha = region.filter(ImageFilter.GaussianBlur(0.8))
	alpha = alpha.point(lambda a: 0 if a < 60 else min(255, int((a - 60) * 255 / 150)))
	out = crop.convert("RGBA")
	out.putalpha(alpha)
	if fill:
		out = fill_interior(out, fill[0], fill[1])
	return out


def scale_to_canvas(img: Image.Image) -> Image.Image:
	return img.resize((max(1, round(img.width * K)), max(1, round(img.height * K))), Image.LANCZOS)


def nine_slice(k: Image.Image, box: tuple, m: tuple, strip_x: int, strip_y: int, mirror_right: bool = False) -> Image.Image:
	"""Ghép 9-slice từ ảnh đã tách `k` (toạ độ mockup). m=(l,t,r,b). Tâm trong suốt.
	strip_x / strip_y: nơi lấy dải thẳng (toạ độ mockup) ở chỗ sạch. mirror_right: góc phải = lật góc trái."""
	l, t, r, b = m
	x0, y0, x1, y1 = box
	W, H = x1 - x0, y1 - y0
	S = 8
	out = Image.new("RGBA", (l + S + r, t + S + b), (0, 0, 0, 0))
	sx, sy = strip_x - x0, strip_y - y0

	def paste(img, pos):
		out.alpha_composite(img, pos)

	tl = k.crop((0, 0, l, t))
	bl = k.crop((0, H - b, l, H))
	if mirror_right:
		tr = tl.transpose(Image.FLIP_LEFT_RIGHT)
		br = bl.transpose(Image.FLIP_LEFT_RIGHT)
	else:
		tr = k.crop((W - r, 0, W, t))
		br = k.crop((W - r, H - b, W, H))
	paste(tl, (0, 0))
	paste(tr, (l + S, 0))
	paste(bl, (0, t + S))
	paste(br, (l + S, t + S))
	top = k.crop((sx, 0, sx + 1, t)).resize((S, t), Image.NEAREST)
	bot = k.crop((sx, H - b, sx + 1, H)).resize((S, b), Image.NEAREST)
	lef = k.crop((0, sy, l, sy + 1)).resize((l, S), Image.NEAREST)
	rig = (lef.transpose(Image.FLIP_LEFT_RIGHT) if mirror_right else k.crop((W - r, sy, W, sy + 1)).resize((r, S), Image.NEAREST))
	out.paste(k.crop((sx, sy, sx + 1, sy + 1)).resize((S, S), Image.NEAREST), (l, t))   # tâm = màu lòng khung
	paste(top, (l, 0))
	paste(bot, (l, t + S))
	paste(lef, (0, t))
	paste(rig, (l + S, t))
	return out


def cap_strip(k: Image.Image, box: tuple, cap_w: int, strip_x: int, from_right: bool = False) -> Image.Image:
	"""Ruy băng/bảng ngang: [cap trái | dải co giãn 8px | cap phải]. Đối xứng: cap còn lại là bản lật.
	from_right=True: lấy cap phải thật, cap trái = lật (dùng khi đầu trái bị avatar che)."""
	x0, y0, x1, y1 = box
	W, H = x1 - x0, y1 - y0
	S = 8
	if from_right:
		right = k.crop((W - cap_w, 0, W, H))
		left = right.transpose(Image.FLIP_LEFT_RIGHT)
	else:
		left = k.crop((0, 0, cap_w, H))
		right = left.transpose(Image.FLIP_LEFT_RIGHT)
	mid = k.crop((strip_x - x0, 0, strip_x - x0 + 1, H)).resize((S, H), Image.NEAREST)
	out = Image.new("RGBA", (cap_w * 2 + S, H), (0, 0, 0, 0))
	out.alpha_composite(left, (0, 0))
	out.alpha_composite(mid, (cap_w, 0))
	out.alpha_composite(right, (cap_w + S, 0))
	return out


# ---------------------------------------------------------------- phần 2: vẽ bằng code
SS = 4


def _grad(w, h, stops):
	"""Dải chuyển sắc dọc: stops = [(t, (r,g,b)), ...] t trong [0,1]."""
	img = Image.new("RGBA", (w, h))
	px = img.load()
	for y in range(h):
		t = y / max(1, h - 1)
		for i in range(len(stops) - 1):
			t0, c0 = stops[i]
			t1, c1 = stops[i + 1]
			if t0 <= t <= t1:
				f = (t - t0) / max(1e-6, t1 - t0)
				c = tuple(int(c0[j] + (c1[j] - c0[j]) * f) for j in range(3))
				break
		else:
			c = stops[-1][1]
		for x in range(w):
			px[x, y] = c + (255,)
	return img


def rounded_frame(w, h, radius, rim, fill_stops, rim_stops=None, shape="round", inner_line=True):
	"""Khung bo góc: viền ngoài nâu, vành vàng chuyển sắc dày `rim`, đường tối mảnh, nền `fill_stops`.
	fill_stops=None -> tâm trong suốt (chỉ vẽ vành)."""
	rim_stops = rim_stops or [(0, GOLD_HI), (0.45, GOLD_MID), (1, GOLD_LO)]
	W, H, R = w * SS, h * SS, radius * SS

	def mask(inset, rad):
		m = Image.new("L", (W, H), 0)
		d = ImageDraw.Draw(m)
		box = (inset, inset, W - 1 - inset, H - 1 - inset)
		if shape == "ellipse":
			d.ellipse(box, fill=255)
		else:
			d.rounded_rectangle(box, radius=max(0, rad), fill=255)
		return m

	out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	o = 0
	out.paste(Image.new("RGBA", (W, H), OUTLINE + (255,)), (0, 0), mask(o, R))
	o1 = 2 * SS
	out.paste(_grad(W, H, rim_stops), (0, 0), mask(o1, R - o1))
	o2 = o1 + rim * SS
	if inner_line:
		out.paste(Image.new("RGBA", (W, H), (96, 46, 14, 255)), (0, 0), mask(o2, R - o2))
		o3 = o2 + 2 * SS
	else:
		o3 = o2
	if fill_stops is None:
		hole = mask(o3, R - o3)
		a = out.getchannel("A")
		a = ImageChops.subtract(a, hole)
		out.putalpha(a)
	else:
		out.paste(_grad(W, H, fill_stops), (0, 0), mask(o3, R - o3))
		# ánh sáng mảnh phía trên lòng khung
		hl = Image.new("RGBA", (W, H), (255, 255, 255, 0))
		hd = ImageDraw.Draw(hl)
		hd.rounded_rectangle((o3 + 2 * SS, o3 + SS, W - o3 - 2 * SS, o3 + 3 * SS), radius=SS, fill=(255, 255, 255, 40))
		out.alpha_composite(hl)
	return out.resize((w, h), Image.LANCZOS)


def three_slice_h(img: Image.Image, cap: int) -> Image.Image:
	"""Rút gọn ảnh khung ngang rộng thành [cap | 8px | cap] cho 9-slice (tiết kiệm texture)."""
	w, h = img.size
	out = Image.new("RGBA", (cap * 2 + 8, h), (0, 0, 0, 0))
	out.alpha_composite(img.crop((0, 0, cap, h)), (0, 0))
	out.alpha_composite(img.crop((cap, 0, cap + 8, h)), (cap, 0))
	out.alpha_composite(img.crop((w - cap, 0, w, h)), (cap + 8, 0))
	return out


def nine_from_rounded(frame_fn, cap: int, h: int):
	big = frame_fn(cap * 2 + 8, h)
	return big


def save(img: Image.Image, name: str) -> None:
	os.makedirs(OUT, exist_ok=True)
	p = os.path.join(OUT, name)
	img.save(p)
	print("ghi", os.path.relpath(p, ROOT), img.size)


def main() -> None:
	ref = Image.open(SRC).convert("RGB")

	# ===== 1. trích từ mockup =====
	# -- panel dưới: góc có hoa văn xoắn + 4 rail thẳng
	plum = [(0, (92, 40, 96)), (1, (52, 22, 64))]
	pbox = (8, 1000, 984, 1372)
	pk = keyed(ref, pbox, (21, 1230), fill=((86, 38, 92), (62, 28, 72)))
	panel = nine_slice(pk, pbox, (136, 98, 136, 64), strip_x=180, strip_y=1235)
	save(scale_to_canvas(panel), "UI_Frame_Panel_v01.png")

	# -- ruy băng tiêu đề: chỉ lấy vành vàng, lòng tô đỏ chuyển sắc (chữ trong mockup bị thay bằng nền sạch)
	bbox = (248, 1002, 744, 1092)
	bk = keyed(ref, bbox, (300, 1045), close=5, erase=[(330, 1018, 662, 1072)], fill=((236, 70, 44), (150, 28, 30)))
	ban = cap_strip(bk, bbox, 88, 326)
	ban = ban.crop((16, 0, ban.width - 16, ban.height))   # bỏ phần đuôi ruy băng thò ra hai đầu
	save(scale_to_canvas(ban), "UI_Frame_Banner_v01.png")

	# -- bảng chương (đầu nhọn, 2 hoa văn dưới)
	sbox = (598, 14, 952, 116)
	sk = keyed(ref, sbox, (660, 100), close=5, erase=[(680, 26, 880, 78)], fill=((84, 36, 90), (46, 20, 60)))
	save(scale_to_canvas(cap_strip(sk, sbox, 135, 750)), "UI_Frame_Stage_v01.png")

	# -- bảng tên: đầu phải nhọn là thật, đầu trái ẩn sau avatar nên lật từ phải
	nbox = (150, 16, 580, 114)
	nk = keyed(ref, nbox, (400, 22), close=5, fill=((84, 36, 90), (46, 20, 60)))
	save(scale_to_canvas(cap_strip(nk, nbox, 70, 480, from_right=True)), "UI_Frame_NamePlate_v01.png")

	# -- thanh menu dưới: vẽ bằng code (bản cắt bị icon/nhãn dính vành), vành vàng dày, nền tím mận đậm
	save(rounded_frame(120, 110, 38, 7, [(0, (78, 30, 72)), (1, (50, 18, 56))]), "UI_Frame_NavBar_v01.png")

	# ===== 2. vẽ bằng code =====
	plum = [(0, (92, 40, 96)), (1, (52, 22, 64))]
	maroon = [(0, (120, 38, 36)), (1, (70, 20, 28))]
	# pill tài nguyên / thanh EXP nền: cao 56
	pill = rounded_frame(76, 56, 28, 4, plum)
	save(pill, "UI_Frame_Pill_v01.png")
	# pill mảnh (thanh EXP): cao 30, vành mỏng
	save(rounded_frame(48, 30, 15, 3, [(0, (40, 22, 60)), (1, (30, 18, 50))]), "UI_Frame_Bar_v01.png")
	# thẻ tướng: bo 26, vành dày
	save(rounded_frame(70, 70, 26, 5, plum), "UI_Frame_Card_v01.png")
	# nút bấm: xanh lá / đỏ / tím (vành vàng nhạt mảnh)
	light_rim = [(0, (255, 244, 190)), (0.5, (255, 214, 100)), (1, (214, 150, 40))]
	save(rounded_frame(60, 44, 22, 3, [(0, (110, 235, 100)), (0.5, (60, 200, 70)), (1, (30, 140, 50))], light_rim, inner_line=False), "UI_Frame_BtnGreen_v01.png")
	save(rounded_frame(60, 44, 22, 3, [(0, (255, 110, 80)), (0.5, (226, 52, 38)), (1, (158, 26, 24))], light_rim, inner_line=False), "UI_Frame_BtnRed_v01.png")
	save(rounded_frame(60, 44, 22, 3, [(0, (150, 120, 190)), (0.5, (112, 84, 150)), (1, (74, 52, 108))], light_rim, inner_line=False), "UI_Frame_BtnPurple_v01.png")
	# nhãn menu: pill nâu đỏ, vành vàng
	save(rounded_frame(76, 48, 24, 4, maroon), "UI_Frame_NavLabel_v01.png")
	# nhãn menu nút giữa (đỏ cam sáng)
	save(rounded_frame(76, 52, 26, 4, [(0, (255, 120, 60)), (0.5, (226, 60, 36)), (1, (160, 30, 26))]), "UI_Frame_NavLabelCenter_v01.png")
	# khung avatar vuông bo (tâm trong suốt) 136x136
	save(rounded_frame(136, 136, 34, 8, None), "UI_Frame_Avatar_v01.png")
	# vòng kỹ năng (tròn, tâm tối) 84x84 sẵn / mờ khi hồi chiêu
	save(rounded_frame(84, 84, 42, 5, [(0, (70, 40, 90)), (1, (34, 22, 56))], shape="ellipse"), "UI_Frame_SkillRing_v01.png")
	save(rounded_frame(84, 84, 42, 5, [(0, (60, 52, 74)), (1, (36, 30, 50))], [(0, (190, 170, 150)), (1, (110, 90, 80))], shape="ellipse"), "UI_Frame_SkillRingCd_v01.png")
	# huy hiệu tròn đỏ cho badge thông báo 40x40
	save(rounded_frame(44, 44, 22, 3, [(0, (255, 100, 80)), (1, (190, 30, 30))], light_rim, shape="ellipse", inner_line=False), "UI_Frame_Badge_v01.png")


if __name__ == "__main__":
	main()
