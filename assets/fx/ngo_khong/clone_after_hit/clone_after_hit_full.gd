extends Node2D
## "Phân thân sau va chạm" của Tôn Ngộ Không, bản Full (960x540): bản ghép minh hoạ cho 5 vị trí cố định,
## có đường bay từ điểm va chạm; không kèm quái, nền. 12.5 fps, 80 ms/khung, chạy một lần.
## Mốc: khung 05 (0.40 s) trúng mục tiêu đầu, 08 (0.64 s) tách phân thân, 16 (1.28 s) đánh toàn bộ mục tiêu.
## Dùng cho cutscene/preview; trong trận dùng bản Target (clone_target_wave.gd) vì cần đặt đúng chỗ từng quái.

signal first_hit          # khung 05
signal split              # khung 08
signal all_hit            # khung 16
signal finished

@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	_sprite.visible = false
	_sprite.frame_changed.connect(func() -> void:
		match _sprite.frame:
			5: first_hit.emit()
			8: split.emit()
			16: all_hit.emit())
	_sprite.animation_finished.connect(func() -> void:
		_sprite.visible = false
		finished.emit())


func play() -> void:
	_sprite.visible = true
	_sprite.frame = 0
	_sprite.play(&"full")
