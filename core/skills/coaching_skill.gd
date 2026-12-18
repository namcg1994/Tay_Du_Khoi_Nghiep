extends RefCounted
## Logic skill "Buổi Coaching Thức Tỉnh" của Đường Tăng (thuần logic, không đụng node/UI => test được headless).
##
## Hiệu ứng: áp KHIÊN cho cả đội (hấp thụ sát thương trước khi trừ máu đội) + CHOÁNG mọi yêu quái đang trên sân.
## Thời gian theo bảng timing của GD (30 fps, tổng 72 khung ≈ 2.4 s), các mốc đọc từ data/game_config.json -> skills.coaching:
##   khung  0..8   ANTICIPATION  nhân vật chậm lại, tablet phát sáng, tia lửa nhỏ
##   khung  9..14  CAST          hologram hoa sen mở ra
##   khung 15..20  PEAK          giơ tay (smear), vòng gợn sóng đầu tiên
##   khung 21..28  EFFECT        ÁP khiên + choáng (đúng khung 21), vòng gợn sóng thứ hai
##   khung 29..60  SUSTAIN       khiên/choáng giữ, hologram mờ dần
##   khung 61..72  RECOVERY      hologram tan, về idle
## Khiên và choáng KHÔNG bị cắt theo hoạt cảnh: khiên giữ shield_duration giây, choáng giữ stun_duration giây (cấu hình riêng).
##
## Dùng:  var sk := CoachingSkill.new();  if sk.cast(party_max_hp): ...;  mỗi frame sk.tick(delta)
##        sk.effect_applied  -> BattleField choáng quái;  sk.absorb(dmg) -> phần sát thương còn lại sau khiên

const GameConfig := preload("res://core/game_config.gd")

signal cast_started
## Đúng khung `effect_frame`: shield = lượng khiên vừa nhận, stun_seconds = thời gian choáng quái thường (boss nhân boss_stun_mult).
signal effect_applied(shield: float, stun_seconds: float)
signal shield_hit(absorbed: float, left: float)      # khiên vừa gánh sát thương
signal shield_ended(broken: bool)                    # hết khiên (true = bị đánh vỡ, false = hết giờ)
signal finished                                      # hoạt cảnh (72 khung) kết thúc

## Tên giai đoạn theo khung (khung bắt đầu từ). Thứ tự quan trọng.
const PHASE_ANTICIPATION := "anticipation"
const PHASE_CAST := "cast"
const PHASE_PEAK := "peak"
const PHASE_EFFECT := "effect"
const PHASE_SUSTAIN := "sustain"
const PHASE_RECOVERY := "recovery"
const PHASE_IDLE := "idle"
## Khung đầu của các giai đoạn không cấu hình được (theo bảng GD).
const FRAME_CAST := 9
const FRAME_PEAK := 15

var cooldown_left := 0.0
var elapsed := -1.0               # giây kể từ lúc tung; < 0 = không đang tung
var shield := 0.0                 # lượng khiên còn lại
var shield_total := 0.0           # lượng khiên lúc áp (để vẽ tỉ lệ)
var shield_left := 0.0            # giây khiên còn hiệu lực
var _applied := false
var _cfg := {}


func _init() -> void:
	reload()


## Đọc lại cấu hình (sau khi GameConfig nạp lại).
func reload() -> void:
	_cfg = GameConfig.skills()["coaching"]


func cfg(key: String) -> float:
	return float(_cfg[key])


# ---------------------------------------------------------------- thời gian

func fps() -> float:
	return cfg("fps")


## Khung (có thể lẻ) -> giây.
func frame_time(frame: float) -> float:
	return frame / fps()


func total_time() -> float:
	return frame_time(cfg("total_frames"))


func effect_time() -> float:
	return frame_time(cfg("effect_frame"))


## Khung hiện tại của hoạt cảnh (số thực); -1 nếu không đang tung.
func frame() -> float:
	return elapsed * fps() if elapsed >= 0.0 else -1.0


## Giai đoạn tại thời điểm t (giây kể từ lúc tung).
func phase_at(t: float) -> String:
	if t < 0.0 or t >= total_time():
		return PHASE_IDLE
	var f := t * fps()
	if f >= cfg("recovery_start_frame"):
		return PHASE_RECOVERY
	if f >= cfg("sustain_start_frame"):
		return PHASE_SUSTAIN
	if f >= cfg("effect_frame"):
		return PHASE_EFFECT
	if f >= FRAME_PEAK:
		return PHASE_PEAK
	if f >= FRAME_CAST:
		return PHASE_CAST
	return PHASE_ANTICIPATION


func phase() -> String:
	return phase_at(elapsed)


func is_casting() -> bool:
	return elapsed >= 0.0


func is_ready() -> bool:
	return cooldown_left <= 0.0 and not is_casting()


func shield_active() -> bool:
	return shield > 0.0


## Thời gian choáng áp lên quái; boss chỉ chịu boss_stun_mult của nó.
func stun_seconds(is_boss: bool) -> float:
	return cfg("stun_duration") * (cfg("boss_stun_mult") if is_boss else 1.0)


# ---------------------------------------------------------------- vận hành

## Tung chiêu. Trả false nếu đang hồi/đang tung dở. Hồi chiêu tính từ lúc tung (giống Phân Thân).
func cast() -> bool:
	if not is_ready():
		return false
	cooldown_left = cfg("cooldown")
	elapsed = 0.0
	_applied = false
	cast_started.emit()
	return true


## party_max_hp: tổng máu tối đa của đội, dùng để tính khiên tại khung áp hiệu ứng.
func tick(delta: float, party_max_hp: float) -> void:
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if shield_left > 0.0:
		shield_left = maxf(0.0, shield_left - delta)
		if shield_left <= 0.0 and shield > 0.0:
			_end_shield(false)
	if elapsed < 0.0:
		return
	elapsed += delta
	if not _applied and elapsed >= effect_time():
		_applied = true
		shield_total = party_max_hp * cfg("shield_pct")
		shield = shield_total
		shield_left = cfg("shield_duration")
		effect_applied.emit(shield, stun_seconds(false))
	if elapsed >= total_time():
		elapsed = -1.0
		finished.emit()


## Khiên gánh sát thương trước. Trả phần còn lại đi tiếp xuống máu đội.
func absorb(damage: float) -> float:
	if shield <= 0.0 or damage <= 0.0:
		return damage
	var taken := minf(shield, damage)
	shield -= taken
	shield_hit.emit(taken, shield)
	if shield <= 0.0:
		shield = 0.0
		_end_shield(true)
	return damage - taken


## Xoá khiên ngay (vd cả đội bị tiêu diệt, sang màn mới).
func clear_shield() -> void:
	if shield > 0.0:
		_end_shield(false)
	shield = 0.0
	shield_left = 0.0


## Dừng hết (hoạt cảnh + khiên + hồi chiêu) — dùng khi tải game/đổi cảnh.
func reset() -> void:
	cooldown_left = 0.0
	elapsed = -1.0
	_applied = false
	shield = 0.0
	shield_left = 0.0
	shield_total = 0.0


func _end_shield(broken: bool) -> void:
	shield = 0.0
	shield_left = 0.0
	shield_ended.emit(broken)
