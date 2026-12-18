extends Control
## Màn Main UI: nền parallax (MainBG) + các nhân vật chạy tại chỗ (node con có script hero_runner.gd: Hero = Ngộ Không,
## Hero_DuongTang = Đường Tăng...).
## run_speed điều khiển cả nền lẫn nhân vật: mặt đường trôi đúng theo nhịp bước chân nên chân không bị "trượt".

## px/giây của mặt đường khớp với bước chân ở run_speed = 1: vận tốc chạm đất 1.579 m/s (đo trong
## build_ngokhong_run_anim.gd; build_duongtang_run_anim.gd tự chỉnh chu kỳ để cùng 1.579) x 240 px/đơn vị 3D.
## Đổi PX_PER_UNIT hoặc animation thì tính lại.
const ROAD_PX_PER_SPEED := 379.0

@export_range(0.2, 1.5, 0.05) var run_speed: float = 0.9:
	set(v):
		run_speed = v
		_apply()

@onready var _bg: Control = $MainBG


func _ready() -> void:
	_apply()


## Các hero đang chạy (mọi node con có hàm set_running + thuộc tính run_speed).
func _heroes() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c.has_method("set_running"))


func _apply() -> void:
	if not is_node_ready():
		return
	_bg.scroll_speed_px = ROAD_PX_PER_SPEED * run_speed
	for h in _heroes():
		h.run_speed = run_speed


## Dừng/chạy cả nền lẫn nhân vật (vd khi chuyển sang đánh Boss).
func set_running(on: bool) -> void:
	_bg.set_scrolling(on)
	for h in _heroes():
		h.set_running(on)
