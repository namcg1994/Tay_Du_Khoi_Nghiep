extends RefCounted
## Skill "Nghỉ Trưa Nạp Năng Lượng" (Bát Giới, ô kỹ năng 2): timing 30 fps/60 khung, buff +15% ATK / +10% DEF cả đội, hồi chiêu, nối vào màn Main.
## TC-SKL-13..26 (20-22: VFX 4 key pose; 23: 6 khung hiệu ứng phát sáng; 24: hào quang lửa buff công; 25: quả cầu khiên buff thủ từng đồng đội; 26: icon riêng của nút kỹ năng)

const GameConfig := preload("res://core/game_config.gd")
const CombatModel := preload("res://core/economy/combat_model.gd")
const NghiTruaSkill := preload("res://core/skills/nghi_trua_skill.gd")
const SCENE := "res://assets/ui/main/main_screen.tscn"


func _skill():
	GameConfig.reset()
	return NghiTruaSkill.new()


func _mount(r) -> Node:
	var scr := (load(SCENE) as PackedScene).instantiate()
	scr.persist = false
	await r.mount(scr)
	return scr


func test_config_numbers(r) -> void:
	var s = _skill()
	r.approx("TC-SKL-13", s.cfg("atk_buff"), 0.15, 1e-9, "buff tấn công +15% (theo GD)")
	r.approx("TC-SKL-13", s.cfg("def_buff"), 0.10, 1e-9, "buff phòng thủ +10% (theo GD)")
	r.approx("TC-SKL-13", s.cfg("buff_duration"), 17.0, 1e-9, "buff kéo dài 17 s (10 s + 7 s theo yêu cầu 2026-12-18)")
	r.approx("TC-SKL-13", s.total_time(), 2.0, 1e-9, "60 khung / 30 fps = 2.0 s")
	r.approx("TC-SKL-13", s.effect_time(), 1.5, 1e-9, "khung 45 = 1.5 s")
	r.check("TC-SKL-13", s.atk_mult() == 1.0 and s.def_mult() == 1.0, "chưa tung: hệ số nhân = 1.0")
	var cases := {0: "pull_out", 14: "pull_out", 15: "eat", 44: "eat", 45: "recovery", 59: "recovery"}
	for f in cases:
		r.check("TC-SKL-13", s.phase_at((float(f) + 0.01) / 30.0) == cases[f], "khung %d -> %s (nhận %s)" % [f, cases[f], s.phase_at((float(f) + 0.01) / 30.0)])
	r.check("TC-SKL-13", s.phase_at(2.0) == "idle" and s.phase_at(-1.0) == "idle", "ngoài 0..60 khung: idle")


func test_cast_buff_timing_and_cooldown(r) -> void:
	var s = _skill()
	var applied: Array = []
	var ended := [0]
	var finished := [0]
	s.buff_applied.connect(func(a: float, d: float) -> void: applied.append([a, d]))
	s.buff_ended.connect(func() -> void: ended[0] += 1)
	s.finished.connect(func() -> void: finished[0] += 1)
	r.check("TC-SKL-14", s.is_ready() and s.cast(), "mới vào game: tung được")
	r.check("TC-SKL-14", not s.cast() and not s.is_ready(), "đang tung dở: không tung chồng")
	r.approx("TC-SKL-14", s.cooldown_left, s.cfg("cooldown"), 1e-9, "hồi chiêu tính từ lúc tung")
	s.tick(1.49)
	r.check("TC-SKL-15", applied.is_empty() and not s.buff_active() and s.atk_mult() == 1.0, "1.49 s (khung 44.7): đang ăn, chưa có buff")
	s.tick(0.02)
	r.check("TC-SKL-15", applied.size() == 1 and s.buff_active(), "1.51 s (khung 45.3): áp buff đúng 1 lần")
	r.approx("TC-SKL-15", float(applied[0][0]), 1.15, 1e-9, "buff_applied: ATK x1.15")
	r.approx("TC-SKL-15", float(applied[0][1]), 1.10, 1e-9, "buff_applied: DEF x1.10")
	r.approx("TC-SKL-15", s.atk_mult(), 1.15, 1e-9, "atk_mult 1.15")
	r.approx("TC-SKL-15", s.def_mult(), 1.10, 1e-9, "def_mult 1.10")
	s.tick(0.5)
	r.check("TC-SKL-15", finished[0] == 1 and not s.is_casting() and applied.size() == 1, "quá 2.0 s: finished đúng 1 lần, không áp lại")
	r.check("TC-SKL-16", s.buff_active(), "hoạt cảnh xong nhưng buff vẫn còn (17 s)")
	s.tick(s.buff_left - 0.05)   # còn sát hết giờ
	r.check("TC-SKL-16", s.buff_active() and ended[0] == 0, "gần hết giờ: buff còn")
	s.tick(0.1)
	r.check("TC-SKL-16", not s.buff_active() and ended[0] == 1 and s.atk_mult() == 1.0 and s.def_mult() == 1.0, "hết buff_duration: buff mất, buff_ended phát 1 lần, hệ số về 1.0")
	r.check("TC-SKL-16", not s.is_ready(), "buff hết nhưng vẫn đang hồi chiêu (25 s)")
	s.tick(s.cfg("cooldown"))
	r.check("TC-SKL-16", s.is_ready() and s.cooldown_left == 0.0, "hết hồi chiêu: sẵn sàng, không âm")
	# clear_buff / reset
	var u = _skill()
	u.cast()
	u.tick(1.6)
	u.clear_buff()
	r.check("TC-SKL-16", not u.buff_active() and u.def_mult() == 1.0, "clear_buff xoá buff ngay")
	u.reset()
	r.check("TC-SKL-16", u.is_ready() and not u.is_casting(), "reset: sẵn sàng, không tung dở")


