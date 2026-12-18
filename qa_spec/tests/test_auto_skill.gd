extends RefCounted
## Công tắc AUTO: bật = tự tung kỹ năng hero (ô 0 Phân Thân, 1 Coaching, 2 Nghỉ Trưa) khi hồi xong và đang giao tranh; tắt = không tự tung.
## Vòng lửa quanh nút AUTO hiện khi bật, ẩn khi tắt.
## TC-AUTO-01..08

const SCENE := "res://assets/ui/main/main_screen.tscn"
const GameState := preload("res://core/economy/game_state.gd")


func _mount(r) -> Node:
	var scr := (load(SCENE) as PackedScene).instantiate()
	scr.persist = false
	await r.mount(scr)
	scr.set_process(false)        # tự lái từng nhịp _process(dt)
	scr.field.set_process(false)
	return scr


## Đặt 1 quái sống sát vạch va chạm (trong tầm đánh), đứng yên.
func _put_enemy(scr: Node) -> Node2D:
	var f = scr.field
	f._pause = 0.0
	f._spawn_enemy()
	var e: Node2D = f.front_enemy()
	if e != null:
		e.set_process(false)
		e.max_hp = 1.0e9
		e.hp = e.max_hp
		e.position.x = f.CONTACT_X
	return e


func test_auto_cast_when_ready(r) -> void:
	var scr: Node = await _mount(r)
	var panel = scr.upgrade_panel
	r.check("TC-AUTO-01", panel.is_auto_on() and scr.state.auto_skill, "mặc định AUTO bật")

	scr._process(0.1)
	r.check("TC-AUTO-02", scr.skill_cooldown_left(0) == 0.0 and scr.coaching.is_ready() and scr.nghi_trua.is_ready(),
			"AUTO bật nhưng chưa có quái trong tầm: không phí chiêu")

	var e := _put_enemy(scr)
	r.check("TC-AUTO-03", e != null and scr.field.in_combat(), "có quái trong tầm => đang giao tranh")
	scr._process(0.1)
	r.check("TC-AUTO-03", scr.skill_cooldown_left(0) > 0.0, "AUTO bật + sẵn sàng + giao tranh: Phân Thân tự tung")
	r.check("TC-AUTO-03", not scr.coaching.is_ready() and not scr.nghi_trua.is_ready(), "Coaching + Nghỉ Trưa cũng tự tung")

	var cd0: float = scr.skill_cooldown_left(0)
	scr._process(0.1)
	r.check("TC-AUTO-04", scr.skill_cooldown_left(0) < cd0, "đang hồi: không tung lại, không reset đồng hồ")

	# hồi xong => lại tự tung
	scr._process(30.0)
	scr._process(30.0)
	r.check("TC-AUTO-05", scr.skill_cooldown_left(0) > 0.0, "hồi xong còn AUTO bật: tự tung lượt kế")
	scr.queue_free()


func test_auto_off_stops_casting(r) -> void:
	var scr: Node = await _mount(r)
	var panel = scr.upgrade_panel
	panel.set_auto(false, true)
	r.check("TC-AUTO-06", not panel.is_auto_on() and not scr.state.auto_skill and not scr.is_auto_skill(), "tắt AUTO: panel + GameState cùng tắt")
	var e := _put_enemy(scr)
	r.check("TC-AUTO-06", e != null and scr.field.in_combat(), "có quái trong tầm")
	scr._process(0.1)
	scr._process(5.0)
	r.check("TC-AUTO-06", scr.skill_cooldown_left(0) == 0.0 and scr.coaching.is_ready() and scr.nghi_trua.is_ready(),
			"AUTO tắt: skill sẵn sàng vẫn không tự tung")
	r.check("TC-AUTO-06", scr._on_skill_pressed(0), "AUTO tắt: bấm tay vẫn tung được")

	panel.set_auto(true, true)
	scr._process(0.1)
	r.check("TC-AUTO-06", not scr.coaching.is_ready(), "bật lại AUTO: skill sẵn sàng được tự tung ngay")
	scr.queue_free()


func test_auto_flag_saved(r) -> void:
	var gs = GameState.new()
	r.check("TC-AUTO-07", gs.auto_skill, "GameState mới: auto_skill = true")
	gs.auto_skill = false
	var d: Dictionary = gs.to_dict()
	var gs2 = GameState.new()
	r.check("TC-AUTO-07", gs2.from_dict(JSON.parse_string(JSON.stringify(d))) and not gs2.auto_skill, "lưu/nạp giữ trạng thái AUTO tắt")
	d.erase("auto_skill")
	var gs3 = GameState.new()
	gs3.from_dict(d)
	r.check("TC-AUTO-07", gs3.auto_skill, "save cũ không có khóa auto_skill => mặc định bật")


func test_auto_fire_ring(r) -> void:
	var scr: Node = await _mount(r)
	var panel = scr.upgrade_panel
	var ring: Control = panel._auto_fire
	r.check("TC-AUTO-08", ring != null and ring.visible and ring.is_processing(), "AUTO bật: vòng lửa hiện + đang quay")
	r.check("TC-AUTO-08", ring.size == panel._auto_pill.get_parent().size, "vòng lửa phủ đúng kích thước nút AUTO")
	# mọi điểm trên đường chạy phải nằm trên viền (trong khung nút), pháp tuyến đơn vị
	var perim: float = ring._perimeter()
	var ok := true
	for i in 200:
		var pn: Array = ring._at(perim * float(i) / 200.0)
		var p: Vector2 = pn[0]
		if p.x < -0.01 or p.y < -0.01 or p.x > ring.size.x + 0.01 or p.y > ring.size.y + 0.01 or absf((pn[1] as Vector2).length() - 1.0) > 1e-4:
			ok = false
	r.check("TC-AUTO-08", ok, "đường chạy lửa khép kín quanh viền, nằm trong khung nút")
	panel.set_auto(false, true)
	await r.frames(1)
	r.check("TC-AUTO-08", not ring.visible and not ring.is_processing(), "AUTO tắt: vòng lửa ẩn + dừng _process")
	panel.set_auto(true, true)
	await r.frames(1)
	r.check("TC-AUTO-08", ring.visible and ring.is_processing(), "bật lại AUTO: vòng lửa quay lại")
	scr.queue_free()
