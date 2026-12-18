extends Control
## HUD trên cùng: avatar + tên + cấp + EXP, nhãn chương, 3 chip tài nguyên (Vàng / Ngọc Công Đức / Thể Lực).
## Dựng bằng code; gọi build(inset_top) rồi set_data(dict). Không có logic game.

signal plus_pressed(kind: String)   # "gold" | "merit" | "stamina"

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const UIFormat := preload("res://assets/ui/main/ui_format.gd")
const BounceButton := preload("res://assets/ui/main/bounce_button.gd")

const WIDTH := 941.0
const MARGIN := 24.0
const CHIP_W := 291.0
const CHIP_H := 58.0
const CHIP_GAP := 10.0

var _name: Label
var _level: Label
var _exp_bar: ProgressBar
var _exp_label: Label
var _stage_a: Label
var _stage_b: Label
var _values := {}                 # kind -> Label
var _chip_y := 0.0

## Chiều cao thực dùng cho bố cục (đã gồm inset tai thỏ)
var content_height := 0.0


func build(inset_top: float) -> void:
	for c in get_children():
		c.queue_free()
	var top := inset_top + 16.0
	content_height = top + 128.0 + CHIP_H + 20.0
	size = Vector2(WIDTH, content_height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# nền mờ dần để chữ đọc được trên nền phố
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(UIKit.C_NAVY, 0.92), Color(UIKit.C_NAVY, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var bgr := TextureRect.new()
	bgr.texture = gt
	bgr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bgr.size = size
	bgr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bgr)

	# --- avatar ---
	# tên + cấp + EXP nằm trên bảng tên (vẽ trước để avatar đè lên đầu trái của bảng)
	var plate_x := MARGIN + 92.0
	add_child(UIKit.framed(Rect2(plate_x, top + 2, 500, 112), "NamePlate", [66, 28, 66, 28]))
	add_child(UIKit.panel(Rect2(MARGIN + 4, top + 4, 108, 108), UIKit.box(UIKit.C_NAVY, UIKit.C_NAVY, 26, 0)))
	add_child(UIKit.icon("UI_Avatar_DuongTang_v01", Rect2(MARGIN + 6, top + 6, 104, 104)))
	add_child(UIKit.frame_image("Avatar", Rect2(MARGIN - 6, top - 6, 128, 128)))

	# --- tên + cấp + EXP ---
	var x := MARGIN + 150.0
	_name = UIKit.label("", 34, UIKit.C_TEXT)
	_name.position = Vector2(x, top + 8)
	_name.size = Vector2(360, 44)
	add_child(_name)
	var lv_bg := UIKit.framed(Rect2(x, top + 56, 112, 44), "BtnRed", 22)
	add_child(lv_bg)
	_level = UIKit.label("", 22, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
	_level.position = lv_bg.position
	_level.size = lv_bg.size
	add_child(_level)
	_exp_bar = UIKit.bar(Rect2(x + 124, top + 63, 262, 30), Color("4fd0ff"), 0.0)
	add_child(_exp_bar)
	_exp_label = UIKit.label("", 18, UIKit.C_TEXT, 4, HORIZONTAL_ALIGNMENT_CENTER)
	_exp_label.position = _exp_bar.position
	_exp_label.size = _exp_bar.size
	add_child(_exp_label)

	# --- nhãn chương (phải trên) ---
	var stage_rect := Rect2(WIDTH - MARGIN - 296, top - 2, 296, 112)
	add_child(UIKit.framed(stage_rect, "Stage", [125, 38, 125, 36]))
	_stage_a = UIKit.label("", 28, UIKit.C_GOLD, 5, HORIZONTAL_ALIGNMENT_CENTER)
	_stage_a.position = stage_rect.position + Vector2(0, 14)
	_stage_a.size = Vector2(stage_rect.size.x, 38)
	add_child(_stage_a)
	_stage_b = UIKit.label("", 22, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
	_stage_b.position = stage_rect.position + Vector2(0, 52)
	_stage_b.size = Vector2(stage_rect.size.x, 32)
	add_child(_stage_b)

	# --- 3 chip tài nguyên ---
	var kinds := [["gold", "UI_Icon_Gold_v01"], ["merit", "UI_Icon_Merit_v01"], ["stamina", "UI_Icon_Stamina_v01"]]
	var cy := top + 128.0
	_chip_y = cy
	for i in kinds.size():
		var cx := MARGIN + i * (CHIP_W + CHIP_GAP)
		add_child(UIKit.framed(Rect2(cx + 26, cy, CHIP_W - 26, CHIP_H), "Pill", 28))
		add_child(UIKit.icon(kinds[i][1], Rect2(cx - 6, cy - 12, 80, 80)))
		var v := UIKit.label("", 30, UIKit.C_TEXT, 5, HORIZONTAL_ALIGNMENT_CENTER)
		v.position = Vector2(cx + 70, cy)
		v.size = Vector2(CHIP_W - 70 - 58, CHIP_H)
		add_child(v)
		_values[kinds[i][0]] = v
		add_child(_make_plus(kinds[i][0], Vector2(cx + CHIP_W - 52, cy + 7)))


## Tâm icon của chip tài nguyên (toạ độ HUD): đích bay của vật phẩm rơi. kind = "gold" | "merit" | "stamina".
func chip_icon_center(kind: String) -> Vector2:
	var i := ["gold", "merit", "stamina"].find(kind)
	return Vector2(MARGIN + maxi(i, 0) * (CHIP_W + CHIP_GAP) + 34.0, _chip_y + 28.0)


## Nhún số liệu của chip khi nhận tài nguyên.
func pulse(kind: String) -> void:
	var l: Label = _values.get(kind)
	if l == null:
		return
	l.pivot_offset = l.size * 0.5
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.22, 1.22), 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _make_plus(kind: String, pos: Vector2) -> Control:
	var b := BounceButton.new()
	b.position = pos
	b.size = Vector2(44, 44)
	b.add_child(UIKit.framed(Rect2(0, 0, 44, 44), "BtnGreen", 22))
	var l := UIKit.label("+", 34, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2(44, 40)
	b.add_child(l)
	b.pressed.connect(func(): plus_pressed.emit(kind))
	return b


func set_data(d: Dictionary) -> void:
	_name.text = d.get("name", "")
	_level.text = "Lv. %d" % d.get("level", 1)
	var e: int = d.get("exp", 0)
	var em: int = maxi(1, d.get("exp_max", 1))
	_exp_bar.max_value = em
	_exp_bar.value = e
	_exp_label.text = "%s/%s" % [UIFormat.compact(e), UIFormat.compact(em)]
	_stage_a.text = d.get("stage_title", "")
	_stage_b.text = d.get("stage_sub", "")
	_values["gold"].text = UIFormat.compact(d.get("gold", 0))
	_values["merit"].text = UIFormat.compact(d.get("merit", 0))
	_values["stamina"].text = UIFormat.fraction(d.get("stamina", 0), d.get("stamina_max", 0))