func test_combat_model_multipliers(r) -> void:
	GameConfig.reset()
	var levels := {"ngo_khong": 1, "duong_tang": 1, "bat_gioi": 1}
	var base := CombatModel.team_dps(levels, 5.0)
	var buffed := CombatModel.team_dps(levels, 5.0, 1.15)
	r.check("TC-SKL-17", buffed > base, "ATK +15%% => DPS tăng (%.2f -> %.2f)" % [base, buffed])
	r.check("TC-SKL-17", buffed >= base * 1.15 - 1e-9, "DPS tăng >= 15% (atk²/(atk+def) siêu tuyến tính: giáp địch càng bị lấn át)")
	r.approx("TC-SKL-17", CombatModel.team_dps(levels, 0.0, 1.15), CombatModel.team_dps(levels, 0.0) * 1.15, 1e-6, "địch DEF=0 => DPS tăng đúng x1.15")
	var d0 := CombatModel.effective_def(levels)
	r.approx("TC-SKL-17", CombatModel.effective_def(levels, 1.10), d0 * 1.10, 1e-9, "DEF hiệu dụng x1.10")
	r.approx("TC-SKL-17", CombatModel.effective_def(levels, 1.0), d0, 1e-9, "def_mult mặc định 1.0 không đổi kết quả cũ")
	var atk := 100.0
	r.check("TC-SKL-17", CombatModel.mitigated(atk, d0 * 1.10) < CombatModel.mitigated(atk, d0), "DEF +10% => sát thương nhận vào giảm")


