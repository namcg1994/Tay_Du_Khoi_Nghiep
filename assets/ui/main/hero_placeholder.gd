extends Control
## Hình GIỮ CHỖ cho hero chưa có art (hiện: Bạch Long Mã) — vẽ bằng code, chạy tại chỗ, cùng giao diện với hero_runner.gd
## (run_speed + set_running + can_attack/is_attacking) để main_ui.gd / battle_field.gd điều khiển như các hero khác.
## Khi có art thật thì thay node này bằng scene hero thật ở tools/build_main_ui.gd (bỏ key "placeholder").
## Khung 300x340, chân cách mép trên 290 px (giống hero 3D/2D), nhìn sang phải.

@export var title := "Bạch Long Mã"
@export_range(0.2, 1.5, 0.05) var run_speed: float = 0.9

const FEET := Vector2(150, 290)
const C_BODY := Color("f4f1ff")
const C_SHADE := Color("cfc8ea")
const C_LINE := Color("3a2f5c")
const C_MANE := Color("7fd6ff")

var _t := 0.0
var _running := true


func can_attack() -> bool:
	return false


func is_attacking() -> bool:
	return false


func set_running(on: bool) -> void:
	_running = on


func _process(delta: float) -> void:
	if _running:
		_t += delta * run_speed * 4.0 * PI     # 1 chu kỳ 2 bước = 0.5 giây ở run_speed = 1 (như hero 2D/3D)
	queue_redraw()


func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _blob(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := _ellipse(c, rx, ry)
	draw_colored_polygon(pts, col)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, C_LINE, 3.0, true)


func _draw() -> void:
	var bob := -absf(sin(_t * 0.5)) * 9.0 if _running else 0.0
	var o := FEET
	# bóng dưới chân
	draw_colored_polygon(_ellipse(o + Vector2(0, 2), 78, 12), Color(0, 0, 0, 0.22))
	# 4 chân: 2 cặp đối pha
	for leg in 4:
		var ph := _t + (0.0 if leg % 2 == 0 else PI)
		var x := -38.0 + 26.0 * leg + sin(ph) * 14.0
		var lift := maxf(0.0, cos(ph)) * 12.0 if _running else 0.0
		var top := o + Vector2(-38.0 + 26.0 * leg, -96.0 + bob)
		var foot := o + Vector2(x, -lift)
		var col := C_SHADE if leg % 2 == 0 else C_BODY
		draw_line(top, foot, C_LINE, 20.0, true)
		draw_line(top, foot, col, 14.0, true)
	# đuôi
	draw_line(o + Vector2(-62, -128 + bob), o + Vector2(-96, -104 + bob + sin(_t) * 6.0), C_MANE, 12.0, true)
	# thân + cổ + đầu
	_blob(o + Vector2(0, -128 + bob), 66, 38, C_BODY)
	_blob(o + Vector2(54, -168 + bob), 22, 36, C_BODY)
	_blob(o + Vector2(78, -192 + bob), 28, 22, C_BODY)
	# bờm + tai + mắt + mũi
	draw_line(o + Vector2(40, -196 + bob), o + Vector2(52, -148 + bob), C_MANE, 10.0, true)
	draw_colored_polygon(PackedVector2Array([o + Vector2(62, -210 + bob), o + Vector2(70, -234 + bob), o + Vector2(80, -210 + bob)]), C_BODY)
	draw_circle(o + Vector2(86, -194 + bob), 4.0, C_LINE)
	draw_circle(o + Vector2(102, -184 + bob), 3.0, C_SHADE)
	# nhãn giữ chỗ
	var font := ThemeDB.fallback_font
	draw_string(font, o + Vector2(-130, -236 + bob), title + " (tạm)", HORIZONTAL_ALIGNMENT_CENTER, 260, 20, Color("fff1d6"))
