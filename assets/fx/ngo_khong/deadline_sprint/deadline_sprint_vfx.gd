extends Node2D
## VFX kỹ năng "Deadline Sprint Clones" (Phân Thân Chạy Deadline) của Tôn Ngộ Không, bản sprite 2D 16 khung.
## Thay cho phan_than_vfx.gd (bản đó cần Hero 3D có Viewport, nay art 3D đang tắt nên không hiện).
##
## Diễn biến (~2.0 giây, 10 fps theo thời lượng từng khung trong FX_NgoKhong_DeadlineSprint_v01.tres):
##   khung 00-05  thủ thế, đồng hồ báo thức reo, giơ gậy nạp chiêu, vệt vàng
##   khung 06-08  phân thân vàng bung ra trong khói và giấy tờ, lao về phía trước
##   khung 09-13  vòng sung dưới chân, 3 nhát gậy trúng (khung 10, 11, 12 phát clone_hit 0, 1, 2)
##   khung 14-15  thu gậy về thủ thế
## Ngộ Không thật (node Hero) được ẩn trong lúc diễn vì khung VFX đã vẽ sẵn cả Ngộ Không.
##
## Cùng API với phan_than_vfx.gd: play(hero, target), stop(), is_playing(), signal clone_hit(index, pos), finished.
## Node này phải nằm CÙNG không gian toạ độ với Hero (con của MainUI).

signal clone_hit(index: int, pos: Vector2)
signal finished

## Góc trên-trái của khung VFX (768x512) so với góc trên-trái khung Hero 300x340,
## canh để Ngộ Không trong VFX trùng chỗ Ngộ Không vác gậy (chân y = 290).
const FRAME_OFFSET := Vector2(-122, -95)
const HIT_FRAMES := [10, 11, 12]
## Trong VFX Ngộ Không lao lên trước ~200 px (khung 09-13); từ khung RETURN_FRAME trượt khung về để
## khung cuối trùng chỗ Hero, không bị giật khi hiện lại Hero thật.
const RETURN_FRAME := 14
const RETURN_DX := 202.0
## true: sau nhát trúng đầu (khung 10) nhảy thẳng tới khung thu gậy, bỏ các khung 11-13 có phân thân vẽ sẵn,
## để đợt phân thân Target (clone_after_hit/clone_target_wave.gd) đứng tách bạch, không chồng hình.
@export var skip_to_return_after_first_hit := true
## Điểm chém mặc định khi không có quái: trước mặt Hero (toạ độ khung Hero).
const DEFAULT_HIT := Vector2(420, 230)
## Lệch điểm chém từng phân thân quanh đích (giống làn chạy của bản cũ).
const LANE_OFFSET := [Vector2(-15, -33), Vector2(85, 23), Vector2(-5, 79)]

@onready var _sprite: AnimatedSprite2D = $Sprite

var _hero: CanvasItem
var _hero_alpha := 1.0
var _target := Vector2.INF
var _origin := Vector2.ZERO
var _hits_sent := 0
var _playing := false
var _return_tw: Tween


func _ready() -> void:
	_sprite.visible = false
	_sprite.frame_changed.connect(_on_frame)
	_sprite.animation_finished.connect(_on_finished)


## hero: node Hero (Control). target: điểm đích theo toạ độ node này (bỏ trống = trước mặt Hero).
## from_frame: bắt đầu từ khung này (Comic Ultimate dùng 6: cutin đã thay phần nạp chiêu khung 00-05).
## hit_after > 0: chỉnh tốc độ để nhát trúng đầu rơi đúng hit_after giây sau khi bắt đầu.
func play(hero: Control, target: Vector2 = Vector2.INF, from_frame: int = 0, hit_after: float = -1.0) -> void:
	stop()
	_hero = hero
	_hero_alpha = hero.modulate.a
	_origin = to_local(hero.global_position)
	_target = target
	_hits_sent = 0
	_playing = true
	_sprite.position = _origin + FRAME_OFFSET
	_sprite.visible = true
	hero.modulate.a = 0.0
	_sprite.speed_scale = 1.0
	if hit_after > 0.0:
		var sf := _sprite.sprite_frames
		var t := 0.0
		for f in range(from_frame, int(HIT_FRAMES[0])):
			t += sf.get_frame_duration(&"cast", f)
		t /= sf.get_animation_speed(&"cast")
		_sprite.speed_scale = maxf(t / hit_after, 0.1)
	_sprite.play(&"cast")
	if from_frame > 0:
		_sprite.frame = from_frame


## Dừng ngay, hiện lại Hero.
func stop() -> void:
	if not _playing:
		return
	_sprite.stop()
	_end()


func is_playing() -> bool:
	return _playing


func _on_frame() -> void:
	if _playing and skip_to_return_after_first_hit and _sprite.frame > int(HIT_FRAMES[0]) and _sprite.frame < RETURN_FRAME:
		_sprite.frame = RETURN_FRAME       # frame_changed bắn lại -> chạy tiếp phần dưới với khung RETURN_FRAME
		return
	if _playing and _sprite.frame == RETURN_FRAME:
		var left := 0.0
		for f in range(RETURN_FRAME, _sprite.sprite_frames.get_frame_count(&"cast")):
			left += _sprite.sprite_frames.get_frame_duration(&"cast", f)
		left /= _sprite.sprite_frames.get_animation_speed(&"cast") * maxf(_sprite.speed_scale, 0.01)
		_return_tw = create_tween()
		_return_tw.tween_property(_sprite, "position:x", _origin.x + FRAME_OFFSET.x - RETURN_DX, left) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	while _playing and _hits_sent < HIT_FRAMES.size() and _sprite.frame >= int(HIT_FRAMES[_hits_sent]):
		_emit_hit(_hits_sent)
		_hits_sent += 1


func _emit_hit(i: int) -> void:
	# main_screen truyền đích = ngực phân thân khi tới nơi (chân quái - 124); điểm chém như bản cũ: đích + làn + (45, 19)
	var at: Vector2
	if _target != Vector2.INF:
		at = _target + (LANE_OFFSET[i] as Vector2) + Vector2(45, 19)
	else:
		at = _origin + DEFAULT_HIT + Vector2(0, (i - 1) * 40.0)
	clone_hit.emit(i, at)


func _on_finished() -> void:
	while _hits_sent < HIT_FRAMES.size():      # phòng khi bị bỏ khung (lag)
		_emit_hit(_hits_sent)
		_hits_sent += 1
	_end()
	finished.emit()


func _end() -> void:
	_playing = false
	if _return_tw != null and _return_tw.is_valid():
		_return_tw.kill()
	_sprite.visible = false
	if is_instance_valid(_hero):
		_hero.modulate.a = _hero_alpha
