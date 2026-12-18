extends Control
## Vòng lửa nhỏ chạy quanh viền nút AUTO (hình viên thuốc bo tròn). Bật AUTO thì hiện + quay, tắt thì ẩn (không tốn _process).
## Mỗi ngọn lửa = đầu sáng + đuôi các chấm mờ dần phía sau, lệch ra ngoài theo pháp tuyến và rung nhẹ để giống lửa liếm quanh viền.
## Vẽ bằng _draw (cộng sáng), không cần texture ngoài. Thêm làm con của nút, đè lên chữ.

const FLAMES := 3                 # số ngọn lửa, chia đều quanh viền
const TRAIL := 12                 # số chấm đuôi mỗi ngọn
const TRAIL_LEN := 46.0           # độ dài đuôi (px dọc viền)
const LAP_TIME := 1.7             # giây / vòng
const HEAD_R := 7.0               # bán kính chấm đầu (px)

var inset := 2.0                  # lùi vào so với mép nút (px): lửa bám đúng đường viền
var radius := 22.0                # bo góc của viền
var _t := 0.0
var _dot: Texture2D
var _seed := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	_dot = _make_dot()
	for i in FLAMES:
		_seed.append(randf() * TAU)
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var perim := _perimeter()
	for f in FLAMES:
		var head_s := fposmod(_t / LAP_TIME + float(f) / FLAMES, 1.0) * perim
		var ph: float = _seed[f]
		for i in TRAIL:
			var k := float(i) / float(TRAIL - 1)               # 0 = đầu, 1 = chóp đuôi
			var pn := _at(fposmod(head_s - k * TRAIL_LEN, perim))
			var flick := sin(_t * 17.0 + ph + k * 6.0) * 0.5 + 0.5
			var out := 0.0 + k * 3.5 + flick * 1.8             # đuôi bốc ra ngoài như ngọn lửa
			var p: Vector2 = pn[0] + pn[1] * out
			var r := HEAD_R * (1.0 - k * 0.72) * (0.85 + flick * 0.3)
			draw_texture_rect(_dot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, _color(k, flick))


## k = 0 (đầu) trắng-vàng -> cam -> đỏ sẫm ở chóp đuôi, mờ dần.
func _color(k: float, flick: float) -> Color:
	var a := minf(1.0, (1.0 - k) * (1.0 + flick * 0.3))
	if k < 0.25:
		return Color(1.0, 0.78, 0.24, a)
	if k < 0.6:
		return Color(1.0, 0.45, 0.08, a)
	return Color(0.85, 0.16, 0.04, a * 0.9)


# ---------------------------------------------------------------- đường chạy: hình viên thuốc bo góc

func _rect() -> Rect2:
	return Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)


func _perimeter() -> float:
	var rc := _rect()
	var r := minf(radius, minf(rc.size.x, rc.size.y) * 0.5)
	return 2.0 * (rc.size.x - 2.0 * r) + 2.0 * (rc.size.y - 2.0 * r) + TAU * r


## Điểm + pháp tuyến hướng ra ngoài tại quãng đường s (px) tính từ giữa cạnh trên, đi theo chiều kim đồng hồ.
func _at(s: float) -> Array:
	var rc := _rect()
	var r := minf(radius, minf(rc.size.x, rc.size.y) * 0.5)
	var sx := rc.size.x - 2.0 * r
	var sy := rc.size.y - 2.0 * r
	var arc := PI * 0.5 * r
	var half := sx * 0.5
	s = fposmod(s, _perimeter())
	# 8 đoạn: nửa cạnh trên phải, cung trên-phải, cạnh phải, cung dưới-phải, cạnh dưới, cung dưới-trái, cạnh trái, cung trên-trái, nửa cạnh trên trái
	var tl := rc.position + Vector2(r, r)
	var tr := rc.position + Vector2(rc.size.x - r, r)
	var br := rc.position + Vector2(rc.size.x - r, rc.size.y - r)
	var bl := rc.position + Vector2(r, rc.size.y - r)
	var mid_x := rc.position.x + rc.size.x * 0.5
	if s < half:
		return [Vector2(mid_x + s, rc.position.y), Vector2.UP]
	s -= half
	if s < arc:
		return _arc(tr, r, -PI * 0.5 + s / r)
	s -= arc
	if s < sy:
		return [Vector2(rc.end.x, tr.y + s), Vector2.RIGHT]
	s -= sy
	if s < arc:
		return _arc(br, r, s / r)
	s -= arc
	if s < sx:
		return [Vector2(br.x - s, rc.end.y), Vector2.DOWN]
	s -= sx
	if s < arc:
		return _arc(bl, r, PI * 0.5 + s / r)
	s -= arc
	if s < sy:
		return [Vector2(rc.position.x, bl.y - s), Vector2.LEFT]
	s -= sy
	if s < arc:
		return _arc(tl, r, PI + s / r)
	s -= arc
	return [Vector2(tl.x + s, rc.position.y), Vector2.UP]


func _arc(center: Vector2, r: float, ang: float) -> Array:
	var n := Vector2(cos(ang), sin(ang))
	return [center + n * r, n]


func _make_dot() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t
