extends RefCounted
## Nút kỹ năng Phân Thân Chạy Deadline (ô 0): hồi chiêu 20s đọc từ config, bấm lúc đang hồi không tung lại, hồi xong bấm được.
## TC-SKILL-01..04

const GameConfig := preload("res://core/game_config.gd")
const SCENE := "res://assets/ui/main/main_screen.tscn"


func _mount(r) -> Node:
	var scr := (load(SCENE) as PackedScene).instantiate()
	scr.persist = false
	await r.mount(scr)
	return scr


func test_phan_than_cooldown(r) -> void:
	GameConfig.reset()
	r.approx("TC-SKILL-01", float(GameConfig.combat()["phan_than_cooldown"]), 20.0, 1e-9, "config combat.phan_than_cooldown = 20s")
	var scr: Node = await _mount(r)
	var panel = scr.upgrade_panel
	r.check("TC-SKILL-02", scr.skill_cooldown_left(0) == 0.0 and panel.is_skill_ready(0), "mới vào game: Phân Thân sẵn sàng")

	var fired: bool = scr._on_skill_pressed(0)
	r.check("TC-SKILL-02", fired and scr._phan_than_fx != null, "bấm lúc sẵn sàng: tung VFX Phân Thân")
	r.approx("TC-SKILL-02", scr.skill_cooldown_left(0), 20.0, 1e-6, "bấm xong bắt đầu hồi 20s")
	r.check("TC-SKILL-02", not panel.is_skill_ready(0), "nút kỹ năng chuyển sang trạng thái hồi")

	var again: bool = scr._on_skill_pressed(0)
	r.check("TC-SKILL-03", not again, "bấm lúc đang hồi: không tung lại")
	r.approx("TC-SKILL-03", scr.skill_cooldown_left(0), 20.0, 1e-6, "bấm lúc đang hồi: không reset đồng hồ")

	scr._process(7.5)
	r.approx("TC-SKILL-04", scr.skill_cooldown_left(0), 12.5, 1e-6, "7.5s sau còn 12.5s")
	scr._process(30.0)
	r.approx("TC-SKILL-04", scr.skill_cooldown_left(0), 0.0, 1e-9, "hồi xong về 0 (không âm)")
	r.check("TC-SKILL-04", panel.is_skill_ready(0), "hồi xong: nút sẵn sàng")
	r.check("TC-SKILL-04", scr._on_skill_pressed(0), "hồi xong: bấm tung được lại")
	scr.queue_free()
