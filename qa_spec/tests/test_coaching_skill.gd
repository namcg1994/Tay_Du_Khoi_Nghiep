extends RefCounted
## Skill "Buổi Coaching Thức Tỉnh" (Đường Tăng, ô kỹ năng 1): timing 30 fps/72 khung, khiên đội, choáng quái, hồi chiêu, nối vào màn Main.
## TC-SKL-01..12

const GameConfig := preload("res://core/game_config.gd")
const CoachingSkill := preload("res://core/skills/coaching_skill.gd")
const SCENE := "res://assets/ui/main/main_screen.tscn"
const PARTY := 1000.0


func _skill():
	GameConfig.reset()
	return CoachingSkill.new()


func _mount(r) -> Node:
	var scr := (load(SCENE) as PackedScene).instantiate()
	scr.persist = false
	await r.mount(scr)
	return scr


func test_timing_matches_gd_table(r) -> void:
	var s = _skill()
	r.approx("TC-SKL-01", s.fps(), 30.0, 1e-9, "30 fps")
	r.approx("TC-SKL-01", s.total_time(), 2.4, 1e-9, "72 khung = 2.4 s")
	r.approx("TC-SKL-01", s.effect_time(), 0.7, 1e-9, "khung 21 = 0.7 s")
	r.check("TC-SKL-01", int(s.cfg("sustain_start_frame")) == 29 and int(s.cfg("recovery_start_frame")) == 61, "mốc duy trì 29, hồi phục 61")
	# TC-SKL-02: giai đoạn theo khung
	var cases := {0: "anticipation", 8: "anticipation", 9: "cast", 14: "cast", 15: "peak", 20: "peak", 21: "effect", 28: "effect", 29: "sustain", 60: "sustain", 61: "recovery", 71: "recovery"}
	for f in cases:
		r.check("TC-SKL-02", s.phase_at((float(f) + 0.01) / 30.0) == cases[f], "khung %d -> %s (nhận %s)" % [f, cases[f], s.phase_at((float(f) + 0.01) / 30.0)])
	r.check("TC-SKL-02", s.phase_at(72.0 / 30.0) == "idle" and s.phase_at(-1.0) == "idle", "ngoài 0..72 khung: idle")


func test_cast_cooldown_and_effect_frame(r) -> void:
	var s = _skill()
	var applied: Array = []
	var finished := [0]
	s.effect_applied.connect(func(sh: float, st: float) -> void: applied.append([sh, st]))
	s.finished.connect(func() -> void: finished[0] += 1)
	r.check("TC-SKL-03", s.is_ready() and s.cast(), "mới vào game: tung được")
	r.check("TC-SKL-03", not s.cast() and not s.is_ready(), "đang tung dở: không tung chồng")
	r.approx("TC-SKL-03", s.cooldown_left, s.cfg("cooldown"), 1e-9, "hồi chiêu tính từ lúc tung")
	s.tick(0.69, PARTY)
	r.check("TC-SKL-04", applied.is_empty() and not s.shield_active(), "0.69 s (khung 20.7): chưa áp hiệu ứng")
	s.tick(0.02, PARTY)
	r.check("TC-SKL-04", applied.size() == 1, "0.71 s (khung 21.3): áp hiệu ứng đúng 1 lần")
	r.approx("TC-SKL-04", s.shield, PARTY * s.cfg("shield_pct"), 1e-6, "khiên = %d%% máu tối đa đội" % int(s.cfg("shield_pct") * 100.0))
	r.approx("TC-SKL-04", float(applied[0][1]), s.cfg("stun_duration"), 1e-9, "thời gian choáng quái thường")
	s.tick(0.5, PARTY)
	r.check("TC-SKL-04", applied.size() == 1, "không áp lại lần 2 trong cùng lần tung")
	r.check("TC-SKL-05", finished[0] == 0 and s.is_casting(), "1.21 s: hoạt cảnh chưa xong")
	s.tick(1.2, PARTY)
	r.check("TC-SKL-05", finished[0] == 1 and not s.is_casting(), "quá 2.4 s: finished phát đúng 1 lần")
	r.check("TC-SKL-05", s.shield_active(), "hoạt cảnh xong nhưng khiên vẫn còn (6 s)")
	r.check("TC-SKL-05", not s.is_ready(), "đang hồi chiêu")
	s.tick(s.cfg("cooldown"), PARTY)
	r.check("TC-SKL-05", s.is_ready() and s.cooldown_left == 0.0, "hết hồi chiêu: sẵn sàng, không âm")


