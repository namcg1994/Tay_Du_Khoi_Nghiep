extends Control
## Panel nâng cấp tướng (UI-06: 5 nhân vật) + tài nguyên bánh bao + hàng kỹ năng (AUTO, 4 skill, x2).
## Panel chỉ HIỂN THỊ + phát signal: main_screen tính giá/đủ tiền (HeroProgress.quote) rồi đẩy vào set_data().
##   heroes[i] = {id, level, cost, state: "ok"|"poor"|"maxed", levels: số cấp sẽ nâng theo chế độ x1/x10/MAX}
## Nút giá dùng icon Công đức (sen). Thiếu tiền => nút xám; bấm vẫn phát upgrade_pressed để main_screen rung thẻ + báo lỗi.

signal upgrade_pressed(hero_id: String)
signal skill_pressed(index: int)
signal auto_toggled(on: bool)
signal speed_toggled(fast: bool)
signal multiplier_changed(mult: String)

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const UIFormat := preload("res://assets/ui/main/ui_format.gd")
const BounceButton := preload("res://assets/ui/main/bounce_button.gd")
const AutoFireRing := preload("res://assets/ui/main/auto_fire_ring.gd")

const WIDTH := 941.0
const CARD_W := 164.0
const CARD_H := 186.0
const CARD_GAP := 8.0
const CARDS_Y := 88.0
const SKILL_Y := 280.0
const SKILL_D := 76.0

const MULTS := ["x1", "x10", "MAX"]
const MODE_VALUES := [1, 10, 0]      # khớp HeroProgress.MODE_MAX = 0
const POOR_TINT := Color(0.56, 0.56, 0.62)

var _toast: Label
var _toast_tween: Tween

var _banhbao_label: Label
var _mult_label: Label
var _mult_i := 0
var _auto_on := true
var _fast_on := false
var _auto_pill: Panel
var _auto_fire: Control    # vòng lửa quay quanh viền nút AUTO (chỉ hiện khi AUTO bật)
var _speed_pill: Panel
var _cards := {}          # hero_id -> {level: Label, cost: Label}
var _skills: Array = []   # trạng thái từng nút kỹ năng (vòng, lớp phủ hồi chiêu, số giây)


## Tâm icon bánh bao (toạ độ panel): đích bay của bánh bao rơi từ quái.
func banhbao_icon_center() -> Vector2:
	return Vector2(104.0 + 34.0, 50.0)


