extends Node2D
## Sân chiến đấu trên màn hình chính: quái chạy từ mép phải vào, va chạm đội Thỉnh Kinh, bị đánh thì bị đẩy lùi, chết thì rơi tài nguyên.
## Node2D là con của main_ui (cùng hệ toạ độ với Hero), thêm SAU các hero để quái vẽ đè lên.
##
## Đội chạy tại chỗ (mặt đường trôi), nên quái đi từ phải sang trái đến "vạch va chạm" CONTACT_X rồi xếp hàng
## (con đầu hàng húc đội, con sau chờ). HÀNG ĐẦU CÓ HAI LÀN: làn 0 trước Ngộ Không (LANE_X[0], GROUND_Y), làn 1 trước Bát Giới
## (LANE_B_X, LANE_B_Y). Quái mới vào làn ít quái hơn (con đầu -> Ngộ Không, con kế -> Bát Giới, rồi xen kẽ), mỗi làn có hàng
## riêng và chỉ con đầu làn húc đội (rung đúng hero của làn). Ngộ Không đang là auto-attack GIẢ (chưa có hệ thống chiến đấu thật):
## cứ ATTACK_EVERY giây đánh con gần nhất trong tầm. Đổi chỗ này sang sát thương thật bằng cách gọi hit_enemy().
##
## Object Pooling: quái, tia chém, số sát thương đều tạo sẵn khi setup(), không new/free lúc chạy.
##
## HAI CHẾ ĐỘ: chưa gọi bind_state() => demo cũ (auto-attack giả, quái vô hạn). Đã gọi bind_state(GameState) => trận THẬT
## theo cân bằng (CORE-05): màn có danh sách quái + boss, quái có chỉ số theo màn, sát thương đội/quái tính bằng CombatModel,
## hạ quái thì cộng Công đức vào ví NGAY (loot "merit" chỉ là hiệu ứng), cả đội hết máu => lùi 1 màn.
##
## Tín hiệu:
##   loot_dropped(global_pos, drops)  drops = [{"kind": "gold"|"merit"|"banhbao", "amount": int}]  -> main_screen chuyển cho LootLayer
##   enemy_defeated(total)             tổng số quái đã hạ
##   party_hit(damage)                 quái húc trúng đội

signal loot_dropped(global_pos: Vector2, drops: Array)
signal enemy_defeated(total: int)
signal party_hit(damage: float)
signal stage_started(stage: int, is_boss: bool)   # chỉ ở chế độ thật
signal merit_gained(amount: float)                # chỉ ở chế độ thật: vừa cộng Công đức vào ví

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const UIFormat := preload("res://assets/ui/main/ui_format.gd")
const GameConfig := preload("res://core/game_config.gd")
const StageModel := preload("res://core/economy/stage_model.gd")
const CombatModel := preload("res://core/economy/combat_model.gd")
## Các loài quái (mỗi loài một pool riêng POOL_SIZE con). Loài của từng loại quái thật nằm ở LOOK[..]["species"].
## Giữ ĐƯỜNG DẪN, load() lần đầu trong _ready rồi giữ trong cache tĩnh (không preload) để editor dựng tài liệu script
## ("Updating scripts documentation") không phải tải scene + texture.
const ENEMY_SCENES := {
	"chuot": "res://assets/enemies/chuot_tieu_yeu/chuot_tieu_yeu.tscn",
	"meo": "res://assets/enemies/meo_tieu_yeu/meo_tieu_yeu.tscn",
}
static var _enemy_scene_cache: Dictionary = {}   # loài -> PackedScene
const DEMO_MEO_CHANCE := 0.4          # demo cũ (chưa bind_state): xác suất đẻ Mèo thay vì Chuột