func test_shield_absorb_break_and_expire(r) -> void:
	var s = _skill()
	var ended: Array = []
	s.shield_ended.connect(func(broken: bool) -> void: ended.append(broken))
	r.approx("TC-SKL-06", s.absorb(50.0), 50.0, 1e-9, "chưa có khiên: nhận trọn sát thương")
	s.cast()
	s.tick(0.8, PARTY)                                   # khiên 300
	var rest: float = s.absorb(100.0)
	r.approx("TC-SKL-06", rest, 0.0, 1e-9, "khiên 300 gánh hết 100")
	r.approx("TC-SKL-06", s.shield, 200.0, 1e-9, "khiên còn 200")
	rest = s.absorb(250.0)
	r.approx("TC-SKL-06", rest, 50.0, 1e-9, "250 > 200: khiên vỡ, 50 đi xuống máu đội")
	r.check("TC-SKL-06", not s.shield_active() and ended == [true], "vỡ khiên phát shield_ended(true)")
	r.approx("TC-SKL-06", s.absorb(30.0), 30.0, 1e-9, "khiên vỡ rồi: không gánh nữa")

	# hết giờ
	var t = _skill()
	var ended2: Array = []
	t.shield_ended.connect(func(broken: bool) -> void: ended2.append(broken))
	t.cast()
	t.tick(0.8, PARTY)
	t.tick(t.cfg("shield_duration") - 0.1, PARTY)
	r.check("TC-SKL-07", t.shield_active(), "gần hết giờ: khiên còn")
	t.tick(0.2, PARTY)
	r.check("TC-SKL-07", not t.shield_active() and ended2 == [false], "hết shield_duration: khiên tự mất (shield_ended(false))")
	# xoá tay (cả đội gục)
	var u = _skill()
	u.cast()
	u.tick(0.8, PARTY)
	u.clear_shield()
	r.check("TC-SKL-07", not u.shield_active() and u.shield_left == 0.0, "clear_shield xoá khiên ngay")


func test_boss_stun_is_shorter(r) -> void:
	var s = _skill()
	r.approx("TC-SKL-08", s.stun_seconds(false), s.cfg("stun_duration"), 1e-9, "quái thường choáng đủ")
	r.approx("TC-SKL-08", s.stun_seconds(true), s.cfg("stun_duration") * s.cfg("boss_stun_mult"), 1e-9, "boss choáng nhân boss_stun_mult")
	r.check("TC-SKL-08", s.stun_seconds(true) < s.stun_seconds(false), "boss choáng ngắn hơn")


func test_enemy_stun_state(r) -> void:
	var scr: Node = await _mount(r)
	scr.field._spawn_enemy()
	var e: Node2D = scr.field.front_enemy()
	r.check("TC-SKL-09", e != null and not e.is_stunned(), "có quái, ban đầu không choáng")
	if e == null:
		scr.queue_free()
		return
	e.set_process(false)
	e.stun_for(2.0)
	r.check("TC-SKL-09", e.is_stunned(), "stun_for: bị choáng")
	r.approx("TC-SKL-09", e.stun_left(), 2.0, 1e-6, "còn 2.0 s")
	e.stun_for(1.0)
	r.approx("TC-SKL-09", e.stun_left(), 2.0, 1e-6, "choáng ngắn hơn không ghi đè choáng dài hơn")
	e._process(0.5)
	r.approx("TC-SKL-09", e.stun_left(), 1.5, 1e-6, "0.5 s sau còn 1.5 s")
	e._process(2.0)
	r.check("TC-SKL-09", not e.is_stunned(), "hết giờ: hết choáng")
	e.stun_for(3.0)
	e.reset()
	r.check("TC-SKL-09", not e.is_stunned(), "reset (tái dùng pool) xoá choáng")
	scr.queue_free()


