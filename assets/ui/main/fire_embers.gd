class_name FireEmbers
extends Node2D
## Tàn lửa bay lên từ các đám lửa của một lớp parallax cuộn ngang.
## Emitter bám theo texture của lớp: toạ độ trên tile -> màn hình = x_tile - pha_cuộn (px), lặp theo tile_w.
## Tile là [ảnh | ảnh lật gương] nên mỗi đám lửa có thêm bản đối xứng tại x' = tile_w - x.

const WRAP_MARGIN := 240.0     # emitter ra xa mép màn hình hơn mức này mới nhảy vòng (tàn lửa còn sống không bị giật)

var _tile_w := 1882.0
var _view_w := 941.0
var _emitters: Array = []      # mỗi phần tử: { node, x_tile, half_w }
var _soft_dot: Texture2D


## spots: mảng [x, y, rộng, cao, số pixel lửa] trong toạ độ ảnh gốc (nửa trái của tile).
func setup(spots: Array, tile_w: float, view_w: float) -> void:
	_tile_w = tile_w
	_view_w = view_w
	_soft_dot = _make_soft_dot()
	for s in spots:
		var x: float = s[0]
		var power: float = s[4]
		_add_emitter(x, s, power)
		_add_emitter(tile_w - x, s, power)   # bản lật gương
	set_phase(0.0)


func _add_emitter(x_tile: float, s: Array, power: float) -> void:
	var p := CPUParticles2D.new()
	p.position.y = s[1]
	p.local_coords = true                     # tàn lửa trôi cùng lớp nền
	p.texture = _soft_dot
	p.amount = clampi(int(power / 900.0), 4, 22)
	p.lifetime = 1.9
	p.lifetime_randomness = 0.5
	p.preprocess = 1.5                        # vào cảnh là đã có tàn lửa sẵn
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(float(s[2]) * 0.5, float(s[3]) * 0.5)
	p.direction = Vector2(0, -1)
	p.spread = 32.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 150.0
	p.gravity = Vector2(0, -25)
	p.damping_min = 8.0
	p.damping_max = 25.0
	p.tangential_accel_min = -40.0
	p.tangential_accel_max = 40.0
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.40
	p.color_ramp = _make_ramp()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	add_child(p)
	_emitters.append({"node": p, "x_tile": x_tile, "half_w": float(s[2]) * 0.5})


## phase_px: quãng đường lớp đã cuộn (px, cộng dồn). Gọi mỗi khung hình.
func set_phase(phase_px: float) -> void:
	var shift := fposmod(phase_px, _tile_w)
	for e in _emitters:
		var node: CPUParticles2D = e.node
		var x := fposmod(float(e.x_tile) - shift + WRAP_MARGIN, _tile_w) - WRAP_MARGIN
		node.position.x = x
		node.emitting = x > -float(e.half_w) - 160.0 and x < _view_w + float(e.half_w) + 160.0


func _make_ramp() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.85, 0.40, 0.0),
		Color(1.0, 0.80, 0.30, 0.95),
		Color(1.0, 0.38, 0.08, 0.75),
		Color(0.75, 0.10, 0.05, 0.0),
	])
	return g


func _make_soft_dot() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t