const GROUND_Y := 1235.0              # mặt đường: chân nhân vật (Slot_*) ở y này trong main_ui
const SPAWN_X := 1080.0               # ngoài mép phải (khung chiến đấu cắt ở 941)
const CONTACT_X := 664.0              # vạch va chạm: ngay trước Ngộ Không (chân Hero ở x~551)
const QUEUE_GAP := 122.0               # khoảng cách xếp hàng giữa các quái
## Hàng đầu của đội có 2 người nên quái chia 2 LÀN: làn 0 đối đầu Ngộ Không (CONTACT_X, GROUND_Y), làn 1 đối đầu Bát Giới
## (đứng xa hơn một chút: Slot_2 = (465,1180)). Quái mới chọn làn đang ít quái hơn => Ngộ Không đang có quái húc thì con kế tiếp
## chạy sang chỗ Bát Giới; hai làn lệch nhau quá 1 con thì con cuối hàng làn nhiều chuyển sang làn ít.
const LANE_B_X := 600.0
const LANE_B_Y := 1180.0
const LANE_X := [CONTACT_X, LANE_B_X]
const LANE_Y := [GROUND_Y, LANE_B_Y]
const LANE_SHIFT_SPEED := 260.0        # px/s: quái đổi làn trượt dọc theo trục y
## Thứ tự vẽ theo chiều sâu (y chân lớn = gần camera = vẽ sau): Bát Giới < quái làn 1 < Ngộ Không < quái làn 0 < FX kỹ năng.
const Z_LANE1 := 1
const Z_HERO_FRONT := 2                # Ngộ Không (hero làn gần)
const Z_LANE0 := 3
const Z_SKILL_FX := 4                  # FX kỹ năng (main_screen) vẫn đè lên mọi hero/quái
const Z_LANE_OF := [Z_LANE0, Z_LANE1]
const POOL_SIZE := 8
const LANES := [-14.0, 6.0, -4.0, 16.0]   # lệch y luân phiên để quái xếp hàng không đè khít nhau
const MAX_ALIVE := 5
const SPAWN_EVERY := Vector2(1.0, 1.8)

const ATTACK_EVERY := 0.75
const ATTACK_REACH := 340.0           # đánh được quái cách vạch va chạm tối đa bấy nhiêu px
const DAMAGE := Vector2(16.0, 24.0)
const CRIT_CHANCE := 0.18
const KNOCK := 560.0                  # vận tốc đẩy lùi (px/s) => lùi ~ KNOCK^2/(2*1900) ~ 82px
const KNOCK_CRIT := 820.0
const CLONE_DAMAGE := Vector2(34.0, 46.0)   # sát thương mỗi nhát chém của phân thân (placeholder)
const CLONE_KNOCK := 760.0
const CLONE_REACH := 260.0                  # nhát chém trúng quái cách điểm chém tối đa bấy nhiêu px
const C_SHIELD := Color("9eeaff")           # số sát thương khiên gánh
const C_MERIT := Color("ff8fc8")            # màu sen hồng cho số Công đức bay lên

## Dáng quái theo loại: loài (sprite) + cỡ + màu phủ. Yêu Quản Lý (trâu bò, 2x máu) là Mèo Tiểu Yêu có art riêng;
## các loại còn lại vẫn mượn sprite Chuột Tiểu Yêu, đổi màu + cỡ cho tới khi có art riêng.
const LOOK := {
	"thuc_tap": {"species": "chuot", "scale": 0.9, "tint": Color(1.0, 1.0, 1.0)},
	"quan_ly": {"species": "meo", "scale": 1.12, "tint": Color(1.0, 1.0, 1.0)},
	"deadline": {"species": "chuot", "scale": 1.0, "tint": Color(1.0, 0.68, 0.62)},
	"boss": {"species": "chuot", "scale": 1.85, "tint": Color(0.88, 0.80, 1.0)},
}
const INTERMISSION := 1.2             # nghỉ giữa 2 màn
const INTERMISSION_WIPE := 2.0        # nghỉ sau khi cả đội gục

var enabled := true
var hero: Control                     # hero đứng đầu (rung nhẹ khi bị húc); có thể null
var hero_b: Control                   # hero thứ hai hàng đầu (Bát Giới): rung khi quái làn 1 húc; có thể null
var kills := 0
var _spawned := 0

var _pool: Array[Node2D] = []
var _alive: Array[Node2D] = []
var _spawn_cd := 0.4
var _atk_cd := 0.6
var _hero_tween: Tween
var _hero_base_x := 0.0
var _hero_b_tween: Tween
var _hero_b_base_x := 0.0
var _sparks: Array[HitSpark] = []
var _numbers: Array[Label] = []