func test_integration_main_screen(r) -> void:
	GameConfig.reset()
	var scr: Node = await _mount(r)
	var panel = scr.upgrade_panel
	var field = scr.field
	r.check("TC-SKL-10", panel.is_skill_ready(1), "ô 1 sẵn sàng lúc đầu")
	field._pause = 0.0
	field._spawn_enemy()
	var e: Node2D = field.front_enemy()
	var before: float = scr.state.party_hp
	r.check("TC-SKL-10", e != null, "có quái trên sân")
	if e == null:
		scr.queue_free()
		return
	e.set_process(false)
	r.check("TC-SKL-10", scr._on_skill_pressed(1) and scr._coaching_fx != null, "bấm ô 1: tung Coaching + dựng VFX")
	r.check("TC-SKL-10", not panel.is_skill_ready(1) and not scr._on_skill_pressed(1), "đang hồi: không tung lại")
	r.check("TC-SKL-10", not e.is_stunned(), "trước khung 21: quái chưa choáng")
	scr.coaching.tick(0.72, scr.state.party_max())
	scr._coaching_fx.stop()                       # tắt hoạt cảnh để test độc lập thời gian thực
	r.check("TC-SKL-10", e.is_stunned(), "khung 21: quái bị choáng")
	r.approx("TC-SKL-10", e.stun_left(), scr.coaching.stun_seconds(false), 1e-6, "thời gian choáng = config")
	r.check("TC-SKL-10", scr.coaching.shield_active(), "đội có khiên")

	# quái húc: khiên gánh, máu đội không giảm
	scr.state.party_hp = scr.state.party_max()
	var shield0: float = scr.coaching.shield
	field._on_attacked(10.0, e)
	r.approx("TC-SKL-10", scr.state.party_hp, scr.state.party_max(), 1e-9, "khiên gánh đòn: máu đội giữ nguyên")
	r.check("TC-SKL-10", scr.coaching.shield < shield0, "khiên bị trừ")
	# hết khiên -> mất máu bình thường
	scr.coaching.clear_shield()
	field._on_attacked(10.0, e)
	r.check("TC-SKL-10", scr.state.party_hp < scr.state.party_max(), "không còn khiên: máu đội bị trừ")
	r.check("TC-SKL-10", before > 0.0, "máu đội hợp lệ")
	scr.queue_free()


func test_shield_dome_vfx(r) -> void:
	GameConfig.reset()
	var fx: Node2D = (load("res://assets/fx/duong_tang/coaching/coaching_vfx.tscn") as PackedScene).instantiate()
	await r.mount(fx)
	var names := func() -> Array:
		return fx._shields.layers.map(func(l): return l[0])
	r.check("TC-SKL-11", fx._shields.layers.is_empty(), "chưa có khiên: không vẽ vòm")
	r.check("TC-SKL-11", fx._shields.tex.size() == 6, "nạp đủ 6 khung vòm khiên")
	fx.set_shield(6.0, 6.0, 1.0)
	fx._update_shield(0.06)
	fx.set_shield(6.0 - 0.06, 6.0, 1.0)
	fx._update_shield(0.0)
	r.check("TC-SKL-11", "Vong" in names.call(), "vừa áp khiên: có vòng nền (khung 1)")
	fx.set_shield(6.0 - 1.0, 6.0, 1.0)
	fx._update_shield(1.0)
	r.check("TC-SKL-11", "Lap" in names.call() and not ("Tan" in names.call()), "đang duy trì: khung Lap, chưa Tan")
	fx.set_shield(0.3, 6.0, 1.0)
	fx._update_shield(0.0)
	r.check("TC-SKL-11", "Tan" in names.call(), "sắp hết giờ: chuyển sang khung Tan (mờ dần)")
	fx.set_shield(0.0, 6.0, 1.0)
	r.check("TC-SKL-11", fx._shield_end == 0.0, "hết giờ tự nhiên: không chạy thêm cảnh vỡ")
	fx._update_shield(0.0)
	r.check("TC-SKL-11", fx._shields.layers.is_empty(), "hết khiên: không còn lớp nào")
	# vỡ giữa chừng
	fx.set_shield(4.0, 6.0, 0.5)
	fx._update_shield(0.0)
	fx.set_shield(0.0, 6.0, 0.0)
	fx._update_shield(0.1)
	r.check("TC-SKL-11", fx._shield_end > 0.0 and "Tan" in names.call(), "khiên vỡ giữa chừng: chạy cảnh vỡ (khung Tan)")
	fx._update_shield(1.0)
	r.check("TC-SKL-11", fx._shields.layers.is_empty(), "cảnh vỡ xong: hết lớp")
	# gánh đòn: sáng loé
	fx.set_shield(4.0, 6.0, 1.0)
	fx.set_shield(4.0, 6.0, 0.8)
	r.check("TC-SKL-11", fx._shield_hit > 0.9, "ratio giảm (gánh đòn): xung sáng")
	fx.queue_free()


