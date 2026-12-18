extends Node2D
## VFX kỹ năng "Phân Thân Chạy Deadline" của Tôn Ngộ Không.
##
## Diễn biến (~2.4s):
##   0.00  Ngộ Không xoáy lông thành phân thân (Xoay) + đồng hồ báo thức bật lên đầu, rung "DEADLINE!" (DongHo)
##   0.40  vòng sung dưới chân (VongSung) + 3 phân thân "bụp" ra trong làn khói (Khoi)
##   0.60  3 phân thân lao sang phải theo 3 làn, kéo vệt tốc độ (VetTocDo), rải giấy tờ (GiayTo)
##   ~1.3  từng phân thân chém trúng mục tiêu (ChemTrang + NoSao + chữ "BỐP!"), rồi thở dốc đổ mồ hôi (GiotMoHoi)
##   ~1.95 phân thân tan thành khói
##
## Phân thân KHÔNG dựng lại model 3D: chỉ là TextureRect lấy ViewportTexture của Hero (1 lần render, N bản vẽ), nhuộm vàng.
## Mọi sprite/label hiệu ứng đều lấy từ pool (không new/free lúc chạy) để giữ 60 FPS.
##
## Dùng:  var fx = preload(".../phan_than_vfx.tscn").instantiate(); main_ui.add_child(fx); fx.play($Hero)
## Node này phải nằm CÙNG không gian toạ độ với Hero (vd con của MainUI) và vẽ sau Hero để nằm trên.
## Tín hiệu: clone_hit(index, pos) để sau này gắn sát thương; finished khi diễn xong.

signal clone_hit(index: int, pos: Vector2)
signal finished

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const TEX_PATH := "res://assets/fx/ngo_khong/phan_than/FX_NgoKhong_PhanThan_%s_v01.png"
const KINDS := ["Khoi", "Xoay", "VetTocDo", "ChemTrang", "NoSao", "VongSung", "DongHo", "GiayTo", "GiotMoHoi"]

## Số lượng pool từng loại (đủ cho 1 lần diễn; diễn chồng lên nhau sẽ tự nở thêm).
const POOL_SIZE := {"Khoi": 8, "Xoay": 1, "ChemTrang": 3, "NoSao": 3, "VongSung": 1, "DongHo": 1, "GiayTo": 14, "GiotMoHoi": 6}

## Hero (hero_runner.tscn): viewport 300x340, nhân vật cao ~275px, chân tại ~(161, 294) trong khung.
const HERO_BOX := Vector2(300, 340)
const HERO_FEET := Vector2(161, 294)
const HERO_CHEST := Vector2(161, 170)

const CLONE_COUNT := 3
const CLONE_TINT := Color(1.0, 0.84, 0.46, 0.86)
## Vị trí xuất hiện của phân thân, tính từ ngực Ngộ Không.
const CLONE_SPAWN := [Vector2(-35, -75), Vector2(-60, 5), Vector2(-35, 85)]
## Làn chạy: lệch so với điểm đích (x, y). Làn dưới to hơn một chút (gần camera).
const LANE_OFFSET := [Vector2(-60, -52), Vector2(40, 4), Vector2(-50, 60)]
const LANE_SCALE := [0.92, 1.0, 1.07]
const DEFAULT_TARGET_DX := 165.0   # đích mặc định: bên phải Hero (nửa phải màn hình là chỗ quái chạy tới)

const T_DASH := 0.60
const T_DASH_STAGGER := 0.08
const DASH_TIME := 0.55
const HIT_TEXTS := ["BỐP!", "CHÁT!", "ĐÙNG!"]
const HIT_TEXT_OFFSET := [Vector2(-30, -70), Vector2(60, -105), Vector2(0, -40)]

var _pool := {}            # kind -> Array[Sprite2D] đang rảnh
var _tex := {}             # kind -> Texture2D
var _labels: Array[Label] = []
var _clones: Array[TextureRect] = []
var _tweens: Array[Tween] = []
var _playing := false
var _center := Vector2.ZERO      # ngực Hero (toạ độ node này)
var _feet := Vector2.ZERO
var _target := Vector2.ZERO


