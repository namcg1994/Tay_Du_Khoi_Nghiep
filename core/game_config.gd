extends RefCounted
## Đọc data/game_config.json (TEC-02, cân bằng hero/enemy). Dùng qua preload (không class_name):
##   const GameConfig := preload("res://core/game_config.gd")
##   GameConfig.hero_upgrade()["cost_base"]
## File thiếu/hỏng => báo lỗi (push_warning + last_error) và dùng DEFAULTS bên dưới. Khoá thiếu => lấy từ DEFAULTS.
## DEFAULTS phải khớp data/game_config.json (có test TC-ECO-01).

const PATH := "res://data/game_config.json"

const DEFAULTS := {
	"version": 1,
	"hero_upgrade": {
		"currency": "merit", "level_cap": 50, "start_merit": 20,
		"stat_growth": 1.09, "milestone_every": 10, "milestone_mult": 1.2,
		"cost_base": 60, "cost_growth": 1.14,
		"heroes": {
			"duong_tang": {"role": "buff", "hp": 120, "atk": 10, "def": 8, "atk_speed": 0.8, "cost_mult": 1.0},
			"ngo_khong": {"role": "dps", "hp": 90, "atk": 28, "def": 5, "atk_speed": 1.0, "cost_mult": 1.25},
			"bat_gioi": {"role": "tank", "hp": 220, "atk": 9, "def": 14, "atk_speed": 0.8, "cost_mult": 0.9},
			"sa_tang": {"role": "support", "hp": 130, "atk": 9, "def": 8, "atk_speed": 0.8, "cost_mult": 0.9},
			"bach_long_ma": {"role": "speed", "hp": 100, "atk": 14, "def": 6, "atk_speed": 1.5, "cost_mult": 1.0},
		},
	},
	"stage": {
		"per_chapter": 10, "kills_per_stage": 10,
		"enemy_hp0": 70, "enemy_atk0": 9, "enemy_hp_growth": 1.14, "enemy_atk_growth": 1.125,
		"enemy_def_ratio": 0.35, "merit0": 5, "merit_growth": 1.12,
		"enemy_types": {
			"thuc_tap": {"name": "Yêu Thực Tập", "hp": 0.7, "atk": 0.8, "merit": 0.7, "per10": 5},
			"quan_ly": {"name": "Yêu Quản Lý", "hp": 2.0, "atk": 1.0, "merit": 1.6, "per10": 3},
			"deadline": {"name": "Yêu Deadline", "hp": 0.9, "atk": 1.6, "merit": 1.1, "per10": 2},
		},
		"boss": {"name": "Bạch Cốt Tinh", "hp": 16.0, "atk": 2.0, "merit": 40.0},
	},
	"combat": {
		"buff_team_atk": 1.10, "stun_incoming": 0.90, "heal_pct_per_s": 0.012, "tank_aggro": 0.5,
		"enemy_attack_interval": 1.2, "attack_uptime": 0.85, "spawn_walk_s": 3.0, "clone_strike_atk_mult": 1.5,
		"phan_than_cooldown": 20.0,
	},
	"skills": {
		"coaching": {
			"name": "Buổi Coaching Thức Tỉnh", "fps": 30, "total_frames": 72, "effect_frame": 21,
			"sustain_start_frame": 29, "recovery_start_frame": 61, "cooldown": 20.0,
			"shield_pct": 0.30, "shield_duration": 6.0, "stun_duration": 1.4, "boss_stun_mult": 0.5,
		},
		"nghi_trua": {
			"name": "Nghỉ Trưa Nạp Năng Lượng", "fps": 30, "total_frames": 60, "eat_start_frame": 15, "effect_frame": 45,
			"cooldown": 25.0, "buff_duration": 17.0, "atk_buff": 0.15, "def_buff": 0.10,
		},
	},
	"defeat": {"farm_button_after": 3},
}

static var _data: Dictionary = {}
static var _loaded := false
## Chuỗi lỗi của lần nạp gần nhất ("" = không lỗi). Test/UI đọc để biết đã rơi về mặc định.
static var last_error := ""


## Nạp lại từ path. Trả true nếu file hợp lệ (không phải rơi về mặc định).
static func load_file(path: String = PATH) -> bool:
	_loaded = true
	last_error = ""
	_data = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(path):
		return _fail("không thấy file %s" % path)
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail("file %s không phải JSON object hợp lệ" % path)
	var problems: Array[String] = []
	_data = _merge(DEFAULTS, parsed, "", problems)
	if not problems.is_empty():
		return _fail("%s: %s" % [path, "; ".join(problems)])
	return true


## Xoá cache để lần gọi kế tiếp nạp lại file mặc định (dùng trong test).
static func reset() -> void:
	_loaded = false
	_data = {}
	last_error = ""


static func data() -> Dictionary:
	if not _loaded:
		load_file()
	return _data


static func hero_upgrade() -> Dictionary:
	return data()["hero_upgrade"]


static func stage() -> Dictionary:
	return data()["stage"]


static func combat() -> Dictionary:
	return data()["combat"]


static func skills() -> Dictionary:
	return data()["skills"]


static func defeat() -> Dictionary:
	return data()["defeat"]


## id hero theo thứ tự trong file.
static func hero_ids() -> Array:
	return hero_upgrade()["heroes"].keys()


static func _fail(msg: String) -> bool:
	last_error = msg
	push_warning("[GameConfig] %s -> dùng giá trị mặc định cho phần lỗi" % msg)
	return false


## Gộp parsed lên defaults; khoá thiếu hoặc sai kiểu số/chuỗi => giữ mặc định và ghi vào problems.
static func _merge(defaults: Dictionary, parsed: Dictionary, prefix: String, problems: Array[String]) -> Dictionary:
	var out := {}
	for k in defaults:
		var path := (prefix + "." + str(k)) if prefix != "" else str(k)
		var d = defaults[k]
		if not parsed.has(k):
			problems.append("thiếu khoá %s" % path)
			out[k] = d.duplicate(true) if (d is Dictionary or d is Array) else d
			continue
		var p = parsed[k]
		if d is Dictionary:
			if typeof(p) != TYPE_DICTIONARY:
				problems.append("%s phải là object" % path)
				out[k] = d.duplicate(true)
			elif k == "heroes" or k == "enemy_types":
				# danh sách do người dùng mở rộng: nhận mọi id, mỗi mục kiểm theo mục mặc định đầu tiên cùng khoá (hoặc giữ nguyên nếu id mới)
				var m := {}
				for id in p:
					if d.has(id):
						m[id] = _merge(d[id], p[id], path + "." + str(id), problems) if typeof(p[id]) == TYPE_DICTIONARY else d[id].duplicate(true)
						if typeof(p[id]) != TYPE_DICTIONARY:
							problems.append("%s.%s phải là object" % [path, id])
					else:
						m[id] = p[id]
				for id in d:
					if not m.has(id):
						problems.append("thiếu %s.%s" % [path, id])
						m[id] = d[id].duplicate(true)
				out[k] = m
			else:
				out[k] = _merge(d, p, path, problems)
		elif d is float or d is int:
			if typeof(p) == TYPE_FLOAT or typeof(p) == TYPE_INT:
				out[k] = p
			else:
				problems.append("%s phải là số" % path)
				out[k] = d
		else:
			out[k] = p if typeof(p) == typeof(d) else d
			if typeof(p) != typeof(d):
				problems.append("%s sai kiểu" % path)
	# khoá lạ ở file được giữ nguyên (để mở rộng sau)
	for k in parsed:
		if not out.has(k):
			out[k] = parsed[k]
	return out
