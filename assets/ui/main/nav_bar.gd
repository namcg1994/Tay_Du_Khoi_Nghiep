extends Control
## Thanh menu dưới cùng: Nhân Sự – Hành Trang – THỈNH KINH – Tập Đoàn – Cửa Hàng.
## Nút Thỉnh Kinh ở giữa, lớn hơn và nhô lên khỏi thanh. Nhấn: nhún + phát nav_pressed(id).

signal nav_pressed(id: String)

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const BounceButton := preload("res://assets/ui/main/bounce_button.gd")

const WIDTH := 941.0
const BAR_TOP := 26.0          # phần nhô lên của nút giữa
const BAR_H := 180.0
const SLOT_W := 172.0
const CENTER_W := 210.0

## id, tên hiển thị, tên icon, badge (0 = không có)
const ITEMS := [
	["nhan_su", "Nhân Sự", "UI_Nav_NhanSu_v01"],
	["hanh_trang", "Hành Trang", "UI_Nav_HanhTrang_v01"],
	["thinh_kinh", "THỈNH KINH", "UI_Nav_ThinhKinh_v01"],
	["tap_doan", "Tập Đoàn", "UI_Nav_TapDoan_v01"],
	["cua_hang", "Cửa Hàng", "UI_Nav_CuaHang_v01"],
]

var selected_id := "thinh_kinh"
var buttons := {}               # id -> BounceButton
var total_height := BAR_TOP + BAR_H


func build(inset_bottom: float, badges: Dictionary = {}) -> void:
	for c in get_children():
		c.queue_free()
	buttons.clear()
	total_height = BAR_TOP + BAR_H + inset_bottom
	size = Vector2(WIDTH, total_height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# thanh nền (kéo dài xuống đáy màn hình kể cả vùng an toàn)
	add_child(UIKit.framed(Rect2(-6, BAR_TOP, WIDTH + 12, BAR_H + inset_bottom + 40), "NavBar", 40))

	var side_w := (WIDTH - CENTER_W) * 0.5
	for i in ITEMS.size():
		var it: Array = ITEMS[i]
		var b: BounceButton
		if i == 2:
			b = _make_center(it)
		else:
			var cx: float
			if i < 2:
				cx = side_w * 0.5 + (i - 0.5) * SLOT_W
			else:
				cx = WIDTH - side_w * 0.5 + (i - 3.5) * SLOT_W
			b = _make_regular(it, cx, badges.get(it[0], 0))
		var id: String = it[0]
		b.pressed.connect(func(): nav_pressed.emit(id))
		add_child(b)
		buttons[id] = b


func _make_regular(it: Array, cx: float, badge: int) -> BounceButton:
	var b := BounceButton.new()
	b.size = Vector2(SLOT_W - 8, BAR_H - 14)
	b.position = Vector2(cx - b.size.x * 0.5, BAR_TOP + 8)
	b.add_child(UIKit.icon(it[2], Rect2(b.size.x * 0.5 - 50, 4, 100, 100)))
	# nhãn trên nền đỏ sẫm bo tròn dưới icon
	b.add_child(UIKit.framed(Rect2(8, 108, b.size.x - 16, 44), "NavLabel", 24))
	var l := UIKit.label(it[1], 21, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(8, 108)
	l.size = Vector2(b.size.x - 16, 40)
	b.add_child(l)
	if badge > 0:
		var dot := UIKit.frame_image("Badge", Rect2(b.size.x * 0.5 + 22, 0, 40, 40))
		b.add_child(dot)
		var n := UIKit.label(str(badge), 22, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = dot.position
		n.size = dot.size
		b.add_child(n)
	return b


func _make_center(it: Array) -> BounceButton:
	var b := BounceButton.new()
	b.size = Vector2(CENTER_W, BAR_TOP + BAR_H - 6)
	b.position = Vector2((WIDTH - CENTER_W) * 0.5, 0)
	# đĩa vàng nổi bật phía sau icon
	var plate_d := 176.0
	b.add_child(UIKit.frame_image("SkillRing", Rect2((CENTER_W - plate_d) * 0.5, 0, plate_d, plate_d)))
	b.add_child(UIKit.panel(Rect2((CENTER_W - plate_d) * 0.5 + 12, 12, plate_d - 24, plate_d - 24), UIKit.box(Color("e8412f"), Color("ff9a4a"), int((plate_d - 24) / 2), 4)))
	b.add_child(UIKit.icon(it[2], Rect2(CENTER_W * 0.5 - 70, 8, 140, 140)))
	# ruy-băng tên
	var rib_w := CENTER_W
	var rib := UIKit.framed(Rect2(0, 148, rib_w, 52), "NavLabelCenter", 26)
	b.add_child(rib)
	var l := UIKit.label(it[1], 24, UIKit.C_GOLD, 5, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = rib.position
	l.size = Vector2(rib_w, 48)
	b.add_child(l)
	return b
