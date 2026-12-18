extends RefCounted
## Công thức chiến đấu gộp của đội 5 hero (CORE-02/06 mức xấp xỉ, khớp tools/balance_sim.py).
## Dùng cho (a) trận thật trong battle_field (liên tục theo giây), (b) bot cân bằng giải tích (fight_stage).
## Sát thương thực = atk² / (atk + def).

const GameConfig := preload("res://core/game_config.gd")
const HeroProgress := preload("res://core/economy/hero_progress.gd")
const StageModel := preload("res://core/economy/stage_model.gd")


static func mitigated(atk: float, def: float) -> float:
	if atk <= 0.0:
		return 0.0
	return atk * atk / (atk + maxf(0.0, def))


## Tổng HP đội (đội dùng chung 1 "bể máu").
static func party_hp(levels: Dictionary) -> float:
	var tot := 0.0
	for id in levels:
		tot += HeroProgress.stat(id, "hp", int(levels[id]))
	return tot


## DPS cả đội lên 1 mục tiêu có DEF = enemy_def, CHƯA nhân attack_uptime (trận thật các hero đánh liên tục).
## atk_mult: hệ số buff tấn công của skill (vd Nghỉ Trưa 1.15) nhân vào ATK từng hero TRƯỚC khi trừ giáp.
static func team_dps(levels: Dictionary, enemy_def: float, atk_mult: float = 1.0) -> float:
	var c := GameConfig.combat()
	var sum := 0.0
	for id in levels:
		var aps := float(HeroProgress.hero_def(id).get("atk_speed", 1.0))
		sum += mitigated(HeroProgress.stat(id, "atk", int(levels[id])) * atk_mult, enemy_def) * aps
	return sum * float(c["buff_team_atk"])


## DEF hiệu dụng của đội khi bị đánh: Tank hứng tank_aggro số đòn, còn lại chia đều.
## def_mult: hệ số buff phòng thủ của skill (vd Nghỉ Trưa 1.10) nhân vào DEF hiệu dụng.
static func effective_def(levels: Dictionary, def_mult: float = 1.0) -> float:
	var c := GameConfig.combat()
	var avg := 0.0
	var tank_def := 0.0
	var tank_found := false
	for id in levels:
		var d := HeroProgress.stat(id, "def", int(levels[id]))
		avg += d
		if str(HeroProgress.hero_def(id).get("role", "")) == "tank":
			tank_def = d
			tank_found = true
	avg /= maxf(1.0, float(levels.size()))
	var aggro := float(c["tank_aggro"]) if tank_found else 0.0
	return (aggro * tank_def + (1.0 - aggro) * avg) * def_mult


## Sát thương/giây 1 quái gây lên đội (đã trừ giáp, nhân giảm sát thương do choáng).
static func enemy_dps(enemy_atk: float, levels: Dictionary) -> float:
	var c := GameConfig.combat()
	return mitigated(enemy_atk, effective_def(levels)) / float(c["enemy_attack_interval"]) * float(c["stun_incoming"])


## HP hồi/giây của cả đội (Sa Tăng).
static func heal_per_s(levels: Dictionary) -> float:
	return float(GameConfig.combat()["heal_pct_per_s"]) * party_hp(levels)


# ---------------------------------------------------------------- mô phỏng giải tích 1 màn (bot, T10)
## Trả {time, alive, merit, ttk_norm, team_dps, party_hp}. Khớp balance_sim.fight_stage (có attack_uptime).
static func fight_stage(levels: Dictionary, stage: int) -> Dictionary:
	var c := GameConfig.combat()
	var uptime := float(c["attack_uptime"])
	var walk := float(c["spawn_walk_s"])
	var boss := StageModel.is_boss(stage)
	var mobs := StageModel.spawn_list(stage)
	var tot_hp := party_hp(levels)
	var heal := heal_per_s(levels)
	var base := StageModel.base_enemy(stage)
	var edef := float(base["def"])
	# Python dùng DEF = ratio × ATK "chuẩn" của màn cho mọi loại quái trong team_dps (không theo từng loại).
	var dps := team_dps(levels, edef) * uptime
	var t := 0.0
	var hp_pool := tot_hp
	var merit := 0.0
	var alive := true
	for m in mobs:
		var kill_t: float = float(m["hp"]) / dps
		var e_dps := enemy_dps(float(m["atk"]), levels)
		hp_pool += heal * kill_t - e_dps * kill_t
		hp_pool = minf(hp_pool, tot_hp)
		t += kill_t + (0.0 if boss else walk / 2.0)
		merit += float(m["merit"])
		if hp_pool <= 0.0:
			alive = false
			break
		hp_pool = minf(tot_hp, hp_pool + heal * walk / 2.0)
	var ttk_norm := float(base["hp"]) * float(GameConfig.stage()["enemy_types"]["thuc_tap"]["hp"]) / dps
	return {"time": t, "alive": alive, "merit": merit, "ttk_norm": ttk_norm, "team_dps": dps, "party_hp": tot_hp}
