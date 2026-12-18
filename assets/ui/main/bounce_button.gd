extends Button
## Nút không hình (flat) có hiệu ứng nhún (UI-04, < 300 ms). Nội dung hiển thị là các node con;
## scale của nút kéo theo cả con. Phát `bounced` sau khi nhả nút (đã nhún xong pha đầu).

signal bounced

const PRESS_SCALE := 0.90
const DOWN_TIME := 0.06
const UP_TIME := 0.20

var _tween: Tween


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	resized.connect(_update_pivot)
	_update_pivot()
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(func(): bounced.emit())


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _on_down() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * PRESS_SCALE, DOWN_TIME).set_trans(Tween.TRANS_SINE)


func _on_up() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, UP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Gọi từ code/test để nhún mà không cần chạm.
func bounce() -> void:
	_on_down()
	await get_tree().create_timer(DOWN_TIME).timeout
	_on_up()


func _kill() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
