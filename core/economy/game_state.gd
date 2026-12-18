extends RefCounted
## Trạng thái tiến trình của người chơi: ví Công đức, cấp hero, màn đang chơi + lưu/nạp (TEC-03 bản đầu).
## Không phụ thuộc scene => test được headless. battle_field/main_screen giữ 1 instance và gọi các hàm on_*.

const GameConfig := preload("res://core/game_config.gd")
const Wallet := preload("res://core/economy/wallet.gd")
const HeroProgress := preload("res://core/economy/hero_progress.gd")
const StageModel := preload("res://core/economy/stage_model.gd")
const CombatModel := preload("res://core/economy/combat_model.gd")

const SAVE_PATH := "user://save_progress.json"
const SAVE_VERSION := 1

signal stage_changed(stage: int)
signal party_wiped(defeats_in_row: int)
signal stage_cleared(stage: int)

var wallet := Wallet.new()
var progress := HeroProgress.new()
var stage := 1
var kills := 0
var defeats_in_row := 0
## "Farm tiếp": giữ nguyên màn hiện tại thay vì tiến lên (bấm sau ≥ farm_button_after lần thua liên tiếp).
var farm_hold := false
## Công tắc AUTO: bật = tự tung kỹ năng của hero khi hồi xong. Lưu theo máy người chơi, mặc định bật.
var auto_skill := true
## Số màn xa nhất từng vào (hiển thị/ thống kê, không dùng để tính).
var best_stage := 1
var party_hp := 0.0
## Vàng: chưa có nơi tiêu (D1: dành cho kỹ năng/culi). Chỉ tích luỹ + lưu.
var gold := 0


func _init() -> void:
	new_game()


func new_game() -> void:
	wallet = Wallet.new(float(GameConfig.hero_upgrade()["start_merit"]))
	progress.reset()
	stage = 1
	kills = 0
	defeats_in_row = 0
	farm_hold = false
	auto_skill = true
	best_stage = 1
	gold = 0
	party_hp = party_max()


# ---------------------------------------------------------------- đội hình
func party_max() -> float:
	return CombatModel.party_hp(progress.levels)


## Bắt đầu 1 màn: reset số quái đã hạ, đội đầy máu (hero "hồi sinh" mỗi màn, như mô hình cân bằng).
func begin_stage() -> void:
	kills = 0
	party_hp = party_max()


func can_show_farm_button() -> bool:
	return defeats_in_row >= int(GameConfig.defeat()["farm_button_after"])


# ---------------------------------------------------------------- sự kiện chiến đấu
## Đã hạ 1 quái: cộng Công đức vào ví NGAY (chính xác, loot hiển thị chỉ là hiệu ứng). Trả true nếu xong màn.
func on_enemy_killed(enemy: Dictionary) -> bool:
	wallet.add(float(enemy.get("merit", 0.0)))
	kills += 1
	return kills >= StageModel.kills_needed(stage)


func on_stage_cleared() -> void:
	defeats_in_row = 0
	stage_cleared.emit(stage)
	if not farm_hold:
		stage += 1
		best_stage = maxi(best_stage, stage)
	stage_changed.emit(stage)
	begin_stage()


## Cả đội gục: lùi 1 màn (tối thiểu màn 1), giữ nguyên tiền & cấp (D7).
func on_party_wiped() -> void:
	defeats_in_row += 1
	stage = maxi(1, stage - 1)
	party_wiped.emit(defeats_in_row)
	stage_changed.emit(stage)
	begin_stage()


## Nâng cấp hero. Cấp tăng thì tổng HP đội tăng: cộng thêm đúng phần chênh vào party_hp hiện tại.
func upgrade_hero(hero_id: String, mode: int) -> Dictionary:
	var before := party_max()
	var r := progress.upgrade(hero_id, mode, wallet)
	if r["ok"]:
		party_hp = minf(party_max(), party_hp + (party_max() - before))
	return r


## Đổi chế độ farm; tắt farm_hold khi thoát để tiếp tục tiến màn.
func set_farm_hold(on: bool) -> void:
	farm_hold = on


# ---------------------------------------------------------------- lưu / nạp
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"merit": wallet.merit,
		"gold": gold,
		"levels": progress.levels.duplicate(),
		"stage": stage,
		"best_stage": best_stage,
		"defeats_in_row": defeats_in_row,
		"farm_hold": farm_hold,
		"auto_skill": auto_skill,
		"saved_unix": Time.get_unix_time_from_system(),
	}


## Nạp từ dict (đã parse). Trả true nếu hợp lệ; sai định dạng => giữ nguyên trạng thái hiện tại, trả false.
func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != SAVE_VERSION:
		return false
	if not (d.get("levels") is Dictionary):
		return false
	var m = d.get("merit", null)
	if typeof(m) != TYPE_FLOAT and typeof(m) != TYPE_INT:
		return false
	if not is_finite(float(m)) or float(m) < 0.0:
		return false
	var st = d.get("stage", 1)
	if typeof(st) != TYPE_FLOAT and typeof(st) != TYPE_INT:
		return false
	progress.load_levels(d["levels"])
	wallet = Wallet.new(float(m))
	stage = maxi(1, int(st))
	best_stage = maxi(stage, int(d.get("best_stage", stage)))
	defeats_in_row = maxi(0, int(d.get("defeats_in_row", 0)))
	farm_hold = bool(d.get("farm_hold", false))
	auto_skill = bool(d.get("auto_skill", true))
	gold = maxi(0, int(d.get("gold", 0)))
	begin_stage()
	return true


## Ghi nguyên tử: ghi file .tmp rồi đổi tên đè; giữ 1 bản .bak của lần lưu trước.
func save(path: String = SAVE_PATH) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("[GameState] không ghi được %s (lỗi %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_warning("[GameState] không đổi tên %s -> %s (lỗi %d)" % [tmp, path, err])
		return false
	return true


## Nạp file save. Thiếu file => false (chơi mới, không cảnh báo). File hỏng => thử .bak, rồi mới bỏ qua (chơi mới).
func load_save(path: String = SAVE_PATH) -> bool:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if typeof(parsed) == TYPE_DICTIONARY and from_dict(parsed):
			return true
		push_warning("[GameState] save hỏng: %s" % p)
	return false