var coaching                           # CoachingSkill (core/skills/coaching_skill.gd) hoặc null: khiên gánh sát thương trước khi trừ máu đội
var nghi_trua                          # NghiTruaSkill (core/skills/nghi_trua_skill.gd) hoặc null: buff +ATK/+DEF cả đội
var state                              # GameState (core/economy/game_state.gd) hoặc null = demo cũ
var _stage_list: Array = []
var _stage_idx := 0                    # đã đẻ bao nhiêu quái của màn này
var _pause := 0.0                      # đếm ngược nghỉ giữa màn (không đẻ/đánh)


## Tia chém khi trúng đòn: vòng tròn + các tia, vẽ bằng _draw (không cần texture).
class HitSpark extends Node2D:
	var p := 0.0
	var big := false
	var busy := false

	func _draw() -> void:
		var n := 9 if big else 7
		var r0 := 14.0 + 26.0 * p
		var r1 := (46.0 if big else 34.0) + 70.0 * p
		var w := (1.0 - p) * (9.0 if big else 6.0)
		for pass_i in 2:
			var col := Color("3a1c0e") if pass_i == 0 else (Color("ffd23c") if big else Color("fff1d0"))
			var extra := 4.0 if pass_i == 0 else 0.0
			for i in n:
				var a := TAU * i / n + 0.35
				draw_line(Vector2.from_angle(a) * r0, Vector2.from_angle(a) * r1, col, maxf(w + extra, 0.0))
			draw_arc(Vector2.ZERO, 18.0 + 46.0 * p, 0.0, TAU, 28, Color(col, 1.0 - p), maxf(w * 0.6 + extra, 0.0))

	func play() -> void:
		busy = true
		visible = true
		p = 0.0
		scale = Vector2.ONE * (1.25 if big else 1.0)
		rotation = randf() * TAU
		var tw := create_tween()
		tw.tween_method(_set_p, 0.0, 1.0, 0.24).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_done)

	func _set_p(v: float) -> void:
		p = v
		queue_redraw()

	func _done() -> void:
		visible = false
		busy = false


func _ready() -> void:
	y_sort_enabled = true
	for species in ENEMY_SCENES:
		if not _enemy_scene_cache.has(species):
			_enemy_scene_cache[species] = load(ENEMY_SCENES[species])
		var scene: PackedScene = _enemy_scene_cache[species]
		for i in POOL_SIZE:
			var e: Node2D = scene.instantiate()
			e.set_meta("species", species)
			add_child(e)
			e.visible = false
			e.set_process(false)
			e.defeated.connect(_on_defeated.bind(e))
			e.died.connect(_on_died.bind(e))
			e.attacked.connect(_on_attacked.bind(e))
			_pool.append(e)
	for i in 6:
		var s := HitSpark.new()
		s.visible = false
		s.z_index = 60
		add_child(s)
		_sparks.append(s)
	for i in 10:
		var l := UIKit.label("", 44, UIKit.C_TEXT, 7, HORIZONTAL_ALIGNMENT_CENTER)
		l.size = Vector2(220, 56)
		l.pivot_offset = l.size * 0.5
		l.visible = false
		l.z_index = 70
		add_child(l)
		_numbers.append(l)
	if hero != null:
		_hero_base_x = hero.position.x


## hero_node: Hero đứng đầu hàng (để rung khi bị húc); second_node: người thứ hai hàng đầu (Bát Giới), có thể bỏ trống.
func setup(hero_node: Control, second_node: Control = null) -> void:
	hero = hero_node
	_hero_base_x = hero.position.x
	hero.z_index = Z_HERO_FRONT
	hero_b = second_node
	if hero_b != null:
		_hero_b_base_x = hero_b.position.x


## Chuyển sang trận thật theo GameState. Gọi 1 lần sau setup().
func bind_state(gs) -> void:
	state = gs
	_start_stage(0.6)


func _start_stage(pause: float) -> void:
	_stage_list = StageModel.spawn_list(state.stage)
	_stage_idx = 0
	_pause = pause
	_spawn_cd = 0.3
	state.begin_stage()
	stage_started.emit(state.stage, StageModel.is_boss(state.stage))


