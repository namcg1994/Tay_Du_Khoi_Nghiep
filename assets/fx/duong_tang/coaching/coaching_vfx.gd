extends Node2D
## VFX kỹ năng "Buổi Coaching Thức Tỉnh" của Đường Tăng.
##
## Toàn bộ hoạt cảnh là HÀM CỦA THỜI GIAN (khung = t * 30), không dùng tween rời rạc => đúng từng khung theo bảng timing của GD
## (30 fps, 72 khung ≈ 2.4 s) và chụp/kiểm được bằng seek(t):
##   khung  0..8   Sao (VFX 1) tablet phát sáng + tia lửa nhỏ; nhân vật chậm lại, lún người (pose 1)
##   khung  9..14  Hien/Lon (VFX 2-3) hologram hoa sen mở ra; nhân vật vươn lên (pose 2)
##   khung 15..20  Ruc (VFX 4) giơ tay: smear (2 bóng mờ kéo lên) + vòng gợn sóng đầu tiên (pose 3)
##   khung 21..28  Vong (VFX 5) vòng gợn sóng thứ hai; khiên bật quanh đồng đội, quái nổ sao choáng
##   khung 29..60  hologram mờ dần (thở nhẹ); khiên + sao choáng lặp (do khiên/quái còn hiệu lực)
##   khung 61..72  Tan (VFX 6) hologram tan; nhân vật thở ra, về idle (pose 4)
##
## 4 KEY POSE của Đường Tăng là tranh 2D (tools/build_coaching_pose_assets.py) đè lên hero 3D trong lúc tung skill (hero 3D mờ đi, hết skill mờ lại):
##   Lun (kéo tablet sát ngực, lún người) -> Vuon (chìa tablet ra trước) -> Dinh (giơ cao, tay kia xoè ra) -> Ha (hạ tablet, đẩy kính).
## Squash & stretch là lò xo tắt dần quanh chân ở mỗi lần vào pose; hologram bám theo tâm tablet của pose đang hiện.
## Khiên là lớp riêng (set_shield) vì sống lâu hơn hoạt cảnh: BattleField/main_screen báo thời gian khiên còn lại mỗi frame.
##
## Dùng:  var fx = preload(".../coaching_vfx.tscn").instantiate(); main_ui.add_child(fx)
##        fx.play(main_ui.get_node("Hero_DuongTang"), [allies...], func() -> Array: return [global_pos_chân_quái...])
##        mỗi frame: fx.set_shield(skill.shield_left, skill.shield_duration, skill.shield / skill.shield_total)
## Node phải cùng không gian toạ độ với các Hero (con của MainUI) và vẽ sau chúng.

signal finished

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const GameConfig := preload("res://core/game_config.gd")
const TEX_PATH := "res://assets/fx/duong_tang/coaching/FX_DuongTang_Coaching_%s_v01.png"
const KINDS := ["Sao", "Hien", "Lon", "Ruc", "Vong", "Tan"]

## Hero (hero_runner.tscn): viewport 300x340, chân tại ~(161, 294) trong khung, ngực ~(161, 170).
const HERO_BOX := Vector2(300, 340)
const HERO_FEET := Vector2(161, 294)
const HERO_CHEST := Vector2(161, 175)

const TEX_SIZE := 640.0
const HOLO_SCALE := 0.62              # px màn hình / px ảnh ở cỡ đầy đủ (hologram rộng ~400 px)
const CORE_Y := 400.0                 # lõi sen nằm ở (320, 400) trong ảnh 640x640 (tools/build_coaching_vfx_assets.py)

