extends Node2D
## Thanh máu nhỏ gắn trên đầu quái (dùng chung cho mọi enemy). Vẽ bằng _draw, không có node con => rẻ khi có nhiều quái.
##   - nền + viền nâu đậm, phần máu đỏ, "vệt mất máu" vàng kem tụt dần phía sau (cho thấy vừa mất bao nhiêu)
##   - gốc (0,0) = giữa thanh; đặt node ở trên đầu quái
## Dùng: bar.setup(width); bar.set_ratio(0.6)  (animate=true mặc định); bar.reset() khi tái sử dụng từ pool.

const C_OUTLINE := Color("3a1c0e")
const C_BACK := Color("2e1b3b")
const C_FILL := Color("e8412f")
const C_FILL_LIGHT := Color("ff7a52")
const C_CHIP := Color("ffe9a8")

@export var bar_width := 92.0
@export var bar_height := 13.0
@export var border := 3.0
@export var chip_delay := 0.18       # giây giữ nguyên vệt vàng trước khi tụt
@export var chip_speed := 1.6        # tụt bao nhiêu "toàn thanh" mỗi giây

var _ratio := 1.0
var _chip := 1.0
var _hold := 0.0
var _back_box: StyleBoxFlat
var _fill_box: StyleBoxFlat
var _chip_box: StyleBoxFlat


func _ready() -> void:
	_back_box = _box(C_BACK, C_OUTLINE, border)
	_fill_box = _box(C_FILL, C_FILL, 0)
	_chip_box = _box(C_CHIP, C_CHIP, 0)
	set_process(false)


func setup(width: float) -> void:
	bar_width = width
	queue_redraw()


func reset() -> void:
	_ratio = 1.0
	_chip = 1.0
	_hold = 0.0
	visible = true
	set_process(false)
	queue_redraw()


func set_ratio(r: float, animate: bool = true) -> void:
	r = clampf(r, 0.0, 1.0)
	if r < _ratio and animate:
		_hold = chip_delay
		set_process(true)
	else:
		_chip = r
	_ratio = r
	queue_redraw()


func _process(delta: float) -> void:
	if _hold > 0.0:
		_hold -= delta
		return
	_chip = maxf(_ratio, _chip - chip_speed * delta)
	queue_redraw()
	if _chip <= _ratio:
		set_process(false)


func _draw() -> void:
	if _back_box == null:
		return
	var outer := Rect2(-bar_width * 0.5, -bar_height * 0.5, bar_width, bar_height)
	draw_style_box(_back_box, outer)
	var inner := outer.grow(-border)
	if _chip > 0.0:
		draw_style_box(_chip_box, Rect2(inner.position, Vector2(inner.size.x * _chip, inner.size.y)))
	if _ratio > 0.0:
		var fill := Rect2(inner.position, Vector2(maxf(inner.size.x * _ratio, 3.0), inner.size.y))
		draw_style_box(_fill_box, fill)
		# vệt sáng phía trên cho có khối
		draw_rect(Rect2(fill.position + Vector2(1, 0), Vector2(maxf(fill.size.x - 2.0, 0.0), 2.0)), Color(C_FILL_LIGHT, 0.9))


static func _box(bg: Color, edge: Color, w: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(int(w))
	s.set_corner_radius_all(6)
	s.anti_aliasing = true
	return s