func _ready() -> void:
	z_index = 20
	for k in KINDS:
		_tex[k] = load(TEX_PATH % k) as Texture2D
		_pool[k] = []
	for k in POOL_SIZE:
		for i in POOL_SIZE[k]:
			_release(_make_sprite(k))
	for i in 4:
		_release_label(_make_label())
	for i in CLONE_COUNT:
		_clones.append(_make_clone())


## hero: node hero_runner (có con "Viewport"). target: điểm đích (toạ độ node này); bỏ trống = bên phải Hero.
func play(hero: Control, target: Vector2 = Vector2.INF) -> void:
	var vp := hero.get_node_or_null("Viewport") as SubViewport
	if vp == null:
		push_warning("PhanThanVFX: Hero thiếu node Viewport")
		return
	stop()
	_playing = true
	var origin := to_local(hero.global_position)
	_center = origin + HERO_CHEST
	_feet = origin + HERO_FEET
	_target = target if target != Vector2.INF else _center + Vector2(DEFAULT_TARGET_DX, 0)
	for c in _clones:
		c.texture = vp.get_texture()

	_charge()
	_clock()
	var seq := _tw().set_parallel(true)
	seq.tween_callback(_shockwave).set_delay(0.40)
	for i in CLONE_COUNT:
		seq.tween_callback(_spawn_clone.bind(i)).set_delay(0.40 + i * 0.05)
		var t0 := T_DASH + i * T_DASH_STAGGER
		seq.tween_callback(_dash.bind(i)).set_delay(t0)
		for k in 3:
			seq.tween_callback(_paper.bind(i)).set_delay(t0 + 0.08 + k * 0.14)
		seq.tween_callback(_hit.bind(i)).set_delay(t0 + DASH_TIME)
		seq.tween_callback(_vanish.bind(i)).set_delay(1.95 + i * 0.06)
	seq.tween_callback(_done).set_delay(2.45)


## Dừng ngay, trả hết về pool (vd. chuyển cảnh giữa chừng).
func stop() -> void:
	for t in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
	for c in get_children():
		if c is Sprite2D:
			_release(c)
		elif c is Label:
			_release_label(c)
	for c in _clones:
		c.visible = false
		c.get_node("Trail").modulate.a = 0.0
	_playing = false


func is_playing() -> bool:
	return _playing


func _done() -> void:
	_playing = false
	finished.emit()


# ---------------------------------------------------------------- pha 1: nạp chiêu

func _charge() -> void:
	var s := _fx("Xoay", _center + Vector2(0, -6), 70.0)
	var base := s.scale
	s.scale = base * 0.35
	s.modulate.a = 0.0
	var t := _tw().set_parallel(true)
	t.tween_property(s, "scale", base * 3.1, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "rotation", TAU * 0.65, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 1.0, 0.1)
	t.tween_property(s, "modulate:a", 0.0, 0.25).set_delay(0.28)
	t.chain().tween_callback(_release.bind(s))


