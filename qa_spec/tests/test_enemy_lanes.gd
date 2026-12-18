extends RefCounted
## Quái hàng đầu chia đều hai làn: làn 0 = Ngộ Không, làn 1 = Bát Giới. Ngộ Không đang bận thì quái kế sang Bát Giới.
## TC-LANE-01..06

const SCENE := "res://assets/ui/main/main_screen.tscn"


func _mount(r) -> Node:
	var scr := (load(SCENE) as PackedScene).instantiate()
	scr.persist = false
	await r.mount(scr)
	scr.field.set_process(false)   # tự lái từng bước, không để nhịp tự động chen vào
	scr.field._pause = 0.0
	return scr


func _spawn(field, x: float) -> Node2D:
	field._spawn_enemy()
	var e: Node2D = field._alive[field._alive.size() - 1]
	e.set_process(false)
	e.position.x = x
	return e


func test_spawn_alternates_lanes(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	var a := _spawn(f, 900.0)
	var b := _spawn(f, 900.0)
	var c := _spawn(f, 900.0)
	r.check("TC-LANE-01", f._lane(a) == 0, "con đầu tiên vào làn Ngộ Không")
	r.check("TC-LANE-01", f._lane(b) == 1, "con thứ hai sang làn Bát Giới")
	r.check("TC-LANE-01", f._lane(c) == 0, "con thứ ba quay lại làn Ngộ Không")
	r.approx("TC-LANE-01", b.stop_x, f.LANE_B_X, 0.01, "con đầu làn Bát Giới dừng ở LANE_B_X")
	r.approx("TC-LANE-01", c.stop_x, f.CONTACT_X + f.QUEUE_GAP, 0.01, "con thứ ba xếp sau con đầu làn 0")
	r.approx("TC-LANE-01", b.position.y, f.LANE_B_Y + float(b.get_meta("jit")), 0.01, "làn Bát Giới đứng cao hơn (y làn 1)")
	scr.queue_free()


func test_front_of_each_lane_attacks(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	var a := _spawn(f, 700.0)
	var b := _spawn(f, 640.0)
	var c := _spawn(f, 860.0)
	f._update_queue(0.0)
	r.check("TC-LANE-02", a.attack_enabled and b.attack_enabled, "con đầu mỗi làn đều húc đội")
	r.check("TC-LANE-02", not c.attack_enabled, "con sau không húc")
	r.approx("TC-LANE-02", a.stop_x, f.CONTACT_X, 0.01, "stop_x làn 0 đầu hàng")
	r.approx("TC-LANE-02", b.stop_x, f.LANE_B_X, 0.01, "stop_x làn 1 đầu hàng")
	scr.queue_free()


func test_rebalance_when_lane_empties(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	var a := _spawn(f, 700.0)
	var b := _spawn(f, 640.0)   # làn 1
	var c := _spawn(f, 800.0)   # làn 0
	var d := _spawn(f, 900.0)   # làn 1
	r.check("TC-LANE-03", f._lane(d) == 1, "chuẩn bị: b, d ở làn Bát Giới")
	# cả làn 1 bị hạ (gỡ khỏi danh sách sống)
	f._alive.erase(b)
	f._alive.erase(d)
	r.check("TC-LANE-03", f._lane_count(0) == 2 and f._lane_count(1) == 0, "làn 0 còn 2, làn 1 trống (%d/%d)" % [f._lane_count(0), f._lane_count(1)])
	f._update_queue(0.0)
	r.check("TC-LANE-03", f._lane_count(0) == 1 and f._lane_count(1) == 1, "lệch 2 con => con cuối chuyển sang làn trống")
	r.check("TC-LANE-03", f._lane(c) == 1 and f._lane(a) == 0, "con xa nhất (đuôi hàng) là con chuyển làn")
	scr.queue_free()


func test_slide_to_new_lane_y(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	var a := _spawn(f, 700.0)
	a.position.y = f.GROUND_Y
	a.set_meta("lane", 1)
	f._update_queue(0.1)
	r.approx("TC-LANE-04", a.position.y, f.GROUND_Y - f.LANE_SHIFT_SPEED * 0.1, 0.01, "quái trượt dần theo trục y, không nhảy cóc")
	for i in 60:
		f._update_queue(0.1)
	r.approx("TC-LANE-04", a.position.y, f._lane_y(a), 0.01, "trượt xong nằm đúng y làn mới")
	scr.queue_free()


func test_pick_target_prefers_lane0(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	var a := _spawn(f, f.CONTACT_X + 200.0)   # làn 0, trong tầm
	var b := _spawn(f, f.LANE_B_X)            # làn 1, gần hơn
	r.check("TC-LANE-05", f._pick_target() == a, "Ngộ Không ưu tiên quái làn mình dù làn Bát Giới gần hơn")
	a.position.x = f.CONTACT_X + f.ATTACK_REACH + 100.0   # ngoài tầm
	r.check("TC-LANE-05", f._pick_target() == b, "làn 0 hết quái trong tầm: đánh sang làn Bát Giới")
	b.position.x = f.LANE_B_X + f.ATTACK_REACH + 100.0
	r.check("TC-LANE-05", f._pick_target() == null, "không quái nào trong tầm: không có mục tiêu")
	scr.queue_free()


func test_shake_hero_safe(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	r.check("TC-LANE-06", f.hero_b != null and f.hero_b == scr.main_ui.get_node("Hero_BatGioi"), "field giữ tham chiếu Bát Giới")
	f._shake_hero(0)
	f._shake_hero(1)
	var saved = f.hero_b
	f.hero_b = null
	f._shake_hero(1)   # không có hero_b: không crash
	f.hero_b = saved
	r.check("TC-LANE-06", true, "_shake_hero chịu được hero_b = null")
	scr.queue_free()


func test_depth_order(r) -> void:
	var scr: Node = await _mount(r)
	var f = scr.field
	var bg: Control = scr.main_ui.get_node("Hero_BatGioi")
	var nk: Control = scr.main_ui.get_node("Hero")
	var a := _spawn(f, 700.0)   # làn 0
	var b := _spawn(f, 640.0)   # làn 1
	r.check("TC-LANE-07", bg.z_index < b.z_index, "quái làn Bát Giới vẽ TRƯỚC (đè) Bát Giới (z %d < %d)" % [bg.z_index, b.z_index])
	r.check("TC-LANE-07", b.z_index < nk.z_index, "Ngộ Không vẽ đè quái làn Bát Giới (z %d < %d)" % [b.z_index, nk.z_index])
	r.check("TC-LANE-07", nk.z_index < a.z_index, "quái làn Ngộ Không đè Ngộ Không (z %d < %d)" % [nk.z_index, a.z_index])
	r.check("TC-LANE-07", a.z_index < f.Z_SKILL_FX, "FX kỹ năng vẫn nằm trên quái")
	r.check("TC-LANE-07", b._bar.z_index + b.z_index > nk.z_index, "thanh máu quái làn 1 nổi trên Ngộ Không")
	# đổi làn => đổi z
	f._alive.erase(a)
	var c := _spawn(f, 800.0)   # làn 0 (đếm lại)
	var d := _spawn(f, 900.0)
	f._alive.erase(b)
	f._alive.erase(d)
	f._update_queue(0.0)   # làn 0 còn a?/c ... ép lệch để chuyển làn
	for e in f._alive:
		r.check("TC-LANE-07", e.z_index == f.Z_LANE_OF[f._lane(e)], "z_index khớp làn hiện tại (làn %d, z %d)" % [f._lane(e), e.z_index])
	scr.queue_free()