## Cửa sổ hiện của từng khung VFX theo số khung hoạt cảnh: [bắt đầu, kết thúc, khung mờ vào, khung mờ ra].
const WINDOWS := {
	"Sao": [0.0, 11.0, 2.0, 3.0],
	"Hien": [8.0, 14.0, 1.5, 2.5],
	"Lon": [11.0, 17.0, 2.0, 3.0],
	"Ruc": [14.0, 23.0, 1.5, 3.0],
	"Vong": [20.0, 64.0, 1.5, 4.0],
	"Tan": [60.0, 72.5, 2.0, 6.0],
}
## 4 pose 2D: canvas 704x704, tâm hai bàn chân ở POSE_ANCHOR. POSE_SCALE = px màn hình / px ảnh (chỉnh cho cao ngang hero 3D).
const POSE_TEX_PATH := "res://assets/characters/duong_tang/coaching/CHAR_DuongTang_Coaching_%s_v01.png"
const POSE_KINDS := ["Lun", "Vuon", "Dinh", "Ha"]
const POSE_ANCHOR := Vector2(352, 660)
const POSE_SCALE := 0.36
## Tâm tablet của từng pose so với POSE_ANCHOR (px ảnh) — do tool in ra.
const POSE_TABLET := [Vector2(41, -219), Vector2(154, -369), Vector2(-170, -498), Vector2(-76, -238)]
## Mỗi pose: [khung hiện ĐỦ, số khung mờ vào, biên độ squash(-)/stretch(+) lúc vào pose]
const POSE_CUTS := [
	[2.0, 2.0, -0.06],      # 1 Lun: lún người lấy đà
	[9.0, 1.5, 0.09],       # 2 Vuon: chìa tablet ra (hologram mở)
	[15.0, 1.5, 0.12],      # 3 Dinh: giơ cao (khung 15 = đỉnh theo bảng timing)
	[61.0, 2.0, -0.08],     # 4 Ha: hạ tay, thở ra
]
const POSE_FADE_OUT := 3.0      # số khung cuối: pose 2D mờ trả về hero 3D
const POSE_SPRING := Vector2(0.30, 0.80)   # (tắt dần, tần số) của lò xo squash & stretch
## Khung tư thế hero 3D (chỉ còn thấy ở 2-3 khung chuyển đầu/cuối): [khung, scale_x, scale_y, nghiêng (độ), hệ số tốc độ chạy].
const POSE := [
	[0.0, 1.00, 1.00, 0.0, 1.00],
	[8.0, 1.05, 0.93, -2.0, 0.45],       # pose 1: chậm lại, lún người lấy đà
	[9.0, 1.05, 0.93, -2.0, 0.40],
	[14.0, 0.97, 1.07, -5.0, 0.30],      # pose 2: vươn lên khi hoa sen mở
	[15.0, 0.93, 1.12, -6.0, 0.30],      # pose 3: giơ tay (đỉnh)
	[20.0, 0.95, 1.10, -4.0, 0.30],
	[21.0, 0.98, 1.06, -2.0, 0.30],
	[28.0, 1.00, 1.03, 0.0, 0.35],
	[60.0, 1.00, 1.00, 0.0, 0.55],
	[61.0, 1.04, 0.95, 2.0, 0.60],       # pose 4: hạ tay thở ra
	[66.0, 1.00, 1.00, 0.0, 0.85],
	[72.0, 1.00, 1.00, 0.0, 1.00],
]
const SMEAR_RANGE := Vector2(14.5, 20.5)
const RIPPLE_START := [15.0, 21.0]     # khung bắt đầu vòng gợn sóng 1 và 2
const RIPPLE_FRAMES := 22.0
const RIPPLE_MAX_R := 780.0
const COL_GOLD := Color(1.0, 0.80, 0.32)

## Vòm khiên (tools/build_coaching_shield_assets.py): 6 khung 640x640, tâm elip mép đáy ở (320, 400).
const SHIELD_TEX_PATH := "res://assets/fx/duong_tang/coaching/FX_DuongTang_Khien_%s_v01.png"
const SHIELD_KINDS := ["Vong", "Hien", "Lon", "No", "Lap", "Tan"]
const SHIELD_ANCHOR := Vector2(320, 400)
const SHIELD_DOME_W := 400.0          # bề ngang thân vòm trong ảnh (px ảnh)
const SHIELD_PAD := 130.0             # vòm rộng hơn khoảng cách 2 hero ngoài cùng bấy nhiêu px màn hình
const SHIELD_FEET_DROP := 14.0        # tâm elip đáy thấp hơn chân hero một chút (vòm "ôm" chân)
const SHIELD_ALPHA := 0.34            # vòm đặc, chỉ vẽ nhạt để không che hero (blend cộng)
## Mốc thời gian (giây kể từ lúc áp khiên): [khung, bắt đầu, kết thúc, mờ vào, mờ ra]
const SHIELD_SEQ := [
	["Vong", 0.0, 0.16, 0.03, 0.08],
	["Hien", 0.05, 0.30, 0.05, 0.10],
	["Lon", 0.16, 0.46, 0.06, 0.14],
	["No", 0.28, 0.66, 0.05, 0.28],
]
const SHIELD_LOOP_IN := 0.40          # giây: khung Lap (duy trì) bắt đầu hiện
const SHIELD_END_FADE := 0.50         # giây cuối: Lap -> Tan
const SHIELD_BREAK_TIME := 0.45       # vỡ/xoá sớm: chạy khung Tan trong chừng này giây