func test_pose_art_2d(r) -> void:
	GameConfig.reset()
	var fx: Node2D = (load("res://assets/fx/duong_tang/coaching/coaching_vfx.tscn") as PackedScene).instantiate()
	await r.mount(fx)
	var caster := Control.new()
	caster.modulate = Color(1, 1, 1, 0.9)
	fx.add_child(caster)
	r.check("TC-SKL-12", fx._poses.size() == 4, "dựng đủ 4 sprite pose")
	var all_tex := true
	for i in 4:
		var p: Sprite2D = fx._poses[i]
		all_tex = all_tex and p.texture != null and p.texture.get_size() == Vector2(704, 704)
	r.check("TC-SKL-12", all_tex, "4 PNG pose (Lun/Vuon/Dinh/Ha) nạp được, canvas 704x704")
	# pose "chủ" theo khung: Lun 2, Vuon 9, Dinh 15, Ha 61
	var want := {2: 0, 8: 0, 9: 1, 14: 1, 15: 2, 40: 2, 60: 2, 61: 3, 70: 3}
	for f in want:
		r.check("TC-SKL-12", fx._pose_index(float(f)) == want[f], "khung %d -> pose %d (nhận %d)" % [f, want[f], fx._pose_index(float(f))])
	# hiển thị + che hero 3D giữa skill
	fx.seek(40.0 / 30.0, caster)
	var vis: Array = []
	for i in 4:
		vis.append(fx._poses[i].visible)
	r.check("TC-SKL-12", vis == [false, false, true, false], "khung 40: chỉ pose Dinh hiện (nhận %s)" % [vis])
	r.approx("TC-SKL-12", caster.modulate.a, 0.0, 1e-6, "khung 40: hero 3D ẩn (alpha 0)")
	r.check("TC-SKL-12", fx._poses[2].position.is_equal_approx(fx._caster_feet()), "pose đặt đúng tại chân hero (pose %s, chân %s)" % [fx._poses[2].position, fx._caster_feet()])
	# crossfade khung 8: Lun còn, Vuon đang hiện
	fx.seek(8.0 / 30.0, caster)
	r.check("TC-SKL-12", fx._poses[0].visible and fx._poses[1].visible, "khung 8: Lun + Vuon đang chồng (mờ vào)")
	# tâm tablet (chỗ hologram) di chuyển theo pose
	var t0: Vector2 = fx._tablet_at(2.0)
	var t2: Vector2 = fx._tablet_at(30.0)
	var t3: Vector2 = fx._tablet_at(65.0)
	r.check("TC-SKL-12", t0.is_equal_approx(fx.POSE_TABLET[0]) and t2.is_equal_approx(fx.POSE_TABLET[2]) and t3.is_equal_approx(fx.POSE_TABLET[3]), "neo tablet khớp từng pose")
	r.check("TC-SKL-12", t2.y < t0.y - 100.0, "Dinh: tablet cao hơn hẳn Lun (giơ qua đầu)")
	# squash/stretch: Dinh giãn dọc khi vừa vào, rồi tắt dần về 1
	var sq: Vector2 = fx._pose_squash(2, 15.0)
	r.check("TC-SKL-12", sq.y > 1.0 and sq.x < 1.0, "Dinh vừa vào: giãn dọc, hẹp ngang")
	var sq_late: Vector2 = fx._pose_squash(2, 55.0)
	r.check("TC-SKL-12", absf(sq_late.y - 1.0) < 0.01, "lò xo tắt dần về 1 (khung 55)")
	var sq_lun: Vector2 = fx._pose_squash(0, 0.5)
	r.check("TC-SKL-12", sq_lun.y < 1.0 and sq_lun.x > 1.0, "Lun: nén (squash) khi chùn người")
	# hết hoạt cảnh: pose mờ trả về 3D
	fx.seek(71.9 / 30.0, caster)
	r.check("TC-SKL-12", caster.modulate.a > 0.5, "khung cuối: hero 3D hiện lại gần đủ (nhận %.2f)" % caster.modulate.a)
	# trả hero 3D khi dừng
	fx.stop()
	r.approx("TC-SKL-12", caster.modulate.a, 0.9, 1e-6, "stop(): khôi phục alpha hero 3D")
	var any_vis := false
	for i in 4:
		any_vis = any_vis or fx._poses[i].visible
	r.check("TC-SKL-12", not any_vis, "stop(): ẩn hết pose 2D")
	fx.queue_free()

