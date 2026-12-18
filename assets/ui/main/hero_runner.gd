extends SubViewportContainer
## Hero 3D (rig Mixamo) chạy tại chỗ trên nền Main UI.
## Nhân vật render trong SubViewport trong suốt (camera trực giao) rồi vẽ như một Control 2D.
## run_speed = hệ số tốc độ animation "Run_Slow" (chạy jog có pha bay; 1.0 = 1 chu kỳ 2 bước; mặc định 0.9).

@export_range(0.2, 1.5, 0.05) var run_speed: float = 0.9:
	set(v):
		run_speed = v
		_apply()

@onready var _anim: AnimationPlayer = $Viewport/Character/AnimationPlayer


## Đòn đánh thường (hero có anim "Attack_Swing" + "Attack_Swing_B": Ngộ Không vụt gậy, Bát Giới cào).
## Độ dài chu kỳ chạy / độ dài đòn / lúc trúng đòn đọc thẳng từ anim (mỗi hero một số) — không hardcode theo hero.
const RUN_ANIM := "Run_Slow"
const ATTACK_ANIM := "Attack_Swing"        # biến thể pha chân 0; biến thể B = "Attack_Swing_B" (pha chân lệch nửa chu kỳ)
const DEFAULT_HIT_T := 0.25                # khi anim không ghi meta "hit_t" (anim Ngộ Không): gậy trúng ở giây thứ 0.25
const ATTACK_BLEND := 0.08                 # hoà trộn vào/ra khỏi đòn đánh (giây)

signal attack_hit                   # phát đúng khoảnh khắc đòn chạm quái (sau attack_hit_delay() giây kể từ play_attack)

var _running := true
var _attacking := false
var _attack_variant := ""


func _ready() -> void:
	_anim.play(RUN_ANIM)
	_anim.animation_finished.connect(_on_anim_finished)
	_apply()


## Có anim đòn đánh không (Đường Tăng chưa có).
func can_attack() -> bool:
	return _anim.has_animation(ATTACK_ANIM)


func is_attacking() -> bool:
	return _attacking


## Chu kỳ Run_Slow (giây, speed_scale = 1) của hero này.
func run_length() -> float:
	return _anim.get_animation(RUN_ANIM).length


## Độ dài đòn đánh (giây, speed_scale = 1) của hero này; 0 nếu không có anim đánh.
func attack_length() -> float:
	return _anim.get_animation(ATTACK_ANIM).length if can_attack() else 0.0


## Giây (speed_scale = 1) từ đầu đòn tới lúc đòn trúng.
func attack_hit_time() -> float:
	if not can_attack():
		return 0.0
	return float(_anim.get_animation(ATTACK_ANIM).get_meta("hit_t", DEFAULT_HIT_T))


## Số giây từ lúc gọi play_attack() tới khi đòn trúng (đã tính speed_scale).
func attack_hit_delay() -> float:
	return attack_hit_time() / maxf(_anim.speed_scale, 0.01)


## Ra đòn. Trả true nếu bắt đầu đánh (false: đang đánh dở, hero đang đứng khựng, hoặc không có anim).
## Chọn biến thể có pha chân gần pha chạy hiện tại nhất, hết đòn quay lại chạy đúng pha đang dở.
func play_attack() -> bool:
	if not can_attack() or _attacking or not _running:
		return false
	var phase := fposmod(_anim.current_animation_position / run_length(), 1.0)   # 0..1 của chu kỳ chạy
	var second_half := phase >= 0.25 and phase < 0.75
	_attack_variant = ATTACK_ANIM + "_B" if second_half else ATTACK_ANIM
	_attacking = true
	_anim.play(_attack_variant, ATTACK_BLEND)
	get_tree().create_timer(attack_hit_delay(), true, true).timeout.connect(func() -> void:
		if is_inside_tree():
			attack_hit.emit())
	return true


func _on_anim_finished(anim_name: StringName) -> void:
	if not _attacking or not String(anim_name).begins_with(ATTACK_ANIM):
		return
	_attacking = false
	# chân tiếp tục đúng nhịp: biến thể B bắt đầu ở nửa chu kỳ, nên vị trí chạy = (pha đầu + độ dài đòn) mod chu kỳ
	var run_len := run_length()
	var start := 0.0 if _attack_variant == ATTACK_ANIM else run_len * 0.5
	_anim.play(RUN_ANIM, ATTACK_BLEND)
	_anim.seek(fposmod(start + attack_length(), run_len), false)
	if not _running:
		_anim.pause()


func _apply() -> void:
	if is_node_ready():
		_anim.speed_scale = run_speed


## false = đứng khựng tại tư thế hiện tại (vd lúc vào đánh Boss); true = chạy tiếp.
func set_running(on: bool) -> void:
	_running = on
	if on:
		_anim.play()
	else:
		_anim.pause()