## Chữ tượng thanh: [nội dung, khung bắt đầu, số khung, cỡ chữ, màu, neo ("caster"|"holo"|"team"), lệch].
const TEXTS := [
	["Ê hèm… họp nào!", 2.0, 14.0, 34, Color("fffaf0"), "caster", Vector2(30, -262)],
	["BUỔI COACHING!", 8.0, 13.0, 44, Color("ffd66b"), "holo", Vector2(0, -165)],
	["THỨC TỈNH!", 15.0, 26.0, 66, Color("fff2b0"), "holo", Vector2(10, -215)],
	["KHIÊN KPI!", 21.0, 24.0, 48, Color("bdf4ff"), "team", Vector2(0, -170)],
	["Tan họp!", 62.0, 10.0, 40, Color("fffaf0"), "caster", Vector2(30, -262)],
]
const STUN_TEXTS := ["CHOÁNG!", "Họp 3 tiếng…", "Zzz…", "Ơ… họp à?"]
const STUN_TEXT_LIFT := [0.0, -46.0, 0.0, -46.0]   # so le độ cao để chữ của 2 quái kề nhau không đè lên nhau
const MAX_STUN_MARKS := 4
const SCREEN_W := 941.0

class Ripples extends Node2D:
	var center := Vector2.ZERO
	var rings: Array = []         # [bán kính, alpha]

	func _draw() -> void:
		for r in rings:
			var rad: float = r[0]
			var a: float = r[1]
			if a <= 0.01:
				continue
			var pts := PackedVector2Array()
			for i in 61:
				var ang := TAU * i / 60.0
				pts.append(center + Vector2(cos(ang) * rad, sin(ang) * rad * 0.2))
			draw_polyline(pts, Color(1.0, 0.72, 0.22, a * 0.55), 14.0 * a + 4.0, true)
			draw_polyline(pts, Color(1.0, 0.95, 0.72, a), 4.0, true)


## Vòm khiên ĐỒNG ĐỘI: 1 vòm chung phủ cả đội (khiên là 1 quỹ chung), vẽ từ 6 khung FX_DuongTang_Khien_*.
class Shields extends Node2D:
	var tex := {}                 # tên khung -> Texture2D
	var base := Vector2.ZERO      # tâm elip mép đáy vòm (giữa chân đội hình)
	var width_scale := 1.0        # px màn hình / px ảnh
	var layers: Array = []        # [tên khung, alpha, hệ số scale (quanh tâm đáy), lệch y (px màn hình)]

	func _draw() -> void:
		for l in layers:
			var al: float = l[1]
			if al <= 0.004:
				continue
			var s: float = width_scale * float(l[2])
			var t: Texture2D = tex[l[0]]
			var o: Vector2 = base + Vector2(0, float(l[3])) - SHIELD_ANCHOR * s
			draw_texture_rect(t, Rect2(o, Vector2(TEX_SIZE, TEX_SIZE) * s), false, Color(1, 1, 1, clampf(al, 0.0, 1.0)))


var _tex := {}
var _holo := {}                  # kind -> Sprite2D
var _ripples: Ripples
var _shields: Shields
var _poses: Array[Sprite2D] = []
var _pose_tex := {}
var _ghosts: Array[Sprite2D] = []
var _marks: Array[Sprite2D] = []
var _mark_labels: Array[Label] = []
var _labels: Array[Label] = []

var _caster: Control
var _allies: Array = []
var _enemy_feet: Callable
var _playing := false
var _t := 0.0
var _fps := 30.0
var _total := 72.0
var _burst_done := false
var _burst_pos: Array[Vector2] = []
var _base_run := 0.9
var _base_pivot := Vector2.ZERO
var _base_scale := Vector2.ONE
var _base_rot := 0.0
var _base_mod := Color.WHITE
var _shield_left := 0.0
var _shield_total := 1.0
var _shield_ratio := 1.0
var _shield_clock := 0.0
var _shield_last_ratio := 1.0
var _shield_hit := 0.0               # xung sáng khi khiên gánh đòn (giảm dần về 0)
var _shield_end := 0.0               # giây còn lại của hoạt cảnh vỡ khiên (khung Tan)
var _shield_base := Vector2.ZERO     # vị trí vòm lần vẽ cuối (để vẽ nốt cảnh vỡ khi đội đã đổi chỗ)
var _shield_scale := 1.0