func _process(delta: float) -> void:
	if not enabled:
		return
	if state != null:
		if _pause > 0.0:
			_pause -= delta
			_update_queue(delta)
			return
		state.party_hp = minf(state.party_max(), state.party_hp + CombatModel.heal_per_s(state.progress.levels) * delta)
	_spawn_cd -= delta
	if _spawn_cd <= 0.0:
		_spawn_cd = randf_range(SPAWN_EVERY.x, SPAWN_EVERY.y)
		if _alive.size() < MAX_ALIVE and not _pool.is_empty() and (state == null or _stage_idx < _stage_list.size()):
			_spawn_enemy()
	_update_queue(delta)
	_atk_cd -= delta
	if _atk_cd <= 0.0:
		_atk_cd = ATTACK_EVERY
		_auto_attack()


## Loài của con sắp đẻ: chế độ thật theo loại quái trong danh sách màn, demo cũ thì ngẫu nhiên.
func _next_species() -> String:
	if state != null:
		var look: Dictionary = LOOK.get(str(_stage_list[_stage_idx]["type"]), LOOK["thuc_tap"])
		return str(look["species"])
	return "meo" if randf() < DEMO_MEO_CHANCE else "chuot"


## Lấy 1 quái rảnh của loài này ra khỏi pool (null nếu hết).
func _take_from_pool(species: String) -> Node2D:
	for i in range(_pool.size() - 1, -1, -1):
		if _pool[i].get_meta("species") == species:
			var e: Node2D = _pool[i]
			_pool.remove_at(i)
			return e
	return null


func _spawn_enemy() -> void:
	var e := _take_from_pool(_next_species())
	if e == null:
		return
	e.reset()
	e.set_process(true)
	var lane := _emptier_lane()
	e.set_meta("lane", lane)
	e.z_index = Z_LANE_OF[lane]
	e.set_meta("jit", LANES[_spawned % LANES.size()] * 0.5)
	e.position = Vector2(SPAWN_X + randf_range(0.0, 60.0), _lane_y(e))
	_spawned += 1
	e.move_speed = randf_range(430.0, 510.0)
	if state != null:
		_apply_enemy_data(e, _stage_list[_stage_idx])
		_stage_idx += 1
	e.stop_x = LANE_X[lane] + QUEUE_GAP * _lane_count(lane)
	e.launch(e.stop_x)
	_alive.append(e)


func _lane(e: Node2D) -> int:
	return int(e.get_meta("lane", 0))


func _lane_y(e: Node2D) -> float:
	return float(LANE_Y[_lane(e)]) + float(e.get_meta("jit", 0.0))


func _lane_count(lane: int) -> int:
	var n := 0
	for e in _alive:
		if e.is_alive() and _lane(e) == lane:
			n += 1
	return n


## Làn ít quái hơn (bằng nhau thì làn 0 = Ngộ Không): con đầu tiên đến Ngộ Không, con kế sang Bát Giới, rồi xen kẽ.
func _emptier_lane() -> int:
	return 0 if _lane_count(0) <= _lane_count(1) else 1

## Gán chỉ số theo màn + dáng theo loại cho 1 quái vừa lấy từ pool (chỉ chế độ thật).
func _apply_enemy_data(e: Node2D, data: Dictionary) -> void:
	var look: Dictionary = LOOK.get(str(data["type"]), LOOK["thuc_tap"])
	e.max_hp = float(data["hp"])
	e.hp = e.max_hp
	e.attack_interval = float(GameConfig.combat()["enemy_attack_interval"])
	e.scale = Vector2.ONE * float(look["scale"])
	e.modulate = look["tint"]
	e.set_meta("edata", data)



## Mỗi làn: quái sống xếp theo x (gần đội nhất trước) => con đầu làn đứng ở vạch va chạm của làn và là con duy nhất của làn húc đội.
## Hai làn lệch quá 1 con thì con cuối làn nhiều chuyển sang làn ít; quái trượt dần về y của làn mới.
func _update_queue(delta: float = 0.0) -> void:
	if _lane_count(0) - _lane_count(1) >= 2:
		_move_rearmost(0, 1)
	elif _lane_count(1) - _lane_count(0) >= 2:
		_move_rearmost(1, 0)
	for lane in 2:
		var live: Array[Node2D] = []
		for e in _alive:
			if e.is_alive() and _lane(e) == lane:
				live.append(e)
		live.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
		for i in live.size():
			live[i].stop_x = LANE_X[lane] + QUEUE_GAP * i
			live[i].attack_enabled = (i == 0)
			live[i].position.y = move_toward(live[i].position.y, _lane_y(live[i]), LANE_SHIFT_SPEED * delta)


