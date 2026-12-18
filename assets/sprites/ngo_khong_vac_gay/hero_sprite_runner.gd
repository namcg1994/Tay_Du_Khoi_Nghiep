extends Control
## Ngộ Không 2D vác gậy trên vai (sprite, KHÔNG phụ thuộc art 3D trong assets/characters/ngo_khong đang bị .gdignore).
## Cùng giao diện với hero_runner.gd / hero_placeholder.gd (run_speed, set_running, can_attack, is_attacking)
## nên thay được node "Hero" trong main_ui.tscn: đổi script/instance sang scene này là xong.
## Khung 300x340, chân cách mép trên 290 px, nhìn sang phải. Sprite gốc 600x680, vẽ ở scale 0.5.
## Anim: "walk" (4 khung, 1 chu kỳ 2 bước = 0.5 giây ở run_speed = 1, như hero 2D/3D khác), "idle" (4 khung thở).

@export_range(0.2, 1.5, 0.05) var run_speed: float = 0.9:
	set(v):
		run_speed = v
		_apply()

@onready var _sprite: AnimatedSprite2D = $Sprite

const WALK_FPS := 8.0          # 4 khung / 0.5 giây
var _running := true


func _ready() -> void:
	_apply()


## Chưa có anim vụt gậy dạng 2D: battle_field.gd sẽ gây sát thương ngay (như hero không có anim đánh).
func can_attack() -> bool:
	return false


func is_attacking() -> bool:
	return false


## false = đứng yên thở (anim "idle"); true = đi bộ vác gậy (anim "walk").
func set_running(on: bool) -> void:
	_running = on
	_apply()


func _apply() -> void:
	if not is_node_ready():
		return
	var anim := &"walk" if _running else &"idle"
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)
	_sprite.speed_scale = run_speed if _running else 1.0