func test_integration_main_screen(r) -> void:
	GameConfig.reset()
	var scr: Node = await _mount(r)
	var panel = scr.upgrade_panel
	var field = scr.field
	r.check("TC-SKL-18", panel.is_skill_ready(2) and field.nghi_trua == scr.nghi_trua, "ô 2 sẵn sàng; BattleField nhận logic skill")
	r.check("TC-SKL-18", field.atk_mult() == 1.0 and field.def_mult() == 1.0, "chưa buff: hệ số 1.0")
	field._pause = 0.0
	field._spawn_enemy()
	var e: Node2D = field.front_enemy()
	r.check("TC-SKL-18", e != null, "có quái trên sân")
	if e == null:
		scr.queue_free()
		return
	e.set_process(false)
	e.max_hp = 1.0e9
	var eatk: float = scr.state.party_max() * 0.2   # đòn vừa phải để đội không gục (gục = wipe => hồi đầy máu, đo sai)
	e.set_meta("edata", {"atk": eatk, "def": 3.0, "type": "thuc_tap"})
	var pos := e.position

	# --- đo sát thương gây ra / nhận vào KHÔNG buff ---
	e.hp = e.max_hp
	field.clone_strike(pos)
	var dealt0: float = e.max_hp - e.hp
	scr.state.party_hp = scr.state.party_max()
	field._on_attacked(eatk, e)
	var taken0: float = scr.state.party_max() - scr.state.party_hp
	r.check("TC-SKL-18", dealt0 > 0.0 and taken0 > 0.0, "đo được sát thương gây ra (%.0f) / nhận vào (%.0f) lúc chưa buff" % [dealt0, taken0])

	# --- tung skill ---
	r.check("TC-SKL-19", scr._on_skill_pressed(2), "bấm ô 2: tung Nghỉ Trưa")
	r.check("TC-SKL-19", not panel.is_skill_ready(2) and not scr._on_skill_pressed(2), "đang hồi: nút không sẵn sàng, bấm không tung lại")
	r.approx("TC-SKL-19", scr.skill_cooldown_left(2), scr.nghi_trua.cfg("cooldown"), 1e-6, "bắt đầu hồi 25 s")
	r.check("TC-SKL-19", field.atk_mult() == 1.0, "trước khung 45: chưa buff")
	scr.nghi_trua.tick(1.51)
	r.approx("TC-SKL-19", field.atk_mult(), 1.15, 1e-9, "sau khung 45: BattleField thấy ATK x1.15")
	r.approx("TC-SKL-19", field.def_mult(), 1.10, 1e-9, "sau khung 45: BattleField thấy DEF x1.10")

	# --- đo lại CÓ buff ---
	e.hp = e.max_hp
	e.position = pos
	field.clone_strike(pos)
	var dealt1: float = e.max_hp - e.hp
	scr.state.party_hp = scr.state.party_max()
	field._on_attacked(eatk, e)
	var taken1: float = scr.state.party_max() - scr.state.party_hp
	r.check("TC-SKL-19", dealt1 > dealt0, "có buff: sát thương gây ra tăng (%.0f -> %.0f)" % [dealt0, dealt1])
	r.check("TC-SKL-19", taken1 < taken0, "có buff: sát thương nhận vào giảm (%.0f -> %.0f)" % [taken0, taken1])

	# --- đội bị xoá sổ: buff mất ---
	r.check("TC-SKL-19", scr.nghi_trua.buff_active(), "trước khi gục: buff vẫn còn")
	scr.state.party_hp = 0.0
	field._on_attacked(eatk, e)
	r.check("TC-SKL-19", not scr.nghi_trua.buff_active() and field.atk_mult() == 1.0, "cả đội gục (wipe): buff bị xoá")
	scr.queue_free()