func _ready() -> void:
	z_index = 22
	var c: Dictionary = GameConfig.skills()["coaching"]
	_fps = float(c["fps"])
	_total = float(c["total_frames"])
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for k in KINDS:
		_tex[k] = load(TEX_PATH % k) as Texture2D
	for k in POSE_KINDS:
		_pose_tex[k] = load(POSE_TEX_PATH % k) as Texture2D if _art_ok(POSE_TEX_PATH % k) else null
		var ps := Sprite2D.new()
		ps.texture = _pose_tex[k]
		ps.centered = false
		ps.offset = -POSE_ANCHOR
		ps.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ps.visible = false
		add_child(ps)
		_poses.append(ps)
	_ripples = Ripples.new()
	_ripples.material = add
	add_child(_ripples)
	_shields = Shields.new()
	_shields.material = add
	_shields.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for k in SHIELD_KINDS:
		_shields.tex[k] = load(SHIELD_TEX_PATH % k) as Texture2D
	add_child(_shields)
	for k in KINDS:
		_holo[k] = _make_sprite(_tex[k], add)
	for i in MAX_STUN_MARKS:
		_marks.append(_make_sprite(_tex["Sao"], add))
		_mark_labels.append(_make_label())
	for i in 2:
		var g := Sprite2D.new()
		g.texture = _pose_tex["Dinh"]
		g.centered = false
		g.offset = -POSE_ANCHOR
		g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		g.material = add
		g.visible = false
		add_child(g)
		_ghosts.append(g)
	for t in TEXTS:
		_labels.append(_make_label())
	_hide_all()
	set_process(true)


## caster: Hero_DuongTang. allies: các Hero được khiên (để vẽ bong bóng, kể cả caster).
## enemy_feet: Callable trả Array toạ độ GLOBAL chân các quái bị choáng (gọi đúng khung áp hiệu ứng).
func play(caster: Control, allies: Array = [], enemy_feet: Callable = Callable()) -> void:
	stop()
	_caster = caster
	_allies = allies
	_enemy_feet = enemy_feet
	_base_run = float(caster.get("run_speed")) if caster.get("run_speed") != null else 0.9
	_base_pivot = caster.pivot_offset
	_base_scale = caster.scale
	_base_rot = caster.rotation
	_base_mod = caster.modulate
	caster.pivot_offset = HERO_FEET
	_t = 0.0
	_burst_done = false
	_burst_pos.clear()
	_playing = true
	_update()


## Nhảy tới thời điểm t giây (dùng cho công cụ chụp khung). Không tự chạy tiếp.
func seek(t: float, caster: Control = null, allies: Array = [], enemy_feet: Callable = Callable()) -> void:
	if not _playing or (caster != null and caster != _caster):
		if caster != null:
			play(caster, allies, enemy_feet)
	_playing = true
	if t < _t:
		_burst_done = false
		_burst_pos.clear()
	_t = t
	_update()
	_playing = false    # đóng băng ở khung này (không tiến tiếp); gọi lại seek để đổi khung
	set_process(false)


func stop() -> void:
	_restore_caster()
	_playing = false
	set_process(true)
	_hide_all()


func is_playing() -> bool:
	return _playing


## Khung hiện tại của hoạt cảnh (-1 nếu không chạy).
func current_frame() -> float:
	return _t * _fps if _playing else -1.0


## Khiên: left = giây còn lại (0 = không có), total = tổng thời gian khiên, ratio = phần khiên còn lại (0..1, để mờ dần khi sắp vỡ).
func set_shield(left: float, total: float, ratio: float = 1.0) -> void:
	if left <= 0.0 and _shield_left > SHIELD_END_FADE:
		_shield_end = SHIELD_BREAK_TIME                  # khiên vỡ / bị xoá giữa chừng: chạy khung Tan
	elif left > 0.0 and _shield_left <= 0.0:
		_shield_end = 0.0
		_shield_hit = 0.0
		_shield_last_ratio = 1.0
	if left > 0.0 and ratio < _shield_last_ratio - 0.0005:
		_shield_hit = 1.0                                # gánh đòn: sáng loé
	_shield_last_ratio = ratio
	_shield_left = left
	_shield_total = maxf(total, 0.001)
	_shield_ratio = ratio
	set_process(true)