func pulse_banhbao() -> void:
	_banhbao_label.pivot_offset = _banhbao_label.size * 0.5
	var tw := _banhbao_label.create_tween()
	tw.tween_property(_banhbao_label, "scale", Vector2(1.22, 1.22), 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banhbao_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func build(heroes: Array, skills: Array) -> void:
	for c in get_children():
		c.queue_free()
	_cards.clear()
	_skills.clear()
	_auto_pill = null
	_auto_fire = null
	_toast = null
	size = Vector2(WIDTH, 372)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# nền panel: khung vàng hoa văn mây ở 4 góc (kéo xuống dưới thanh menu cho khỏi hở)
	add_child(UIKit.framed(Rect2(-4, 0, WIDTH + 8, 408), "Panel", [129, 93, 129, 61]))

	# --- header: bánh bao | tiêu đề | hệ số nâng cấp ---
	var hx := 104.0
	add_child(UIKit.framed(Rect2(hx + 28, 22, 168, 56), "Pill", 28))
	add_child(UIKit.icon("UI_Icon_Banhbao_v01", Rect2(hx, 16, 68, 68)))
	_banhbao_label = UIKit.label("", 30, UIKit.C_TEXT, 5, HORIZONTAL_ALIGNMENT_CENTER)
	_banhbao_label.position = Vector2(hx + 66, 22)
	_banhbao_label.size = Vector2(124, 56)
	add_child(_banhbao_label)

	# ruy băng đỏ ở giữa, nhô lên đè lên mép trên khung
	add_child(UIKit.framed(Rect2(300, 10, 341, 76), "Banner", [68, 0, 68, 0]))
	var title := UIKit.label("ĐỘI HÌNH THỈNH KINH", 25, UIKit.C_GOLD, 6, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(300, 16)
	title.size = Vector2(341, 56)
	add_child(title)

	var mult := BounceButton.new()
	mult.position = Vector2(WIDTH - 104 - 132, 22)
	mult.size = Vector2(132, 56)
	mult.add_child(UIKit.framed(Rect2(0, 0, 132, 56), "BtnRed", 22))
	_mult_label = UIKit.label("Nâng " + MULTS[0], 24, UIKit.C_CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER)
	_mult_label.size = Vector2(132, 52)
	mult.add_child(_mult_label)
	mult.pressed.connect(_on_mult)
	add_child(mult)

	# --- 5 thẻ tướng ---
	var total := heroes.size() * CARD_W + (heroes.size() - 1) * CARD_GAP
	var x0 := (WIDTH - total) * 0.5
	for i in heroes.size():
		_add_card(heroes[i], Vector2(x0 + i * (CARD_W + CARD_GAP), CARDS_Y))

	# --- hàng kỹ năng ---
	_auto_pill = _add_pill("AUTO", Vector2(MARGIN_L(), SKILL_Y + 10), _auto_on)
	_speed_pill = _add_pill("x2", Vector2(WIDTH - MARGIN_L() - 120, SKILL_Y + 10), false)
	var gap := 18.0
	var sw := skills.size() * SKILL_D + (skills.size() - 1) * gap
	var sx := (WIDTH - sw) * 0.5
	for i in skills.size():
		_add_skill(skills[i], i, Vector2(sx + i * (SKILL_D + gap), SKILL_Y))

	# thông báo nổi (SẾP DUYỆT!, thiếu Công đức...) nằm đè lên đáy khung chiến đấu, ngay trên panel
	_toast = UIKit.label("", 34, UIKit.C_GOLD, 8, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.position = Vector2(0, -78)
	_toast.size = Vector2(WIDTH, 52)
	_toast.pivot_offset = _toast.size * 0.5
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	add_child(_toast)


static func MARGIN_L() -> float:
	return 24.0


func _add_card(h: Dictionary, pos: Vector2) -> void:
	var col: Color = h["color"]
	var card := Control.new()
	card.position = pos
	card.size = Vector2(CARD_W, CARD_H)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.add_child(UIKit.framed(Rect2(0, 0, CARD_W, CARD_H), "Card", 26))
	# dải màu vai trò phía trên
	card.add_child(UIKit.panel(Rect2(12, 10, CARD_W - 24, 68), UIKit.box(Color(col, 0.34), Color(col, 0.0), 16, 0)))
	if h.has("portrait"):
		card.add_child(UIKit.icon(h["portrait"], Rect2(CARD_W * 0.5 - 36, 6, 72, 72)))
	else:
		var ini := UIKit.label(h["initials"], 38, UIKit.C_CREAM, 6, HORIZONTAL_ALIGNMENT_CENTER)
		ini.position = Vector2(10, 8)
		ini.size = Vector2(CARD_W - 20, 72)
		card.add_child(ini)
	var nm := UIKit.label(h["name"], 22, UIKit.C_TEXT, 5, HORIZONTAL_ALIGNMENT_CENTER)
	nm.position = Vector2(0, 78)
	nm.size = Vector2(CARD_W, 28)
	card.add_child(nm)
	var lv := UIKit.label("", 20, col.lightened(0.45), 4, HORIZONTAL_ALIGNMENT_CENTER)
	lv.position = Vector2(0, 103)
	lv.size = Vector2(CARD_W, 26)
	card.add_child(lv)

	var btn := BounceButton.new()
	btn.position = Vector2(10, 134)
	btn.size = Vector2(CARD_W - 20, 46)
	btn.add_child(UIKit.framed(Rect2(0, 0, btn.size.x, 46), "BtnGreen", 22))
	btn.add_child(UIKit.icon("UI_Icon_Merit_v01", Rect2(8, 4, 38, 38)))
	var cost := UIKit.label("", 22, UIKit.C_CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER)
	cost.position = Vector2(44, 0)
	cost.size = Vector2(btn.size.x - 50, 42)
	btn.add_child(cost)
	var hid: String = h["id"]
	btn.pressed.connect(func(): upgrade_pressed.emit(hid))
	card.add_child(btn)
	_cards[hid] = {"level": lv, "cost": cost, "role": h["role"], "card": card, "btn": btn, "x": pos.x, "shake": null}


## s = {icon, cooldown (còn lại lúc dựng, 0 = sẵn sàng), cd_total (tổng thời gian hồi; mặc định = cooldown), icon_inset (tuỳ chọn)}
func _add_skill(s: Dictionary, idx: int, pos: Vector2) -> void:
	var b := BounceButton.new()
	b.position = pos
	b.size = Vector2(SKILL_D, SKILL_D)
	var cd: float = s.get("cooldown", 0.0)
	var ring_ready := UIKit.frame_image("SkillRing", Rect2(0, 0, SKILL_D, SKILL_D))
	var ring_cd := UIKit.frame_image("SkillRingCd", Rect2(0, 0, SKILL_D, SKILL_D))
	b.add_child(ring_ready)
	b.add_child(ring_cd)
	var inset: float = s.get("icon_inset", 12.0)
	b.add_child(UIKit.icon(s["icon"], Rect2(inset, inset, SKILL_D - inset * 2.0, SKILL_D - inset * 2.0)))
	# lớp phủ tối hình quạt (phần thời gian còn lại, co dần theo chiều kim đồng hồ) + số giây
	var ov := Control.new()
	ov.position = Vector2(6, 6)
	ov.size = Vector2(SKILL_D - 12, SKILL_D - 12)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ov)
	var l := UIKit.label("", 26, UIKit.C_TEXT, 5, HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2(SKILL_D, SKILL_D)
	b.add_child(l)
	var st := {"btn": b, "ring_ready": ring_ready, "ring_cd": ring_cd, "ov": ov, "label": l,
			"remain": 0.0, "total": maxf(float(s.get("cd_total", cd)), 0.001), "secs": -1, "pop": null}
	ov.draw.connect(func() -> void: _draw_cd_overlay(st))
	_skills.append(st)
	b.pressed.connect(func(): skill_pressed.emit(idx))
	add_child(b)
	set_skill_cooldown(idx, cd, float(st["total"]), false)


## Cập nhật hồi chiêu nút kỹ năng idx: remaining giây còn lại (<= 0 = sẵn sàng), total = tổng thời gian hồi.
## Gọi mỗi frame được: chỉ vẽ lại lớp phủ, chỉ đổi chữ khi số giây nguyên đổi. pop = nhún nút khi vừa hồi xong.
func set_skill_cooldown(idx: int, remaining: float, total: float, pop: bool = true) -> void:
	if idx < 0 or idx >= _skills.size():
		return
	var st: Dictionary = _skills[idx]
	var was_cooling: bool = st["remain"] > 0.0
	st["remain"] = maxf(remaining, 0.0)
	st["total"] = maxf(total, 0.001)
	var cooling: bool = st["remain"] > 0.0
	(st["ring_ready"] as Control).visible = not cooling
	(st["ring_cd"] as Control).visible = cooling
	var secs: int = ceili(st["remain"] - 0.001) if cooling else 0     # trừ 1ms: 15.0000000000002 không bị làm tròn lên 16
	if secs != st["secs"]:
		st["secs"] = secs
		(st["label"] as Label).text = ("%ds" % secs) if cooling else ""
	(st["ov"] as Control).queue_redraw()
	if was_cooling and not cooling and pop:
		_pop_skill(st)


func is_skill_ready(idx: int) -> bool:
	return idx >= 0 and idx < _skills.size() and _skills[idx]["remain"] <= 0.0


func _draw_cd_overlay(st: Dictionary) -> void:
	if st["remain"] <= 0.0:
		return
	var ov: Control = st["ov"]
	var c := ov.size * 0.5
	var r := c.x
	var f: float = clampf(st["remain"] / st["total"], 0.0, 1.0)
	var a0 := -PI * 0.5 + (1.0 - f) * TAU        # quạt tối bắt đầu ở góc đã hồi tới, quay hết vòng về 12 giờ
	var pts := PackedVector2Array([c])
	var n := maxi(3, int(64.0 * f) + 2)
	for i in n + 1:
		var a := a0 + (-PI * 0.5 + TAU - a0) * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	ov.draw_colored_polygon(pts, Color(UIKit.C_NAVY, 0.72))


func _pop_skill(st: Dictionary) -> void:
	var b: Control = st["btn"]
	var old = st["pop"]
	if old != null and old.is_valid():
		old.kill()
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(1.25, 1.25), 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	st["pop"] = tw


func _add_pill(text: String, pos: Vector2, on: bool) -> Panel:
	var b := BounceButton.new()
	b.position = pos
	b.size = Vector2(120, 52)
	var p := UIKit.panel(Rect2(0, 0, 120, 52), _pill_style(on))
	b.add_child(p)
	var l := UIKit.label(text, 26, UIKit.C_CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2(120, 48)
	b.add_child(l)
	if text == "AUTO":
		_auto_fire = AutoFireRing.new()          # thêm sau chữ => lửa đè lên chữ/viền; là con của nút nên nhún theo nút
		_auto_fire.size = b.size
		_auto_fire.visible = on
		b.add_child(_auto_fire)
		b.pressed.connect(func(): set_auto(not _auto_on, true))
	else:
		b.pressed.connect(func():
			_fast_on = not _fast_on
			p.add_theme_stylebox_override("panel", _pill_style(_fast_on))
			speed_toggled.emit(_fast_on))
	add_child(b)
	return p


## AUTO bật = tự tung kỹ năng khi hồi xong. Bật: nút xanh lá; tắt: nút tím. emit_signal=false khi nạp từ save (không báo ngược).
func set_auto(on: bool, emit_signal: bool = false) -> void:
	_auto_on = on
	if _auto_pill != null:
		_auto_pill.add_theme_stylebox_override("panel", _pill_style(on))
	if _auto_fire != null:
		_auto_fire.visible = on
	if emit_signal:
		auto_toggled.emit(on)


func is_auto_on() -> bool:
	return _auto_on


func _pill_style(on: bool) -> StyleBox:
	return UIKit.frame("BtnGreen" if on else "BtnPurple", 22)


## Chế độ mua hiện tại: 1, 10 hoặc 0 (= MAX).
func mode() -> int:
	return MODE_VALUES[_mult_i]


## Nổi 1 dòng thông báo ngắn rồi mờ dần.
func toast(text: String, color: Color = UIKit.C_GOLD) -> void:
	if _toast == null:
		return
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	_toast.modulate.a = 1.0
	_toast.scale = Vector2.ONE * 0.6
	_toast.position.y = -78.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.1)
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_property(_toast, "position:y", -104.0, 0.35)


## Thẻ rung ngang (thiếu tiền).
func shake_card(hero_id: String) -> void:
	var c: Dictionary = _cards.get(hero_id, {})
	if c.is_empty():
		return
	var card: Control = c["card"]
	var tw: Tween = c["shake"]
	if tw != null and tw.is_valid():
		tw.kill()
	card.position.x = c["x"]
	tw = card.create_tween()
	for dx in [-9.0, 9.0, -6.0, 6.0, 0.0]:
		tw.tween_property(card, "position:x", float(c["x"]) + dx, 0.04)
	c["shake"] = tw


## Thẻ nảy lên khi nâng cấp thành công.
func pop_card(hero_id: String) -> void:
	var c: Dictionary = _cards.get(hero_id, {})
	if c.is_empty():
		return
	var card: Control = c["card"]
	card.pivot_offset = card.size * 0.5
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2(1.12, 1.12), 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_mult() -> void:
	_mult_i = (_mult_i + 1) % MULTS.size()
	_mult_label.text = "Nâng " + MULTS[_mult_i]
	multiplier_changed.emit(MULTS[_mult_i])


func set_data(d: Dictionary) -> void:
	_banhbao_label.text = UIFormat.compact(d.get("banhbao", 0))
	for h in d.get("heroes", []):
		var c: Dictionary = _cards.get(h["id"], {})
		if c.is_empty():
			continue
		c["level"].text = "Lv.%d · %s" % [h["level"], c["role"]]
		var st: String = h.get("state", "ok")
		var btn: Control = c["btn"]
		if st == "maxed":
			c["cost"].text = "TỐI ĐA"
			btn.modulate = POOR_TINT
		else:
			var n: int = h.get("levels", 1)
			c["cost"].text = ("x%d " % n if n > 1 else "") + UIFormat.compact(h["cost"])
			btn.modulate = Color.WHITE if st == "ok" else POOR_TINT
