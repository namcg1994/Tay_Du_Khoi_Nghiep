extends Control
## Ngộ Không 2D vác gậy trên vai (sprite, KHÔNG phụ thuộc art 3D trong assets/characters/ngo_khong đang bị .gdignore).
## Cùng giao diện với hero_runner.gd (run_speed, set_running, can_attack, is_attacking, play_attack, signal attack_hit)
## nên battle_field.gd điều khiển được như hero 3D: gặp quái thì play_attack(), sát thương rơi lúc phát attack_hit.
## Khung 300x340, chân cách mép trên 290 px, nhìn sang phải. Sprite gốc vẽ ở scale 0.5:
##   $Sprite       : "walk" (4 khung, 1 chu kỳ 2 bước = 0.5 giây ở run_speed = 1), "idle" (4 khung thở), khung 600x680
##   $AttackSprite : "attack_smash" (thủ thế > giơ gậy > đập xuống), "attack_thrust" (thủ thế > đâm thẳng), khung 700x680
## Hai đòn luân phiên nhau. Đòn đánh không theo run_speed (luôn ~0.5 giây, ngắn hơn nhịp ATTACK_EVERY = 0.75 giây).

signal attack_hit                   # phát đúng khoảnh khắc gậy chạm quái

@export_range(0.2, 1.5, 0.05) var run_speed: float = 0.9:
	set(v):
		run_speed = v
		_apply()

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _attack: AnimatedSprite2D = $AttackSprite

const ATTACKS := [&"attack_smash", &"attack_thrust"]
const HIT_FRAME := {&"attack_smash": 2, &"attack_thrust": 1}   # khung mà gậy trúng quái

var _running := true
var _attacking := false
var _next := 0
var _hit_sent := false


func _ready() -> void:
	_attack.visible = false
	_attack.frame_changed.connect(_on_attack_frame)
	_attack.animation_finished.connect(_on_attack_finished)
	_apply()


func can_attack() -> bool:
	return true


func is_attacking() -> bool:
	return _attacking


## Độ dài đòn (giây) của đòn sắp ra.
func attack_length() -> float:
	return _anim_time(ATTACKS[_next], -1)


## Giây từ đầu đòn sắp ra tới lúc trúng.
func attack_hit_time() -> float:
	return _anim_time(ATTACKS[_next], HIT_FRAME[ATTACKS[_next]])


func attack_hit_delay() -> float:
	return attack_hit_time()


## Ra đòn. Trả true nếu bắt đầu đánh (false: đang đánh dở hoặc đang đứng khựng).
func play_attack() -> bool:
	if _attacking or not _running:
		return false
	var anim: StringName = ATTACKS[_next]
	_next = (_next + 1) % ATTACKS.size()
	_attacking = true
	_hit_sent = false
	_sprite.visible = false
	_attack.visible = true
	_attack.speed_scale = 1.0
	_attack.play(anim)
	return true


## false = đứng yên thở (anim "idle"); true = đi bộ vác gậy (anim "walk").
func set_running(on: bool) -> void:
	_running = on
	_apply()


func _on_attack_frame() -> void:
	if _attacking and not _hit_sent and _attack.frame >= int(HIT_FRAME.get(_attack.animation, 0)):
		_hit_sent = true
		attack_hit.emit()


func _on_attack_finished() -> void:
	if not _hit_sent:          # phòng khi khung trúng bị bỏ qua (lag)
		_hit_sent = true
		attack_hit.emit()
	_attacking = false
	_attack.visible = false
	_sprite.visible = true
	_apply()


## Tổng thời gian (giây) các khung trước khung `upto` (-1 = cả anim).
func _anim_time(anim: StringName, upto: int) -> float:
	var sf := _attack.sprite_frames
	var n := sf.get_frame_count(anim) if upto < 0 else upto
	var t := 0.0
	for i in n:
		t += sf.get_frame_duration(anim, i)
	return t / sf.get_animation_speed(anim)


func _apply() -> void:
	if not is_node_ready():
		return
	var anim := &"walk" if _running else &"idle"
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)
	_sprite.speed_scale = run_speed if _running else 1.0