func _process(delta: float) -> void:
	if _playing:
		_t += delta
		_update()
		if _t >= _total / _fps:
			_finish()
	_update_shield(delta)


func _finish() -> void:
	_restore_caster()
	_playing = false
	_hide_all()
	finished.emit()


# ---------------------------------------------------------------- vẽ theo khung

func _update() -> void:
	var f := _t * _fps
	var feet := _caster_feet()
	var holo := feet + _tablet_at(f) * POSE_SCALE + Vector2(0, -5.0 * sin(_t * 5.0))
	_update_holo(f, holo)
	_update_ripples(f, feet)
	_update_pose(f)
	_update_pose_art(f, feet)
	_update_smear(f, feet)
	_update_burst(f)
	_update_texts(f, feet, holo)
	_update_shield(0.0)


func _caster_feet() -> Vector2:
	return _feet_of(_caster)


## Chân hero theo vị trí bố cục (không tính co giãn/nghiêng tween quanh pivot, nếu không chân trôi theo pose giả của hero 3D).
func _feet_of(c: Control) -> Vector2:
	var par := c.get_parent() as CanvasItem
	if par == null:
		return to_local(c.global_position) + HERO_FEET
	return to_local(par.get_global_transform() * (c.position + HERO_FEET))


func _win(f: float, a: float, b: float, fi: float, fo: float) -> float:
	return clampf(minf((f - a) / fi, (b - f) / fo), 0.0, 1.0)


## Tỉ lệ hologram theo khung: nhỏ (tia lửa) -> nở ra theo hoa sen -> nảy ở đỉnh -> thở nhẹ -> phình ra khi tan.
func _holo_scale(f: float) -> float:
	var m := HOLO_SCALE                              # tỉ lệ đầy đủ (px màn hình / px ảnh)
	var k: float
	if f < 9.0:
		k = lerpf(0.42, 0.55, f / 9.0)
	elif f < 15.0:
		k = lerpf(0.55, 0.88, _ease_out_back((f - 9.0) / 6.0))
	elif f < 21.0:
		k = lerpf(0.88, 1.0, (f - 15.0) / 6.0)
	elif f < 29.0:
		k = lerpf(1.0, 1.04, (f - 21.0) / 8.0)
	elif f < 61.0:
		k = 1.04 + 0.025 * sin((f - 29.0) / 32.0 * TAU * 2.0)
	else:
		k = lerpf(1.04, 1.25, clampf((f - 61.0) / 11.0, 0.0, 1.0))
	return m * k


func _update_holo(f: float, at: Vector2) -> void:
	var sc := _holo_scale(f)
	# hologram mờ dần suốt giai đoạn duy trì (khung 29..60 -> còn ~35%)
	var fade := 1.0 - 0.8 * clampf((f - 29.0) / 31.0, 0.0, 1.0)
	for k in KINDS:
		var w: Array = WINDOWS[k]
		var a := _win(f, w[0], w[1], w[2], w[3])
		if k == "Vong":
			a *= fade
		var s: Sprite2D = _holo[k]
		s.visible = a > 0.005
		if not s.visible:
			continue
		s.position = at
		s.scale = Vector2.ONE * sc * (1.3 if k == "Sao" else 1.0)
		s.rotation = 0.0
		s.modulate = Color(1, 1, 1, a)


func _update_ripples(f: float, feet: Vector2) -> void:
	var rings: Array = []
	for st in RIPPLE_START:
		var p := (f - float(st)) / RIPPLE_FRAMES
		if p < 0.0 or p > 1.0:
			continue
		var e := 1.0 - pow(1.0 - p, 2.2)
		rings.append([lerpf(36.0, RIPPLE_MAX_R, e), pow(1.0 - p, 1.4)])
	_ripples.center = feet + Vector2(0, -6)
	_ripples.rings = rings
	_ripples.queue_redraw()


