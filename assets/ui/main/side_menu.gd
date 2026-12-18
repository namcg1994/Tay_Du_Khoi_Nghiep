extends Control
## Hai cột nút phụ nằm dọc mép khu chiến đấu (dưới HUD): trái = Livestream / Bóc Phốt / Chiêu Mộ,
## phải = KPI / Cài Đặt / Thư. Nhấn: nhún + phát pressed(id). Chưa có logic game.

signal pressed(id: String)

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const BounceButton := preload("res://assets/ui/main/bounce_button.gd")

const WIDTH := 941.0
const MARGIN := 8.0
const BTN_W := 114.0
const BTN_H := 130.0
const ICON := 104.0
const GAP := 8.0
const LABEL_H := 30.0

## id, nhãn, icon, cột (0 = trái, 1 = phải)
const ITEMS := [
	["livestream", "Livestream", "UI_Side_Livestream_v01", 0],
	["arena", "Bóc Phốt", "UI_Side_Arena_v01", 0],
	["summon", "Chiêu Mộ", "UI_Side_Summon_v01", 0],
	["quest", "KPI", "UI_Side_Quest_v01", 1],
	["settings", "Cài Đặt", "UI_Side_Settings_v01", 1],
	["mail", "Thư", "UI_Side_Mail_v01", 1],
]

var buttons := {}      # id -> BounceButton
var total_height := 0.0


## badges: id -> số hiện ở chấm đỏ (0/không có = ẩn)
func build(badges: Dictionary = {}) -> void:
	for c in get_children():
		c.queue_free()
	buttons.clear()
	var rows := [0, 0]
	size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for it in ITEMS:
		var col: int = it[3]
		var x := MARGIN if col == 0 else WIDTH - MARGIN - BTN_W
		var b := _make_button(it, badges.get(it[0], 0))
		b.position = Vector2(x, rows[col] * (BTN_H + GAP))
		rows[col] += 1
		var id: String = it[0]
		b.pressed.connect(func(): pressed.emit(id))
		add_child(b)
		buttons[id] = b
	total_height = maxi(rows[0], rows[1]) * (BTN_H + GAP) - GAP
	size.y = total_height


func _make_button(it: Array, badge: int) -> BounceButton:
	var b := BounceButton.new()
	b.size = Vector2(BTN_W, BTN_H)
	b.add_child(UIKit.icon(it[2], Rect2((BTN_W - ICON) * 0.5, 0, ICON, ICON)))
	var pill := UIKit.framed(Rect2(2, ICON - 6, BTN_W - 4, LABEL_H), "NavLabel", 24)
	b.add_child(pill)
	var l := UIKit.label(it[1], 17, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = pill.position
	l.size = Vector2(pill.size.x, LABEL_H - 3)
	b.add_child(l)
	if badge > 0:
		var dot := UIKit.frame_image("Badge", Rect2(BTN_W - 38, -4, 36, 36))
		b.add_child(dot)
		var n := UIKit.label(str(badge), 20, UIKit.C_CREAM, 4, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = dot.position
		n.size = dot.size
		b.add_child(n)
	return b
