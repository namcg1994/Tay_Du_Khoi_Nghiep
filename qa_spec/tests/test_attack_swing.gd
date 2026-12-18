extends RefCounted
## Đòn đánh thường của Ngộ Không: vụt gậy ra trước khi gặp quái (anim Attack_Swing / Attack_Swing_B).
## TC-ATK-01..05

const SCENE := "res://assets/ui/main/main_screen.tscn"


func _mount(r) -> Node:
	var scr := (load(SCENE) as PackedScene).instantiate()
	scr.persist = false
	await r.mount(scr)
	return scr


func _wait(scr: Node, sec: float) -> void:
	await scr.get_tree().create_timer(sec, true, false, true).timeout


func test_attack_animations_exist(r) -> void:
	var scr: Node = await _mount(r)
	var hero: Node = scr.main_ui.get_node("Hero")
	var ap: AnimationPlayer = hero.get_node("Viewport/Character/AnimationPlayer")
	for n in ["Attack_Swing", "Attack_Swing_B", "Run_Slow"]:
		r.check("TC-ATK-01", ap.has_animation(n), "Ngộ Không có anim %s" % n)
	for n in ["Attack_Swing", "Attack_Swing_B"]:
		var a := ap.get_animation(n)
		r.approx("TC-ATK-01", a.length, 0.48, 1e-3, "%s dài 0.48s" % n)
		r.check("TC-ATK-01", a.loop_mode == Animation.LOOP_NONE, "%s không lặp" % n)
	r.check("TC-ATK-01", hero.can_attack(), "Ngộ Không can_attack()")
	r.check("TC-ATK-01", not main_ui_hero(scr, "Hero_DuongTang").can_attack(), "Đường Tăng chưa có anim đánh")
	r.check("TC-ATK-01", not main_ui_hero(scr, "Hero_BatGioi").can_attack(), "Bát Giới chưa có anim đánh")
	scr.queue_free()


func main_ui_hero(scr: Node, n: String) -> Node:
	return scr.main_ui.get_node(n)


func test_play_attack_flow(r) -> void:
	var scr: Node = await _mount(r)
	var hero: Node = scr.main_ui.get_node("Hero")
	var hits := [0]
	hero.attack_hit.connect(func() -> void: hits[0] += 1)
	r.check("TC-ATK-02", not hero.is_attacking(), "ban đầu không đánh")
	r.check("TC-ATK-02", hero.play_attack(), "play_attack() bắt đầu đánh")
	r.check("TC-ATK-02", hero.is_attacking(), "đang trong đòn")
	r.check("TC-ATK-02", not hero.play_attack(), "đang đánh dở: không đánh chồng")
	var ap: AnimationPlayer = hero.get_node("Viewport/Character/AnimationPlayer")
	r.check("TC-ATK-02", String(ap.current_animation).begins_with("Attack_Swing"), "đang phát anim Attack_Swing*")
	r.check("TC-ATK-03", hits[0] == 0, "chưa trúng ngay lúc vung")
	await _wait(scr, hero.attack_hit_delay() + 0.12)
	r.check("TC-ATK-03", hits[0] == 1, "attack_hit phát đúng 1 lần sau %.2fs" % hero.attack_hit_delay())
	await _wait(scr, 0.5)
	r.check("TC-ATK-04", not hero.is_attacking(), "hết đòn: thôi trạng thái đánh")
	r.check("TC-ATK-04", ap.current_animation == "Run_Slow", "hết đòn: quay lại chạy Run_Slow")
	r.check("TC-ATK-04", hits[0] == 1, "không phát attack_hit thừa")
	# đứng khựng thì không vung
	hero.set_running(false)
	r.check("TC-ATK-04", not hero.play_attack(), "đứng khựng (đánh Boss): không vung")
	hero.set_running(true)
	scr.queue_free()


func test_field_swings_then_damages(r) -> void:
	var scr: Node = await _mount(r)
	var field = scr.field
	var hero: Node = scr.main_ui.get_node("Hero")
	field.set_process(false)   # tự lái từng nhịp, không để nhịp tự động chen vào
	field._pause = 0.0         # bỏ nghỉ đầu màn
	field._spawn_enemy()
	var e: Node2D = field._alive[field._alive.size() - 1]
	e.set_process(false)
	e.position.x = field.CONTACT_X
	e.hp = 1000.0
	e.max_hp = 1000.0
	r.check("TC-ATK-05", field._pick_target() == e, "quái trong tầm được chọn làm mục tiêu")
	field._auto_attack()
	r.check("TC-ATK-05", hero.is_attacking(), "gặp quái: Ngộ Không vụt gậy")
	r.check("TC-ATK-05", e.hp == 1000.0, "sát thương chưa rơi lúc mới vung")
	await _wait(scr, hero.attack_hit_delay() + 0.15)
	r.check("TC-ATK-05", e.hp < 1000.0, "gậy trúng: quái mất máu (còn %.0f)" % e.hp)
	scr.queue_free()
