extends RefCounted
## Bố cục màn hình chính (assets/ui/main/main_screen.tscn): 4 vùng, thanh menu 5 nút (Thỉnh Kinh giữa, to hơn),
## nút nhún < 300 ms (UI-04) + phát signal, định dạng số, chân nhân vật nằm trong khung chiến đấu.
## TC-UI-LAYOUT-01..06

const SCENE := "res://assets/ui/main/main_screen.tscn"
const UIFormat := preload("res://assets/ui/main/ui_format.gd")
const NAV_ORDER := ["nhan_su", "hanh_trang", "thinh_kinh", "tap_doan", "cua_hang"]


func _load(r) -> Control:
	var s: Control = (load(SCENE) as PackedScene).instantiate()
	await r.mount(s)
	await r.frames(3)
	return s


func test_regions_and_nav(r) -> void:
	var s := await _load(r)
	r.check("TC-UI-LAYOUT-01", s != null, "nạp được main_screen.tscn")
	# thứ tự dọc: HUD (trên) < khu chiến đấu < panel nâng cấp < thanh menu
	var hud_h: float = s.hud.size.y
	r.check("TC-UI-LAYOUT-01", hud_h > 150.0 and hud_h < 400.0, "HUD cao %.0f px" % hud_h)
	r.check("TC-UI-LAYOUT-01", s.battle.size.y > 900.0, "khu chiến đấu cao %.0f px" % s.battle.size.y)
	r.check("TC-UI-LAYOUT-01", s.upgrade_panel.position.y >= s.battle.size.y - 0.5, "panel nâng cấp nằm dưới khu chiến đấu")
	r.check("TC-UI-LAYOUT-01", s.nav.position.y > s.upgrade_panel.position.y, "thanh menu nằm dưới panel")
	r.check("TC-UI-LAYOUT-01", absf(s.nav.position.y + s.nav.size.y - 1672.0) < 0.5, "thanh menu chạm đáy canvas 1672")

	# 5 nút đúng thứ tự trái -> phải, nút giữa ở chính giữa và lớn nhất
	var btns: Dictionary = s.nav.buttons
	r.check("TC-UI-LAYOUT-02", btns.size() == 5, "có %d nút menu" % btns.size())
	var xs := []
	for id in NAV_ORDER:
		r.check("TC-UI-LAYOUT-02", btns.has(id), "có nút %s" % id)
		xs.append(btns[id].position.x if btns.has(id) else 0.0)
	var sorted := xs.duplicate()
	sorted.sort()
	r.check("TC-UI-LAYOUT-02", xs == sorted, "thứ tự nút từ trái sang phải đúng")
	var center: Control = btns["thinh_kinh"]
	r.approx("TC-UI-LAYOUT-03", center.position.x + center.size.x * 0.5, 470.5, 1.0, "Thỉnh Kinh nằm chính giữa")
	for id in NAV_ORDER:
		if id != "thinh_kinh":
			var b: Control = btns[id]
			r.check("TC-UI-LAYOUT-03", center.size.x > b.size.x * 1.2 and center.size.y > b.size.y, "Thỉnh Kinh lớn hơn %s" % id)
	await r.frames(1)
	s.queue_free()


