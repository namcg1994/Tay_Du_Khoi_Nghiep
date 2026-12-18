extends RefCounted
## Bot cân bằng (giải tích): người chơi chăm luôn mua cấp RẺ nhất mua được, đánh qua màn bằng CombatModel.fight_stage.
## Port 1:1 của simulate() trong tools/balance_sim.py — dùng để kiểm nhịp (nâng đầu ≤60s, ≥5 lần nâng trong 3 phút,
## boss chương 1 thắng 8–16 phút) trên đúng công thức trong game. Không chạm scene/ngẫu nhiên.

const GameConfig := preload("res://core/game_config.gd")
const HeroProgress := preload("res://core/economy/hero_progress.gd")
const CombatModel := preload("res://core/economy/combat_model.gd")

const MARKS := [60, 180, 300, 600, 900, 1200, 1800, 3600]


## Trả {first_up_t, ups_at: {mốc giây: số lần nâng}, stage_at: {mốc giây: màn}, stage_done: {màn: giây xong lần đầu}, deaths, levels, t}.
static func run(max_minutes: float = 60.0) -> Dictionary:
	var progress := HeroProgress.new()
	var ids: Array = GameConfig.hero_ids()
	var wallet := float(GameConfig.hero_upgrade()["start_merit"])
	var stage := 1
	var t := 0.0
	var ups := 0
	var deaths := 0
	var first_up_t := -1.0
	var stage_done := {}
	var ups_at := {}
	var stage_at := {}
	var marks: Array = MARKS.duplicate()
	var cap := HeroProgress.level_cap()
	while t < max_minutes * 60.0:
		var bought := true
		while bought:
			bought = false
			var cheapest := ""
			var best := INF
			for id in ids:
				if progress.is_maxed(id):
					continue
				var c := HeroProgress.cost(id, progress.level(id))
				if c < best:
					best = c
					cheapest = id
			if cheapest != "" and wallet >= best:
				wallet -= best
				progress.levels[cheapest] = progress.level(cheapest) + 1
				ups += 1
				bought = true
				if first_up_t < 0.0:
					first_up_t = t
		var f := CombatModel.fight_stage(progress.levels, stage)
		t += float(f["time"])
		if f["alive"]:
			wallet += float(f["merit"])
			if not stage_done.has(stage):
				stage_done[stage] = t
			stage += 1
		else:
			deaths += 1
			wallet += float(f["merit"]) * 0.5
			stage = maxi(1, stage - 1)
		while not marks.is_empty() and t >= marks[0]:
			var m: int = marks.pop_front()
			ups_at[m] = ups
			stage_at[m] = stage
	return {"first_up_t": first_up_t, "ups_at": ups_at, "stage_at": stage_at, "stage_done": stage_done,
			"deaths": deaths, "levels": progress.levels.duplicate(), "t": t, "cap": cap}