func _move_rearmost(from_lane: int, to_lane: int) -> void:
	var rear: Node2D = null
	for e in _alive:
		if e.is_alive() and _lane(e) == from_lane and (rear == null or e.position.x > rear.position.x):
			rear = e
	if rear != null:
		rear.set_meta("lane", to_lane)
		rear.z_index = Z_LANE_OF[to_lane]


## Quái sống gần đội nhất trong tầm đánh (null nếu không có). Ngộ Không ưu tiên quái làn của mình (làn 0), hết thì mới đánh sang làn Bát Giới.
func _pick_target() -> Node2D:
	var best := [null, null]
	for e in _alive:
		if not e.is_alive():
			continue
		var l := _lane(e)
		if e.position.x > LANE_X[l] + ATTACK_REACH:
			continue
		if best[l] == null or e.position.x < best[l].position.x:
			best[l] = e
	return best[0] if best[0] != null else best[1]


## Hết hồi đòn: gặp quái trong tầm thì Ngộ Không vụt gậy (anim Attack_Swing), sát thương rơi đúng lúc gậy trúng (signal attack_hit).
## Hero không có anim đánh (hoặc đang đứng khựng) thì gây sát thương ngay.
func _auto_attack() -> void:
	if state != null and _pause > 0.0:
		return
	if _pick_target() == null:
		return
	if hero != null and hero.has_method("play_attack") and hero.call("play_attack"):
		var sig := Signal(hero, "attack_hit")
		if not sig.is_connected(_strike):
			sig.connect(_strike)
		return
	_strike()


## Nhát gậy trúng: chọn lại quái gần nhất (quái cũ có thể đã chết/bị đẩy lùi trong lúc vung) rồi gây sát thương.
func _strike() -> void:
	if not enabled or (state != null and _pause > 0.0):
		return
	var target := _pick_target()
	if target == null:
		return
	var crit := randf() < CRIT_CHANCE
	if state != null:
		# Mỗi nhịp = sát thương cả đội trong ATTACK_EVERY giây. Chí mạng x2, nền chia (1+tỉ lệ) để kỳ vọng đúng bằng DPS cân bằng.
		var edata: Dictionary = target.get_meta("edata", {})
		var volley := CombatModel.team_dps(state.progress.levels, float(edata.get("def", 0.0)), atk_mult()) * ATTACK_EVERY
		var base := volley / (1.0 + CRIT_CHANCE)
		hit_enemy(target, maxf(1.0, roundf(base * (2.0 if crit else 1.0))), crit)
		return
	var dmg := roundf(randf_range(DAMAGE.x, DAMAGE.y) * (2.0 if crit else 1.0))
	hit_enemy(target, dmg, crit)


## Hệ số buff tấn công / phòng thủ của đội từ Nghỉ Trưa Nạp Năng Lượng (1.0 khi không có buff).
func atk_mult() -> float:
	return nghi_trua.atk_mult() if nghi_trua != null else 1.0


func def_mult() -> float:
	return nghi_trua.def_mult() if nghi_trua != null else 1.0


## Quái sống gần đội nhất (null nếu chưa có con nào). Dùng để chọn điểm đích cho kỹ năng.
func front_enemy() -> Node2D:
	var best: Node2D = null
	for e in _alive:
		if e.is_alive() and (best == null or e.position.x < best.position.x):
			best = e
	return best


## Đang giao tranh: không nghỉ giữa màn và có quái sống trong tầm đánh. AUTO dùng skill chỉ tung khi true (khỏi phí chiêu lúc chưa có quái).
func in_combat() -> bool:
	if not enabled or (state != null and _pause > 0.0):
		return false
	return _pick_target() != null


