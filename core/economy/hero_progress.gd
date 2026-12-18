extends RefCounted
## Cấp độ 5 hero + công thức chỉ số/giá nâng (CORE-05). Mọi số lấy từ GameConfig (data/game_config.json).
##   chỉ số  = Base × stat_growth^(L-1) × milestone_mult^floor(L / milestone_every)
##   giá L→L+1 = cost_base × cost_mult(hero) × cost_growth^(L-1)   (Công đức)
## Một cấp cho cả HP/ATK/DEF (D3). Trần level_cap (D4).

const GameConfig := preload("res://core/game_config.gd")

signal level_changed(hero_id: String, level: int)

## Chế độ mua: 1 / 10 / MODE_MAX.
const MODE_MAX := 0

var levels: Dictionary = {}  # hero_id -> int


func _init() -> void:
	reset()


func reset() -> void:
	levels.clear()
	for id in GameConfig.hero_ids():
		levels[id] = 1


# ---------------------------------------------------------------- công thức (static, dùng cho bot/test)
static func level_cap() -> int:
	return int(GameConfig.hero_upgrade()["level_cap"])


static func hero_def(hero_id: String) -> Dictionary:
	return GameConfig.hero_upgrade()["heroes"].get(hero_id, {})


## stat_name: "hp" | "atk" | "def".
static func stat(hero_id: String, stat_name: String, lv: int) -> float:
	var h := hero_def(hero_id)
	if h.is_empty():
		return 0.0
	var hu := GameConfig.hero_upgrade()
	lv = maxi(1, lv)
	var every := maxi(1, int(hu["milestone_every"]))
	return float(h[stat_name]) * pow(float(hu["stat_growth"]), lv - 1) * pow(float(hu["milestone_mult"]), lv / every)


## Công đức để nâng từ lv lên lv+1.
static func cost(hero_id: String, lv: int) -> float:
	var h := hero_def(hero_id)
	if h.is_empty():
		return INF
	var hu := GameConfig.hero_upgrade()
	return float(hu["cost_base"]) * float(h["cost_mult"]) * pow(float(hu["cost_growth"]), maxi(1, lv) - 1)


## Gợi ý % tăng sức mạnh khi lên 1 cấp (ATK), để hiện "+N%" trong toast.
static func atk_gain_pct(hero_id: String, lv: int) -> int:
	var a := stat(hero_id, "atk", lv)
	if a <= 0.0:
		return 0
	return int(round((stat(hero_id, "atk", lv + 1) / a - 1.0) * 100.0))


# ---------------------------------------------------------------- trạng thái
func level(hero_id: String) -> int:
	return int(levels.get(hero_id, 1))


func is_maxed(hero_id: String) -> bool:
	return level(hero_id) >= level_cap()


func next_cost(hero_id: String) -> float:
	return INF if is_maxed(hero_id) else cost(hero_id, level(hero_id))


## Báo giá mua `mode` (1, 10 hoặc MODE_MAX) với ngân sách `budget`.
## Trả {"levels": số cấp sẽ nâng, "cost": tổng giá, "next_cost": giá cấp kế tiếp, "maxed": bool}.
## Nếu không đủ tiền cho cấp nào: levels = 0 và cost = giá 1 cấp (để UI hiện giá cần có).
func quote(hero_id: String, mode: int, budget: float) -> Dictionary:
	var lv := level(hero_id)
	var room := level_cap() - lv
	if room <= 0:
		return {"levels": 0, "cost": 0.0, "next_cost": INF, "maxed": true}
	var want := room if mode <= MODE_MAX else mini(mode, room)
	var n := 0
	var total := 0.0
	while n < want:
		var c := cost(hero_id, lv + n)
		if total + c > budget + 1e-9:
			break
		total += c
		n += 1
	if n == 0:
		return {"levels": 0, "cost": cost(hero_id, lv), "next_cost": cost(hero_id, lv), "maxed": false}
	return {"levels": n, "cost": total, "next_cost": cost(hero_id, lv + n) if lv + n < level_cap() else INF, "maxed": false}


## Mua nâng cấp. Nguyên tử: trừ ví đúng tổng giá rồi mới tăng cấp. Trả {"ok", "levels", "cost", "reason"}.
## reason: "" | "maxed" | "poor" | "unknown_hero".
func upgrade(hero_id: String, mode: int, wallet) -> Dictionary:
	if not levels.has(hero_id):
		return {"ok": false, "levels": 0, "cost": 0.0, "reason": "unknown_hero"}
	var q := quote(hero_id, mode, wallet.merit)
	if q["maxed"]:
		return {"ok": false, "levels": 0, "cost": 0.0, "reason": "maxed"}
	if int(q["levels"]) <= 0:
		return {"ok": false, "levels": 0, "cost": q["cost"], "reason": "poor"}
	if not wallet.spend(float(q["cost"])):
		return {"ok": false, "levels": 0, "cost": q["cost"], "reason": "poor"}
	levels[hero_id] = level(hero_id) + int(q["levels"])
	level_changed.emit(hero_id, levels[hero_id])
	return {"ok": true, "levels": int(q["levels"]), "cost": q["cost"], "reason": ""}


## Dùng khi nạp save: kẹp [1, cap], id lạ bị bỏ, id thiếu = 1.
func load_levels(src: Dictionary) -> void:
	reset()
	for id in levels:
		if src.has(id) and (typeof(src[id]) == TYPE_INT or typeof(src[id]) == TYPE_FLOAT):
			levels[id] = clampi(int(src[id]), 1, level_cap())