func _pose_at(f: float) -> Array:
	var prev: Array = POSE[0]
	for i in range(1, POSE.size()):
		var nx: Array = POSE[i]
		if f <= float(nx[0]):
			var span := maxf(float(nx[0]) - float(prev[0]), 0.0001)
			var u := clampf((f - float(prev[0])) / span, 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			var out := []
			for j in range(1, 5):
				out.append(lerpf(float(prev[j]), float(nx[j]), u))
			return out
		prev = nx
	return [1.0, 1.0, 0.0, 1.0]


func _update_pose(f: float) -> void:
	var p := _pose_at(f)
	_caster.pivot_offset = HERO_FEET
	_caster.scale = Vector2(p[0], p[1])
	_caster.rotation = deg_to_rad(p[2])
	if _caster.get("run_speed") != null:
		_caster.set("run_speed", _base_run * float(p[3]))


func _restore_caster() -> void:
	if _caster != null and is_instance_valid(_caster):
		_caster.pivot_offset = _base_pivot
		_caster.scale = _base_scale
		_caster.rotation = _base_rot
		_caster.modulate = _base_mod
		if _caster.get("run_speed") != null:
			_caster.set("run_speed", _base_run)


## Hệ số hiện của pose 2D (0 = chỉ thấy hero 3D, 1 = hoàn toàn 2D): vào nhanh đầu skill, mờ trả về 3D ở POSE_FADE_OUT khung cuối.
func _pose_cover(f: float) -> float:
	var c: Array = POSE_CUTS[0]
	return minf(clampf(f / float(c[0]), 0.0, 1.0), clampf((_total - f) / POSE_FADE_OUT, 0.0, 1.0))


## Chỉ số pose 2D đang là "chủ" ở khung f (pose đã hiện đủ gần nhất).
func _pose_index(f: float) -> int:
	var idx := 0
	for i in POSE_CUTS.size():
		if f >= float((POSE_CUTS[i] as Array)[0]):
			idx = i
	return idx


## Squash & stretch của pose i: lò xo tắt dần quanh chân bắt đầu từ lúc pose bắt đầu mờ vào. Trả (scale_x, scale_y).
func _pose_squash(i: int, f: float) -> Vector2:
	var c: Array = POSE_CUTS[i]
	var d := f - (float(c[0]) - float(c[1]))
	if d < 0.0:
		return Vector2.ONE
	var s := float(c[2]) * exp(-POSE_SPRING.x * d) * cos(POSE_SPRING.y * d)
	return Vector2(1.0 - 0.7 * s, 1.0 + s)


## Tâm tablet (lệch so với chân, px ảnh) ở khung f: trượt mượt từ pose này sang pose kế khi pose kế hiện ra.
func _tablet_at(f: float) -> Vector2:
	var cur: Vector2 = POSE_TABLET[0]
	for i in range(1, POSE_CUTS.size()):
		var c: Array = POSE_CUTS[i]
		var u := clampf((f - (float(c[0]) - 2.0)) / 3.0, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		cur = cur.lerp(POSE_TABLET[i], u)
	return cur


## Vẽ pose 2D lên trên hero 3D: pose kế mờ vào phía trên pose hiện tại; pose cũ tắt khi pose kế đã hiện đủ.
func _update_pose_art(f: float, feet: Vector2) -> void:
	var cover := _pose_cover(f)
	_caster.modulate = Color(_base_mod.r, _base_mod.g, _base_mod.b, _base_mod.a * (1.0 - cover))
	var top := _pose_index(f)
	for i in _poses.size():
		var c: Array = POSE_CUTS[i]
		var a := clampf((f - (float(c[0]) - float(c[1]))) / maxf(float(c[1]), 0.001), 0.0, 1.0) * cover
		var sp := _poses[i]
		sp.visible = (i == top or i == top + 1) and a > 0.004
		if not sp.visible:
			continue
		sp.position = feet
		sp.scale = _pose_squash(i, f) * POSE_SCALE
		sp.modulate = Color(1, 1, 1, a)


## Smear khi giơ tay: 2 bóng của pose Dinh kéo dọc lên, vàng cộng sáng.
func _update_smear(f: float, feet: Vector2) -> void:
	var a := _win(f, SMEAR_RANGE.x, SMEAR_RANGE.y, 0.8, 3.0)
	for i in _ghosts.size():
		var g := _ghosts[i]
		g.visible = a > 0.01
		if not g.visible:
			continue
		var lift := (24.0 + 26.0 * i) * a
		g.position = feet + Vector2(0, -lift)
		g.scale = _pose_squash(2, f) * POSE_SCALE * Vector2(1.0, 1.0 + 0.04 * (i + 1))
		g.self_modulate = Color(1.0, 0.82, 0.4, (0.55 if i == 0 else 0.28) * a)


## Khung áp hiệu ứng: mỗi quái bị choáng nổ 1 ngôi sao + câu thoại hài.
func _update_burst(f: float) -> void:
	var fe := 21.0
	if f >= fe and not _burst_done:
		_burst_done = true
		_burst_pos.clear()
		if _enemy_feet.is_valid():
			var res: Variant = _enemy_feet.call()
			if res is Array:
				for gp in res:
					if _burst_pos.size() < MAX_STUN_MARKS:
						_burst_pos.append(to_local(gp))
	for i in MAX_STUN_MARKS:
		var s := _marks[i]
		var l := _mark_labels[i]
		var p := (f - fe) / 14.0
		if i >= _burst_pos.size() or p < 0.0 or p > 1.0:
			s.visible = false
			l.visible = false
			continue
		var at := _burst_pos[i] + Vector2(-14, -150)
		var e := 1.0 - pow(1.0 - clampf(p * 2.0, 0.0, 1.0), 3.0)
		s.visible = true
		s.position = at
		s.scale = Vector2.ONE * lerpf(0.05, 0.30, e)
		s.rotation = p * 1.2
		s.modulate = Color(1, 1, 1, 1.0 - p)
		_place_label(l, STUN_TEXTS[i % STUN_TEXTS.size()], 38, Color("fff2b0"), at + Vector2(0, -78 + STUN_TEXT_LIFT[i % STUN_TEXT_LIFT.size()]), f, fe + 1.0, 18.0)


func _update_texts(f: float, feet: Vector2, holo: Vector2) -> void:
	var team := feet
	if not _allies.is_empty():
		team = Vector2.ZERO
		for a in _allies:
			team += _feet_of(a as Control)
		team /= _allies.size()
	for i in TEXTS.size():
		var t: Array = TEXTS[i]
		var anchor := feet
		match String(t[5]):
			"holo":
				anchor = holo
			"team":
				anchor = team
		_place_label(_labels[i], String(t[0]), int(t[3]), t[4], anchor + (t[6] as Vector2), f, float(t[1]), float(t[2]))


## Chữ nảy lên ở khung start, trôi lên, mờ ở 40% cuối.
func _place_label(l: Label, txt: String, size: int, color: Color, pos: Vector2, f: float, start: float, dur: float) -> void:
	var p := (f - start) / dur
	if p < 0.0 or p > 1.0:
		l.visible = false
		return
	if l.text != txt:
		l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.size = Vector2(460, size * 1.4)
	l.pivot_offset = l.size * 0.5
	var pop := 1.0 + 0.18 * sin(clampf(p / 0.15, 0.0, 1.0) * PI) if p < 0.15 else 1.0
	l.scale = Vector2.ONE * pop * clampf(p / 0.08, 0.0, 1.0)
	pos.x = clampf(pos.x, l.size.x * 0.5, SCREEN_W - l.size.x * 0.5)      # không tràn mép khung chiến đấu
	l.position = pos - l.size * 0.5 + Vector2(0, -40.0 * p)
	l.modulate.a = 1.0 if p < 0.6 else 1.0 - (p - 0.6) / 0.4
	l.visible = true


# ---------------------------------------------------------------- khiên (sống lâu hơn hoạt cảnh)

func _update_shield(delta: float) -> void:
	var layers: Array = []
	_shield_hit = maxf(0.0, _shield_hit - delta * 4.0)
	if _shield_left > 0.0:
		_shield_clock += delta
		var e := _shield_total - _shield_left                    # giây kể từ lúc áp khiên
		var base_a := SHIELD_ALPHA * lerpf(0.7, 1.0, clampf(_shield_ratio, 0.0, 1.0))
		# nở ra có nảy trong lúc dựng vòm
		var pop := 1.0
		if e < 0.7:
			pop = lerpf(0.82, 1.0, _ease_out_back(clampf(e / 0.45, 0.0, 1.0)))
		for q in SHIELD_SEQ:
			var w := _win(e, q[1], q[2], q[3], q[4])
			if w > 0.0:
				layers.append([q[0], w * base_a * (0.9 if q[0] == "Vong" else 1.0), pop, 0.0])
		# duy trì: vòm thở nhẹ, thêm vòng sóng nền cứ ~1.3 s toả ra một lần
		var lap_in := clampf((e - SHIELD_LOOP_IN) / 0.18, 0.0, 1.0)
		var to_end := clampf((_shield_left - 0.12) / SHIELD_END_FADE, 0.0, 1.0)   # 1 -> 0 trong 0.5 s cuối
		var breathe := 0.90 + 0.10 * sin(_shield_clock * 3.1)
		var blink := 1.0
		if _shield_left < 1.2 and _shield_left > SHIELD_END_FADE:
			blink = 0.80 + 0.20 * sin(_shield_left * 20.0)         # sắp hết: nhấp nháy
		if lap_in > 0.0 and to_end > 0.0:
			layers.append(["Lap", lap_in * to_end * base_a * breathe * blink, pop * (1.0 + 0.012 * sin(_shield_clock * 3.1)), 0.0])
			var ph := fposmod(_shield_clock / 1.3, 1.0)
			layers.append(["Vong", lap_in * to_end * base_a * 0.8 * (1.0 - ph) * (1.0 - ph), 0.9 + 0.5 * ph, 0.0])
		if to_end < 1.0 and e > SHIELD_LOOP_IN:
			layers.append(["Tan", (1.0 - to_end) * base_a * clampf(_shield_left / 0.2, 0.0, 1.0) * 1.3, 1.0 + 0.04 * (1.0 - to_end), 0.0])
		if _shield_hit > 0.0:
			layers.append(["Lon", _shield_hit * 0.45, 1.0 + 0.05 * _shield_hit, 0.0])
	elif _shield_end > 0.0:
		_shield_end = maxf(0.0, _shield_end - delta)
		var u := 1.0 - _shield_end / SHIELD_BREAK_TIME             # 0..1
		layers.append(["Tan", (1.0 - u) * SHIELD_ALPHA * 1.5, 1.0 + 0.10 * u, -10.0 * u])
		layers.append(["No", (1.0 - u) * (1.0 - u) * SHIELD_ALPHA * 0.8, 1.0 + 0.18 * u, 0.0])
	if not layers.is_empty() and _shield_left > 0.0:
		_place_shield()
	elif not layers.is_empty():
		_shields.base = _shield_base
		_shields.width_scale = _shield_scale
	_shields.layers = layers.filter(func(l): return float(l[1]) > 0.004)
	_shields.queue_redraw()


## Đặt vòm giữa chân đội hình, rộng hơn khoảng cách 2 hero ngoài cùng.
func _place_shield() -> void:
	var xs: Array[float] = []
	var ys: Array[float] = []
	for a in _allies:
		if is_instance_valid(a):
			var p := _feet_of(a as Control)
			xs.append(p.x)
			ys.append(p.y)
	if xs.is_empty():
		return
	var lo: float = xs.min()
	var hi: float = xs.max()
	var fy := 0.0
	for y in ys:
		fy += y
	fy /= ys.size()
	_shield_base = Vector2((lo + hi) * 0.5, fy + SHIELD_FEET_DROP)
	_shield_scale = clampf((hi - lo + SHIELD_PAD) / SHIELD_DOME_W, 0.8, 1.7)
	_shields.base = _shield_base
	_shields.width_scale = _shield_scale


# ---------------------------------------------------------------- tiện ích

func _hide_all() -> void:
	for k in KINDS:
		(_holo[k] as Sprite2D).visible = false
	for g in _ghosts:
		g.visible = false
	for sp in _poses:
		sp.visible = false
	for s in _marks:
		s.visible = false
	for l in _mark_labels:
		l.visible = false
	for l in _labels:
		l.visible = false
	_ripples.rings = []
	_ripples.queue_redraw()


func _make_sprite(tex: Texture2D, mat: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.offset = Vector2(0, -(CORE_Y - TEX_SIZE * 0.5))       # lõi sen đúng gốc node
	s.material = mat
	s.visible = false
	add_child(s)
	return s


func _make_label() -> Label:
	var l := UIKit.label("", 40, UIKit.C_GOLD, 8, HORIZONTAL_ALIGNMENT_CENTER)
	l.visible = false
	add_child(l)
	return l


static func _ease_out_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


## Art 4 thầy trò có thể đang tạm tắt bằng .gdignore (xem assets/characters/TAT_TAM_THOI.md): khi đó bỏ qua, không load.
static func _art_ok(path: String) -> bool:
	var d := path.get_base_dir()
	while d.begins_with("res://assets/characters"):
		if FileAccess.file_exists(d.path_join(".gdignore")):
			return false
		d = d.get_base_dir()
	return ResourceLoader.exists(path)
