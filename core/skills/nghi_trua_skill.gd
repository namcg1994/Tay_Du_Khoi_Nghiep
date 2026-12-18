extends RefCounted
## Logic skill "Nghỉ Trưa Nạp Năng Lượng" của Bát Giới (thuần logic, không đụng node/UI => test được headless).
##
## Hiệu ứng: BUFF CẢ ĐỘI +15% tấn công, +10% phòng thủ trong buff_duration giây (số theo GD; thời lượng/hồi chiêu là số tôi tự chọn).
## Hoạt cảnh (30 fps, 60 khung = 2.0 s; các mốc đọc từ data/game_config.json -> skills.nghi_trua):
##   khung  0..14  PULL_OUT  rút đùi gà khổng lồ ra khỏi túi giấy
##   khung 15..44  EAT       ăn ngấu nghiến
##   khung 45      EFFECT    nuốt xong => ÁP buff cho đội
##   khung 45..59  RECOVERY  ợ một cái, về idle
## Buff KHÔNG bị cắt theo hoạt cảnh: giữ đủ buff_duration giây kể từ khung áp. Hồi chiêu tính từ lúc tung.
##
## Dùng:  var sk := NghiTruaSkill.new();  if sk.cast(): ...;  mỗi frame sk.tick(delta)
##        sk.atk_mult() / sk.def_mult()  -> hệ số nhân (1.0 khi không có buff)

const GameConfig := preload("res://core/game_config.gd")

signal cast_started
signal buff_applied(atk_mult: float, def_mult: float)   # đúng khung effect_frame
signal buff_ended
signal finished                                          # hoạt cảnh kết thúc

const PHASE_PULL_OUT := "pull_out"
const PHASE_EAT := "eat"
const PHASE_RECOVERY := "recovery"
const PHASE_IDLE := "idle"

var cooldown_left := 0.0
var elapsed := -1.0               # giây kể từ lúc tung; < 0 = không đang tung
var buff_left := 0.0              # giây buff còn hiệu lực
var _applied := false
var _cfg := {}


func _init() -> void:
	reload()


func reload() -> void:
	_cfg = GameConfig.skills()["nghi_trua"]


func cfg(key: String) -> float:
	return float(_cfg[key])


# ---------------------------------------------------------------- thời gian

func fps() -> float:
	return cfg("fps")


func frame_time(frame: float) -> float:
	return frame / fps()


func total_time() -> float:
	return frame_time(cfg("total_frames"))


func effect_time() -> float:
	return frame_time(cfg("effect_frame"))


## Khung hiện tại (số thực); -1 nếu không đang tung.
func frame() -> float:
	return elapsed * fps() if elapsed >= 0.0 else -1.0


func phase_at(t: float) -> String:
	if t < 0.0 or t >= total_time():
		return PHASE_IDLE
	var f := t * fps()
	if f >= cfg("effect_frame"):
		return PHASE_RECOVERY
	if f >= cfg("eat_start_frame"):
		return PHASE_EAT
	return PHASE_PULL_OUT


func phase() -> String:
	return phase_at(elapsed)


func is_casting() -> bool:
	return elapsed >= 0.0


func is_ready() -> bool:
	return cooldown_left <= 0.0 and not is_casting()


# ---------------------------------------------------------------- buff

func buff_active() -> bool:
	return buff_left > 0.0


## Hệ số nhân tấn công của đội (1.15 khi có buff, 1.0 khi không).
func atk_mult() -> float:
	return 1.0 + cfg("atk_buff") if buff_active() else 1.0


## Hệ số nhân phòng thủ của đội (1.10 khi có buff, 1.0 khi không).
func def_mult() -> float:
	return 1.0 + cfg("def_buff") if buff_active() else 1.0


# ---------------------------------------------------------------- vận hành

## Tung chiêu. Trả false nếu đang hồi/đang tung dở.
func cast() -> bool:
	if not is_ready():
		return false
	cooldown_left = cfg("cooldown")
	elapsed = 0.0
	_applied = false
	cast_started.emit()
	return true


func tick(delta: float) -> void:
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if buff_left > 0.0:
		buff_left = maxf(0.0, buff_left - delta)
		if buff_left <= 0.0:
			buff_ended.emit()
	if elapsed < 0.0:
		return
	elapsed += delta
	if not _applied and elapsed >= effect_time():
		_applied = true
		buff_left = cfg("buff_duration")
		buff_applied.emit(atk_mult(), def_mult())
	if elapsed >= total_time():
		elapsed = -1.0
		finished.emit()


## Xoá buff ngay (cả đội gục, sang màn mới).
func clear_buff() -> void:
	if buff_left > 0.0:
		buff_left = 0.0
		buff_ended.emit()


## Dừng hết (hoạt cảnh + buff + hồi chiêu) — dùng khi tải game/đổi cảnh.
func reset() -> void:
	cooldown_left = 0.0
	elapsed = -1.0
	_applied = false
	buff_left = 0.0