func test_signals_and_bounce(r) -> void:
	var s := await _load(r)
	var got := []
	s.nav_pressed.connect(func(id): got.append(id))
	for id in NAV_ORDER:
		s.nav.buttons[id].pressed.emit()
	r.check("TC-UI-LAYOUT-04", got == NAV_ORDER, "nav_pressed phát đúng 5 id: %s" % str(got))

	var up := []
	s.upgrade_pressed.connect(func(id): up.append(id))
	for c in s.upgrade_panel.get_children():
		if c is Button and c.get_class() == "Button":
			pass
	# nhấn nút nâng cấp đầu tiên tìm được trong thẻ tướng
	var found := _find_buttons(s.upgrade_panel)
	r.check("TC-UI-LAYOUT-04", found.size() >= 9, "panel có >= 9 nút (5 nâng cấp + 4 kỹ năng...): %d" % found.size())

	# nhún: nhấn xuống thu nhỏ, nhả ra trở lại 1.0 trong < 300 ms
	var b: Button = s.nav.buttons["hanh_trang"]
	b.button_down.emit()
	await r.frames(8)
	r.check("TC-UI-LAYOUT-05", b.scale.x < 0.97, "scale khi nhấn = %.3f (< 0.97)" % b.scale.x)
	b.button_up.emit()
	await s.get_tree().create_timer(0.30).timeout
	r.approx("TC-UI-LAYOUT-05", b.scale.x, 1.0, 0.02, "scale sau 300 ms nhả nút")
	await r.frames(1)
	s.queue_free()


func _find_buttons(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_find_buttons(c))
	return out


func test_format_and_battle_area(r) -> void:
	r.check("TC-UI-LAYOUT-06", UIFormat.compact(999) == "999", "999 -> %s" % UIFormat.compact(999))
	r.check("TC-UI-LAYOUT-06", UIFormat.compact(12500) == "12.5K", "12500 -> %s" % UIFormat.compact(12500))
	r.check("TC-UI-LAYOUT-06", UIFormat.compact(1250000) == "1.2M", "1250000 -> %s" % UIFormat.compact(1250000))
	r.check("TC-UI-LAYOUT-06", UIFormat.compact(125000) == "125K", "125000 -> %s" % UIFormat.compact(125000))
	r.check("TC-UI-LAYOUT-06", UIFormat.fraction(42, 60) == "42/60", "thể lực 42/60")

	# chân nhân vật (Slot_1) và mặt đường phải nằm trong khung chiến đấu
	var s := await _load(r)
	var slot: Node2D = s.main_ui.get_node("Slots/Slot_1")
	var feet_y: float = s.battle.global_position.y + s.main_ui.position.y + slot.position.y
	r.check("TC-UI-LAYOUT-06", feet_y > 0.0 and feet_y < s.battle.size.y, "chân nhân vật y=%.0f trong khung chiến đấu cao %.0f" % [feet_y, s.battle.size.y])
	r.check("TC-UI-LAYOUT-06", s.battle.clip_contents, "khung chiến đấu bật clip_contents")
	await r.frames(1)
	s.queue_free()


func test_side_menu(r) -> void:
	var s := await _load(r)
	var ids := ["livestream", "arena", "summon", "quest", "settings", "mail"]
	var btns: Dictionary = s.side_menu.buttons
	r.check("TC-UI-LAYOUT-07", btns.size() == 6, "menu phụ có %d nút" % btns.size())
	for id in ids:
		r.check("TC-UI-LAYOUT-07", btns.has(id), "có nút %s" % id)
	# cột trái: livestream/arena/summon xếp dọc từ trên xuống; cột phải: quest/settings/mail
	for col in [["livestream", "arena", "summon"], ["quest", "settings", "mail"]]:
		var ys := []
		for id in col:
			ys.append(btns[id].position.y)
		r.check("TC-UI-LAYOUT-08", ys[0] < ys[1] and ys[1] < ys[2], "cột %s xếp dọc đúng thứ tự" % str(col))
	r.check("TC-UI-LAYOUT-08", btns["livestream"].position.x < 470.0 and btns["quest"].position.x > 470.0, "cột trái/phải đúng phía")
	# nằm dưới HUD, không chạm làn hero (y > 830) và nằm trong khu chiến đấu
	var top: float = s.side_menu.position.y
	var bottom: float = top + s.side_menu.total_height
	r.check("TC-UI-LAYOUT-08", top >= s.hud.content_height, "menu phụ nằm dưới HUD (y=%.0f)" % top)
	r.check("TC-UI-LAYOUT-08", bottom < 830.0, "menu phụ kết thúc y=%.0f, trên làn hero" % bottom)
	# signal
	var got := []
	s.side_pressed.connect(func(id): got.append(id))
	for id in ids:
		btns[id].pressed.emit()
	r.check("TC-UI-LAYOUT-09", got == ids, "side_pressed phát đúng 6 id: %s" % str(got))
	await r.frames(1)
	s.queue_free()