## Choáng mọi quái đang sống (kỹ năng Coaching). Boss chỉ chịu boss_mult của thời gian. Trả danh sách toạ độ main_ui chân các quái bị choáng.
func stun_all(seconds: float, boss_mult: float = 1.0) -> Array:
	var feet: Array = []
	for e in _alive:
		if not e.is_alive():
			continue
		var boss := str((e.get_meta("edata", {}) as Dictionary).get("type", "")) == "boss"
		e.stun_for(seconds * (boss_mult if boss else 1.0))
		feet.append(e.position)
	return feet


## Toạ độ main_ui chân các quái đang sống (để VFX nổ sao choáng đúng chỗ).
func enemy_feet() -> Array:
	var feet: Array = []
	for e in _alive:
		if e.is_alive():
			feet.append(e.position)
	return feet


## Phân thân chém trúng tại pos (toạ độ main_ui): trúng quái sống gần điểm đó nhất (trong CLONE_REACH), không có thì hụt.
## Trả true nếu có trúng.
func clone_strike(pos: Vector2) -> bool:
	var best: Node2D = null
	var best_d := CLONE_REACH
	for e in _alive:
		if not e.is_alive():
			continue
		var d := absf(e.position.x - pos.x) + absf(e.position.y - pos.y) * 0.5
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return false
	var cdmg := roundf(randf_range(CLONE_DAMAGE.x, CLONE_DAMAGE.y))
	if state != null:
		var edata: Dictionary = best.get_meta("edata", {})
		var ngo := float(state.progress.stat("ngo_khong", "atk", state.progress.level("ngo_khong")))
		cdmg = maxf(1.0, roundf(CombatModel.mitigated(ngo * atk_mult(), float(edata.get("def", 0.0))) * float(GameConfig.combat()["clone_strike_atk_mult"])))
	hit_enemy(best, cdmg, false, CLONE_KNOCK)
	return true


## Gây sát thương lên 1 quái (auto-attack, Phân Thân... đều gọi hàm này). Trả true nếu hạ gục.
## knock_override > 0: dùng vận tốc đẩy lùi này thay cho mặc định.
func hit_enemy(e: Node2D, dmg: float, crit: bool = false, knock_override: float = 0.0) -> bool:
	var knock := knock_override if knock_override > 0.0 else (KNOCK_CRIT if crit else KNOCK)
	var killed: bool = e.take_damage(dmg, knock)
	_spark(e.position + Vector2(-34.0, -112.0), crit)
	_number(e.position + Vector2(0.0, -e.display_height * e.scale.y - 18.0), UIFormat.compact(dmg), UIKit.C_GOLD if crit else UIKit.C_TEXT, crit)
	# đòn đẩy văng con đứng sát phía sau nó
	for o in _alive:
		if o != e and o.is_alive() and _lane(o) == _lane(e) and o.position.x > e.position.x and o.position.x - e.position.x < QUEUE_GAP * 1.3:
			o.push(knock * 0.45)
	return killed


func _on_defeated(_dir: Vector2, e: Node2D) -> void:
	kills += 1
	var drops := _roll_drops()
	if state != null:
		var edata: Dictionary = e.get_meta("edata", {})
		var merit := float(edata.get("merit", 0.0))
		# Công đức vào ví ngay lúc hạ quái (chính xác, không phụ thuộc người chơi có nhặt loot hay không).
		var cleared: bool = state.on_enemy_killed(edata)
		merit_gained.emit(merit)
		drops.append({"kind": "merit", "amount": maxi(1, int(round(merit))), "cosmetic": true})
		_number(e.position + Vector2(0.0, -e.display_height * e.scale.y - 66.0), "+" + UIFormat.compact(merit), C_MERIT, false)
		loot_dropped.emit(to_global(e.position), drops)
		enemy_defeated.emit(kills)
		if cleared:
			state.on_stage_cleared()
			_start_stage(INTERMISSION)
		return
	loot_dropped.emit(to_global(e.position), drops)
	enemy_defeated.emit(kills)


func _on_died(e: Node2D) -> void:
	_alive.erase(e)
	e.set_process(false)
	e.visible = false
	_pool.append(e)