func _clock() -> void:
	var pos := _center + Vector2(-5, -195)
	var s := _fx("DongHo", pos, 22.0)
	var base := s.scale * 5.6      # 22 -> ~125px
	s.scale = Vector2.ZERO
	var t := _tw()
	t.tween_property(s, "scale", base, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# rung chuông: lắc qua lại, tắt dần
	for a in [0.24, -0.20, 0.15, -0.10, 0.05, 0.0]:
		t.tween_property(s, "rotation", a, 0.07)
	t.tween_interval(0.12)
	t.set_parallel(true)
	t.chain().tween_property(s, "scale", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(s, "position:y", pos.y - 50.0, 0.22)
	t.chain().tween_callback(_release.bind(s))
	_text("DEADLINE!", pos + Vector2(0, -92), 50, Color("ff5a3c"), 0.9, 0.16)


func _shockwave() -> void:
	var s := _fx("VongSung", _feet + Vector2(0, -12), 150.0)
	var base := s.scale
	s.scale = base * 0.5
	var t := _tw().set_parallel(true)
	t.tween_property(s, "scale", base * 2.7, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, 0.32).set_delay(0.18)
	t.chain().tween_callback(_release.bind(s))


# ---------------------------------------------------------------- pha 2: phân thân

func _spawn_clone(i: int) -> void:
	var c := _clones[i]
	var sc: float = LANE_SCALE[i]
	c.visible = true
	c.scale = Vector2(sc, sc) * 0.4
	c.rotation = 0.0
	c.self_modulate = Color(CLONE_TINT, 0.0)
	c.get_node("Trail").modulate.a = 0.0
	var feet_at: Vector2 = _feet + (CLONE_SPAWN[i] as Vector2) + Vector2(0, 40)
	c.position = feet_at - c.pivot_offset
	_puff(_center + CLONE_SPAWN[i] + Vector2(0, 10), 120.0)
	var t := _tw().set_parallel(true)
	t.tween_property(c, "scale", Vector2(sc, sc), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "self_modulate:a", CLONE_TINT.a, 0.12)


func _dash(i: int) -> void:
	var c := _clones[i]
	var feet_to: Vector2 = _target + LANE_OFFSET[i] + Vector2(0, HERO_FEET.y - HERO_CHEST.y)
	var trail := c.get_node("Trail") as Sprite2D
	trail.modulate.a = 1.0
	trail.scale = trail.get_meta("full_scale") * Vector2(0.35, 1.0)
	var t := _tw().set_parallel(true)
	t.tween_property(trail, "scale", trail.get_meta("full_scale"), DASH_TIME * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position", feet_to - c.pivot_offset, DASH_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(c, "rotation", 0.1, DASH_TIME * 0.5)      # chúi người về phía trước
	t.tween_property(trail, "modulate:a", 0.0, 0.2).set_delay(DASH_TIME - 0.05)


func _paper(i: int) -> void:
	var c := _clones[i]
	var from := c.position + c.pivot_offset + Vector2(randf_range(-30, 10), randf_range(-170, -60))
	var s := _fx("GiayTo", from, randf_range(48.0, 64.0), randf_range(-0.6, 0.6))
	var drift := Vector2(randf_range(-150.0, -70.0), randf_range(-80.0, 20.0))
	var t := _tw().set_parallel(true)
	t.tween_property(s, "position", from + drift, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "rotation", s.rotation + randf_range(-2.8, 2.8), 0.7)
	t.tween_property(s, "modulate:a", 0.0, 0.25).set_delay(0.45)
	t.chain().tween_callback(_release.bind(s))


# ---------------------------------------------------------------- pha 3: va chạm

func _hit(i: int) -> void:
	var c := _clones[i]
	var at := c.position + c.pivot_offset + Vector2(45, -105)       # tầm ngực/vai phía trước phân thân
	var slash := _fx("ChemTrang", at + Vector2(10, 0), 70.0, randf_range(-0.5, 0.2))
	var sb := slash.scale
	slash.scale = sb * 0.4
	var t := _tw().set_parallel(true)
	t.tween_property(slash, "scale", sb * 2.6, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(slash, "modulate:a", 0.0, 0.16).set_delay(0.14)
	t.chain().tween_callback(_release.bind(slash))

	var burst := _fx("NoSao", at + Vector2(25, -5), 40.0, randf_range(-0.3, 0.3))
	var bb := burst.scale
	burst.scale = bb * 0.3
	var t2 := _tw().set_parallel(true)
	t2.tween_property(burst, "scale", bb * 2.7, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_property(burst, "modulate:a", 0.0, 0.2).set_delay(0.14)
	t2.chain().tween_callback(_release.bind(burst))

	_text(HIT_TEXTS[i % HIT_TEXTS.size()], at + HIT_TEXT_OFFSET[i % HIT_TEXT_OFFSET.size()], 40, UIKit.C_GOLD, 0.6, 0.12)
	clone_hit.emit(i, at)

	# thở dốc: rung nhẹ + đổ mồ hôi trên đầu
	var shake := _tw()
	for k in 4:
		shake.tween_property(c, "position:x", c.position.x + (6.0 if k % 2 == 0 else -6.0), 0.04)
	var head := c.position + c.pivot_offset + Vector2(30, -230)
	var sw := _fx("GiotMoHoi", head, 78.0)
	sw.modulate.a = 0.0
	var t3 := _tw().set_parallel(true)
	t3.tween_property(sw, "modulate:a", 1.0, 0.1)
	t3.tween_property(sw, "position:y", head.y + 34.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t3.tween_property(sw, "modulate:a", 0.0, 0.25).set_delay(0.38)
	t3.chain().tween_callback(_release.bind(sw))


func _vanish(i: int) -> void:
	var c := _clones[i]
	if not c.visible:
		return
	_puff(c.position + c.pivot_offset + Vector2(0, -100), 120.0)
	var t := _tw().set_parallel(true)
	t.tween_property(c, "self_modulate:a", 0.0, 0.18)
	t.tween_property(c, "scale", c.scale * 0.85, 0.18)
	t.chain().tween_callback(func(): c.visible = false)


func _puff(pos: Vector2, size: float) -> void:
	var s := _fx("Khoi", pos, size * 0.5, randf_range(-0.3, 0.3))
	var base := s.scale
	s.scale = base * 0.5
	var t := _tw().set_parallel(true)
	t.tween_property(s, "scale", base * 2.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "position:y", pos.y - 26.0, 0.5)
	t.tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.2)
	t.chain().tween_callback(_release.bind(s))


## Chữ tượng thanh: nảy to lên rồi trôi lên và mờ.
func _text(txt: String, pos: Vector2, font_size: int, color: Color, hold: float, pop: float) -> void:
	var l := _take_label()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.size = Vector2(420, font_size * 1.4)
	l.pivot_offset = l.size * 0.5
	l.position = pos - l.size * 0.5
	l.modulate.a = 1.0
	l.scale = Vector2.ZERO
	l.rotation = randf_range(-0.12, 0.12)
	l.visible = true
	var t := _tw()
	t.tween_property(l, "scale", Vector2.ONE * 1.18, pop).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector2.ONE, 0.06)
	t.tween_interval(hold * 0.5)
	t.set_parallel(true)
	t.chain().tween_property(l, "position:y", l.position.y - 46.0, hold * 0.5)
	t.tween_property(l, "modulate:a", 0.0, hold * 0.5)
	t.chain().tween_callback(_release_label.bind(l))


# ---------------------------------------------------------------- pool & tiện ích

func _tw() -> Tween:
	var t := create_tween()
	_tweens = _tweens.filter(func(x: Tween) -> bool: return x.is_valid())
	_tweens.append(t)
	return t


## Lấy sprite từ pool, đặt sẵn kích thước theo chiều RỘNG width_px (scale đồng nhất).
func _fx(kind: String, pos: Vector2, width_px: float, rot: float = 0.0) -> Sprite2D:
	var list: Array = _pool[kind]
	var s: Sprite2D = list.pop_back() if not list.is_empty() else _make_sprite(kind)
	s.position = pos
	s.rotation = rot
	var k := width_px / float(_tex[kind].get_width())
	s.scale = Vector2(k, k)
	s.modulate = Color.WHITE
	s.visible = true
	move_child(s, -1)
	return s


func _make_sprite(kind: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex[kind]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.set_meta("kind", kind)
	s.visible = false
	add_child(s)
	return s


func _release(s: Sprite2D) -> void:
	s.visible = false
	var list: Array = _pool[s.get_meta("kind")]
	if not list.has(s):
		list.append(s)


func _make_label() -> Label:
	var l := UIKit.label("", 48, UIKit.C_GOLD, 8, HORIZONTAL_ALIGNMENT_CENTER)
	l.visible = false
	add_child(l)
	return l


func _take_label() -> Label:
	var l: Label = _labels.pop_back() if not _labels.is_empty() else _make_label()
	move_child(l, -1)
	return l


func _release_label(l: Label) -> void:
	l.visible = false
	if not _labels.has(l):
		_labels.append(l)


## Một phân thân: TextureRect vẽ ViewportTexture của Hero + sprite vệt tốc độ đặt phía sau lưng.
func _make_clone() -> TextureRect:
	var c := TextureRect.new()
	c.name = "Clone"
	c.size = HERO_BOX
	c.pivot_offset = HERO_FEET
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = TextureRect.STRETCH_SCALE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.visible = false
	var trail := Sprite2D.new()
	trail.name = "Trail"
	trail.texture = _tex["VetTocDo"]
	trail.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k := 250.0 / float(_tex["VetTocDo"].get_width())
	trail.scale = Vector2(k, k)
	trail.set_meta("full_scale", trail.scale)
	trail.position = HERO_CHEST + Vector2(-150, 8)       # mũi nhọn của vệt chỉ về phía Hero chạy (phải)
	trail.modulate.a = 0.0
	c.add_child(trail)
	add_child(c)
	return c