## Đội hình 3 hàng 2-2-1: hàng 1 Ngộ Không + Bát Giới, hàng 2 Sa Tăng + Bạch Long Mã, hàng 3 Đường Tăng (sau cùng).
func test_formation_2_2_1(r) -> void:
	var s := await _load(r)
	var ui: Control = s.main_ui
	var names := ["Hero", "Hero_BatGioi", "Hero_SaTang", "Hero_BachLong", "Hero_DuongTang"]
	var feet := {}
	for n in names:
		var h: Control = ui.get_node_or_null(n)
		r.check("TC-UI-LAYOUT-10", h != null and h.has_method("set_running"), "có hero %s điều khiển được (set_running)" % n)
		if h != null:
			feet[n] = h.position + Vector2(150, 290)
	if feet.size() == 5:
		# slot marker khớp chân hero
		for i in 5:
			var m: Node2D = ui.get_node_or_null("Slots/Slot_%d" % (i + 1))
			r.check("TC-UI-LAYOUT-10", m != null and m.position.distance_to(feet[names[i]]) < 0.5, "Slot_%d khớp chân %s" % [i + 1, names[i]])
		# hàng: x giảm dần từ hàng 1 -> hàng 3 (hàng đầu gần quái bên phải nhất)
		var row1_min := minf(feet["Hero"].x, feet["Hero_BatGioi"].x)
		var row2_max := maxf(feet["Hero_SaTang"].x, feet["Hero_BachLong"].x)
		var row2_min := minf(feet["Hero_SaTang"].x, feet["Hero_BachLong"].x)
		r.check("TC-UI-LAYOUT-11", row1_min > row2_max, "hàng 1 (x>=%.0f) đứng trước hàng 2 (x<=%.0f)" % [row1_min, row2_max])
		r.check("TC-UI-LAYOUT-11", row2_min > feet["Hero_DuongTang"].x, "Đường Tăng (x=%.0f) đứng sau cùng, sau hàng 2 (x>=%.0f)" % [feet["Hero_DuongTang"].x, row2_min])
		r.check("TC-UI-LAYOUT-11", feet["Hero"].x == 540.0 and feet["Hero"].y == 1235.0, "Ngộ Không giữ (540,1235) khớp GROUND_Y/CONTACT_X của BattleField")
		# vẽ đè đúng chiều sâu: y chân lớn hơn (gần camera) thì node đứng sau trong cây (vẽ sau)
		var order := {}
		for n in names:
			order[n] = ui.get_node(n).get_index()
		var ok := true
		for a in names:
			for b in names:
				if feet[a].y > feet[b].y and order[a] < order[b]:
					ok = false
		r.check("TC-UI-LAYOUT-11", ok, "thứ tự vẽ theo chiều sâu (y chân lớn vẽ sau)")
		# mọi chân nằm trong khung chiến đấu
		var in_frame := true
		for n in names:
			var gy: float = s.battle.global_position.y + ui.position.y + feet[n].y
			if gy < 0.0 or gy > s.battle.size.y:
				in_frame = false
		r.check("TC-UI-LAYOUT-12", in_frame, "5 hero đều đứng trong khung chiến đấu (cao %.0f)" % s.battle.size.y)
		# hero giữ chỗ cùng giao diện: set_running / can_attack
		var bl: Control = ui.get_node("Hero_BachLong")
		r.check("TC-UI-LAYOUT-12", not bl.can_attack() and not bl.is_attacking(), "Bạch Long Mã (hình giữ chỗ) chưa có đòn đánh")
		ui.set_running(false)
		await r.frames(2)
		ui.set_running(true)
	await r.frames(1)
	s.queue_free()