func _on_attacked(damage: float, e: Node2D) -> void:
	if state != null:
		if _pause > 0.0:
			return
		var edata: Dictionary = e.get_meta("edata", {})
		var c := GameConfig.combat()
		damage = roundf(CombatModel.mitigated(float(edata.get("atk", damage)), CombatModel.effective_def(state.progress.levels, def_mult())) * float(c["stun_incoming"]))
		damage = maxf(1.0, damage)
		var absorbed := 0.0
		if coaching != null and coaching.shield_active():
			var rest: float = coaching.absorb(damage)
			absorbed = damage - rest
			damage = rest
		if absorbed > 0.0:
			_number(Vector2(LANE_X[_lane(e)] - 90.0, e.position.y - 190.0), "Khiên -" + UIFormat.compact(absorbed), C_SHIELD, false)
		state.party_hp -= damage
		if damage <= 0.0:
			# khiên gánh hết: quái vẫn húc nhưng đội không mất máu
			_spark(Vector2(LANE_X[_lane(e)] - 70.0, e.position.y - 120.0), false)
			return
	party_hit.emit(damage)
	var hit_pt := Vector2(LANE_X[_lane(e)] - 70.0, e.position.y - 120.0)
	_spark(hit_pt, false)
	_number(hit_pt + Vector2(-20.0, -50.0), "-" + UIFormat.compact(damage), UIKit.C_RED, false)
	_shake_hero(_lane(e))
	if state != null and state.party_hp <= 0.0:
		_wipe()


## Hero bị húc rung nhẹ: làn 0 = Ngộ Không, làn 1 = Bát Giới (không có node thì bỏ qua).
func _shake_hero(lane: int) -> void:
	var h: Control = hero if lane == 0 else hero_b
	if h == null:
		return
	var base_x := _hero_base_x if lane == 0 else _hero_b_base_x
	var tw: Tween = _hero_tween if lane == 0 else _hero_b_tween
	if tw != null and tw.is_valid():
		tw.kill()
	h.position.x = base_x
	tw = create_tween()
	tw.tween_property(h, "position:x", base_x - 9.0, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "position:x", base_x, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if lane == 0:
		_hero_tween = tw
	else:
		_hero_b_tween = tw


## Cả đội hết máu: dọn sân, lùi 1 màn (không phạt tiền/cấp), nghỉ rồi bắt đầu lại.
func _wipe() -> void:
	if coaching != null:
		coaching.clear_shield()
	if nghi_trua != null:
		nghi_trua.clear_buff()
	for e in _alive:
		e.reset()                # dừng mọi tween (kể cả quái đang ngã) để không phát died lần nữa
		e.set_process(false)
		e.visible = false
		_pool.append(e)
	_alive.clear()
	state.on_party_wiped()
	_start_stage(INTERMISSION_WIPE)


## Bảng rơi của Chuột Tiểu Yêu: vàng chắc chắn (chia 3-4 đồng), Ngọc Công Đức hiếm (chỉ demo cũ), bánh bao rất hiếm.
## Chế độ thật: Công đức KHÔNG tính ở đây (đã cộng vào ví lúc hạ quái, xem _on_defeated); loot merit chỉ là hiệu ứng.
func _roll_drops() -> Array:
	var drops: Array = []
	var gold := randi_range(260, 420)
	var n := randi_range(3, 4)
	for i in n:
		var part := gold / n
		if i == 0:
			part += gold - part * n
		drops.append({"kind": "gold", "amount": part})
	if state == null and randf() < 0.30:
		drops.append({"kind": "merit", "amount": 1})
	if randf() < 0.15:
		drops.append({"kind": "banhbao", "amount": 5})
	return drops


func _spark(pos: Vector2, big: bool) -> void:
	for s in _sparks:
		if not s.busy:
			s.big = big
			s.position = pos
			s.play()
			return


func _number(pos: Vector2, text: String, color: Color, big: bool) -> void:
	var l: Label = null
	for c in _numbers:
		if not c.visible:
			l = c
			break
	if l == null:
		return
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 56 if big else 44)
	l.position = pos - l.size * 0.5 + Vector2(randf_range(-14.0, 14.0), 0.0)
	l.modulate = Color.WHITE
	l.scale = Vector2.ONE * 0.5
	l.visible = true
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE * (1.25 if big else 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 74.0, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.45)
	tw.chain().tween_callback(func() -> void: l.visible = false)
