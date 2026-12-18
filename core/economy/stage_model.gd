extends RefCounted
## Công thức màn chơi + quái (CORE-02/06): HP/ATK/DEF/Công đức theo màn, danh sách quái mỗi màn, boss mỗi `per_chapter` màn.
## Mọi số lấy từ GameConfig.stage().

const GameConfig := preload("res://core/game_config.gd")


static func is_boss(stage: int) -> bool:
	return stage % int(GameConfig.stage()["per_chapter"]) == 0


## Chỉ số gốc của quái "chuẩn" ở màn `stage` (chưa nhân hệ số loại quái): {hp, atk, def, merit}.
static func base_enemy(stage: int) -> Dictionary:
	var s := GameConfig.stage()
	var k := maxi(1, stage) - 1
	var atk := float(s["enemy_atk0"]) * pow(float(s["enemy_atk_growth"]), k)
	return {
		"hp": float(s["enemy_hp0"]) * pow(float(s["enemy_hp_growth"]), k),
		"atk": atk,
		"def": float(s["enemy_def_ratio"]) * atk,
		"merit": float(s["merit0"]) * pow(float(s["merit_growth"]), k),
	}


## Quái cụ thể: type_id = id trong enemy_types hoặc "boss".
## Trả {type, name, hp, atk, def, merit, boss}. DEF = tỉ lệ × ATK của chính quái đó.
static func enemy(stage: int, type_id: String) -> Dictionary:
	var b := base_enemy(stage)
	var s := GameConfig.stage()
	var m: Dictionary
	var boss := type_id == "boss"
	if boss:
		m = s["boss"]
	else:
		m = s["enemy_types"].get(type_id, {})
		if m.is_empty():
			m = {"name": type_id, "hp": 1.0, "atk": 1.0, "merit": 1.0}
	var atk: float = b["atk"] * float(m["atk"])
	return {
		"type": type_id, "name": str(m["name"]),
		"hp": b["hp"] * float(m["hp"]), "atk": atk, "def": float(s["enemy_def_ratio"]) * atk,
		"merit": b["merit"] * float(m["merit"]), "boss": boss,
	}


## Danh sách quái của 1 màn theo thứ tự xuất hiện. Màn thường: trộn các loại theo `per10` (xen kẽ, ổn định, không ngẫu nhiên);
## màn boss: 1 con boss.
static func spawn_list(stage: int) -> Array:
	if is_boss(stage):
		return [enemy(stage, "boss")]
	var types: Dictionary = GameConfig.stage()["enemy_types"]
	var remaining := {}
	for id in types:
		remaining[id] = int(types[id]["per10"])
	var out: Array = []
	var total := 0
	for id in remaining:
		total += remaining[id]
	# xen kẽ theo vòng: lấy lần lượt mỗi loại còn lại
	while out.size() < total:
		for id in types:
			if remaining[id] > 0:
				out.append(enemy(stage, id))
				remaining[id] -= 1
	return out


static func kills_needed(stage: int) -> int:
	return spawn_list(stage).size()


## "1-3" = chương 1 màn 3.
static func label(stage: int) -> String:
	var per := int(GameConfig.stage()["per_chapter"])
	var chap := (maxi(1, stage) - 1) / per
	var sub := (maxi(1, stage) - 1) % per
	return "%d-%d" % [chap + 1, sub + 1]