func test_vfx_poses(r) -> void:
	GameConfig.reset()
	var scr: Node = await _mount(r)
	var hero: Control = scr.main_ui.get_node("Hero_BatGioi")
	var base_mod: Color = hero.modulate
	r.check("TC-SKL-20", scr._nghi_trua_fx == null, "chưa tung: chưa tạo VFX")
	r.check("TC-SKL-20", scr._on_skill_pressed(2), "bấm ô 2 tung Nghỉ Trưa")
	var fx = scr._nghi_trua_fx
	r.check("TC-SKL-20", fx != null and fx.is_playing() and fx.get_parent() == scr.main_ui, "VFX được tạo, đang chạy, nằm trong main_ui")
	r.check("TC-SKL-20", fx.get_index() > hero.get_index(), "VFX vẽ SAU Hero (đè lên hero 3D)")
	# 4 key pose theo khung: Rut 0-14, An 15-34, No 35-44, Chia 45-59
	var cases := {0.0: 0, 14.0: 0, 15.0: 1, 34.0: 1, 35.0: 2, 44.0: 2, 45.0: 3, 59.0: 3}
	for f in cases:
		r.check("TC-SKL-20", fx.pose_index(f) == cases[f], "khung %d -> pose %d (nhận %d)" % [int(f), cases[f], fx.pose_index(f)])
	r.check("TC-SKL-20", fx.EFFECT_FRAME == float(scr.nghi_trua.cfg("effect_frame")), "khung áp buff của VFX = effect_frame của logic")
	# hiển thị đúng pose ở từng khung chính
	var names := ["Rut", "An", "No", "Chia"]
	for i in 4:
		var f: float = [8.0, 25.0, 40.0, 52.0][i]
		fx.seek(f / 30.0)
		var shown: Array = []
		for j in 4:
			if fx._poses[j].visible:
				shown.append(j)
		r.check("TC-SKL-21", shown == [i], "khung %d: chỉ hiện pose %s (hiện %s)" % [int(f), names[i], str(shown)])
		r.check("TC-SKL-21", hero.modulate.a < 0.05, "khung %d: hero 3D mờ hẳn, pose 2D thay thế" % int(f))
	# squash & stretch: lúc vào pose lệch khỏi 1, rồi lò xo tắt dần về 1
	fx.seek(45.0 / 30.0)
	var s0: Vector2 = fx._pose_squash(3, 45.0)
	fx.seek(58.0 / 30.0)
	var s1: Vector2 = fx._pose_squash(3, 58.0)
	r.check("TC-SKL-21", absf(s0.y - 1.0) > 0.02 and absf(s1.y - 1.0) < absf(s0.y - 1.0), "squash & stretch lúc vào pose rồi tắt dần (%.3f -> %.3f)" % [s0.y, s1.y])
	# chữ buff hiện đúng số (vòng sáng/mũi tên/khiên vẽ tay đã thay bằng hào quang lửa TC-SKL-24 và quả cầu khiên TC-SKL-25)
	fx.seek(50.0 / 30.0)
	for c in fx._marks.cmds:
		r.check("TC-SKL-22", c[0] != "ring" and c[0] != "arrow", "không còn vòng/mũi tên vẽ tay (%s)" % c[0])
	r.check("TC-SKL-22", fx._buff_text.contains("15%") and fx._buff_text.contains("10%"), "chữ buff theo cấu hình: %s" % fx._buff_text)
	# 6 khung phát sáng: đúng khung nào hiện khung đó, cộng sáng, đúng neo
	# khung -> [phải hiện, phải ẩn]
	var glow_cases := {
		5.0: [["Mui"], ["Xoay", "Bung", "No", "Vong", "Tan"]],
		20.0: [["Xoay"], ["Mui", "Bung", "No", "Vong", "Tan"]],
		40.0: [["Bung"], ["Mui", "No", "Vong", "Tan"]],
		50.0: [["No", "Vong"], ["Mui", "Xoay", "Bung", "Tan"]],
		56.0: [["Vong", "Tan"], ["Mui", "Xoay", "Bung", "No"]],
		59.0: [["Tan"], ["Mui", "Xoay", "Bung", "No", "Vong"]],
	}
	for f in glow_cases:
		fx.seek(f / 30.0)
		var want: Array = (glow_cases[f] as Array)[0]
		var hide: Array = (glow_cases[f] as Array)[1]
		var ok := true
		for k in want:
			ok = ok and (fx._glow[k] as Sprite2D).visible
		for k in hide:
			ok = ok and not (fx._glow[k] as Sprite2D).visible
		r.check("TC-SKL-23", ok, "khung %d: hiện %s, ẩn %s" % [int(f), str(want), str(hide)])
	for k in fx.GLOW_KINDS:
		r.check("TC-SKL-23", (fx._glow[k] as Sprite2D).material is CanvasItemMaterial and ((fx._glow[k] as Sprite2D).material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "khung %s vẽ cộng sáng" % k)
	fx.seek(5.0 / 30.0)
	var feet_pos: Vector2 = fx._feet_of(hero)
	r.check("TC-SKL-23", (fx._glow["Mui"] as Sprite2D).position.is_equal_approx(feet_pos), "Mui neo ở chân Bát Giới")
	fx.seek(50.0 / 30.0)
	var vong: Sprite2D = fx._glow["Vong"]
	r.check("TC-SKL-23", vong.position.y < feet_pos.y and vong.scale.x >= 0.7, "Vong bao giữa đội, trên mặt đất (y %.0f < %.0f, scale %.2f)" % [vong.position.y, feet_pos.y, vong.scale.x])
	# hào quang lửa buff công dưới chân từng đồng đội: không có trước khung 44.5, có sau; mỗi người một bộ; tắt cuối
	fx.seek(40.0 / 30.0)
	r.check("TC-SKL-24", fx._aura.visible_count() == 0, "trước khung buff chưa có hào quang lửa")
	fx.seek(50.0 / 30.0)
	var n_allies := 0
	for a in fx._allies:
		if is_instance_valid(a):
			n_allies += 1
	var aura_vis: int = fx._aura.visible_count()
	r.check("TC-SKL-24", n_allies >= 1 and aura_vis >= n_allies, "khung 50: mỗi đồng đội (%d) có hào quang (hiện %d sprite)" % [n_allies, aura_vis])
	var feet_hero: Vector2 = fx._feet_of(hero)
	var near := false
	for set_ in fx._aura._pool:
		for s in set_:
			if (s as Sprite2D).visible and absf((s as Sprite2D).position.x - feet_hero.x) < 1.0:
				near = true
	r.check("TC-SKL-24", near, "hào quang đặt đúng chân Bát Giới (x=%.0f)" % feet_hero.x)
	fx.seek(58.8 / 30.0)
	r.check("TC-SKL-24", fx._aura.visible_count() <= fx._aura.FRAME_COUNT, "gần hết skill hào quang chỉ còn người cuối")
	# quả cầu khiên buff thủ: chưa có trước khung 46, mỗi đồng đội một quả đúng chân, tắt khi xong
	fx.seek(40.0 / 30.0)
	r.check("TC-SKL-25", fx._shield.visible_count() == 0, "trước khung buff chưa có quả cầu khiên")
	fx.seek(52.0 / 30.0)
	r.check("TC-SKL-25", fx._shield.visible_count() >= n_allies, "khung 52: mỗi đồng đội có quả cầu khiên (hiện %d sprite)" % fx._shield.visible_count())
	var near_def := false
	for set_ in fx._shield._pool:
		for s in set_:
			if (s as Sprite2D).visible and absf((s as Sprite2D).position.x - feet_hero.x) < 1.0:
				near_def = true
				r.check("TC-SKL-25", (s as Sprite2D).material is CanvasItemMaterial and (s.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "quả cầu khiên vẽ blend cộng")
				r.check("TC-SKL-25", (s as Sprite2D).modulate.a <= fx._shield.MAX_ALPHA + 0.001, "độ đục quả cầu bị chặn trần %.2f" % fx._shield.MAX_ALPHA)
	r.check("TC-SKL-25", near_def, "quả cầu khiên đặt đúng chân Bát Giới (x=%.0f)" % feet_hero.x)
	# hết hoạt cảnh: hero trả về 3D, VFX tự tắt
	var done := [0]
	fx.finished.connect(func() -> void: done[0] += 1)
	fx.play(hero, [hero])
	fx._process(2.05)
	r.check("TC-SKL-22", done[0] == 1 and not fx.is_playing(), "hết 2.0 s: finished đúng 1 lần")
	r.check("TC-SKL-22", is_equal_approx(hero.modulate.a, base_mod.a) and hero.scale == Vector2.ONE, "hero 3D được trả về nguyên trạng")
	for sp in fx._poses:
		r.check("TC-SKL-22", not sp.visible, "pose 2D tắt hết")
	for k in fx.GLOW_KINDS:
		r.check("TC-SKL-23", not (fx._glow[k] as Sprite2D).visible, "khung phát sáng %s tắt hết sau khi xong" % k)
	r.check("TC-SKL-24", fx._aura.visible_count() == 0, "hào quang lửa tắt hết sau khi xong")
	r.check("TC-SKL-25", fx._shield.visible_count() == 0, "quả cầu khiên tắt hết sau khi xong")
	scr.queue_free()


func test_icon(r) -> void:
	var path := "res://assets/ui/main/icons/UI_Skill_NghiTrua_v01.png"
	r.check("TC-SKL-26", ResourceLoader.exists(path), "icon kỹ năng Nghỉ Trưa tồn tại")
	var tex := load(path) as Texture2D
	r.check("TC-SKL-26", tex != null and tex.get_width() == 256 and tex.get_height() == 256, "icon 256x256 như icon Phân Thân/Coaching")
	if tex != null:
		var img := tex.get_image()
		r.check("TC-SKL-26", img.get_pixel(0, 0).a < 0.05 and img.get_pixel(128, 128).a > 0.95, "icon cắt tròn: góc trong suốt, tâm đặc")
	var scr = load("res://assets/ui/main/main_screen.gd")
	var slot: Dictionary = {}
	for s in scr.SKILLS:
		if s.get("id", "") == "nghi_trua":
			slot = s
	r.check("TC-SKL-26", slot.get("icon", "") == "UI_Skill_NghiTrua_v01", "nút kỹ năng Nghỉ Trưa dùng icon riêng, không còn icon tạm Bánh Bao")
