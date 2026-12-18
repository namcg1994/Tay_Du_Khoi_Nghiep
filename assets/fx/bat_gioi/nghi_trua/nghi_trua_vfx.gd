extends Node2D
## Hoạt cảnh kỹ năng "Nghỉ Trưa Nạp Năng Lượng" của Bát Giới.
##
## Toàn bộ là HÀM CỦA THỜI GIAN (khung = t * 30; 30 fps, 60 khung = 2.0 s, khớp core/skills/nghi_trua_skill.gd) nên chụp/kiểm được bằng seek(t):
##   khung  0..14  Rut  (Anticipation) rút đùi gà khổng lồ từ túi giấy, giơ trước mặt, mắt sáng long lanh, chảy dãi
##   khung 15..34  An   (Eat)          cắn một miếng to, má phồng, bụng phình; vụn thịt bắn ra mỗi miếng (khung 16/22/28), nhai nhún nhún
##   khung 35..44  No   (Satisfied)    vỗ bụng, ngửa đầu cười, ợ một làn khói nhỏ
##   khung 45..59  Chia (Share)        giơ đùi gà cao như nâng ly, xoè tay chia cho đồng đội; KHUNG 45 = ÁP BUFF (khớp effect_frame của logic):
##                                     vòng sáng dưới chân cả đội + mũi tên tăng công/thủ bay lên + chữ "NẠP NĂNG LƯỢNG!"
##
## Thêm 6 khung hiệu ứng phát sáng (cộng sáng) theo GLOW_WINDOWS: Mui/Xoay/Bung quanh chân Bát Giới (khung 0-47, khớp pose Rut/An/No),
## No (vụ nổ sao, khung 44-54), Vong (vòng bao cả đội, 46-58), Tan (vòng tan, 54-60) ở giữa đội.
##
## Buff công = hào quang lửa + chevron (common/buff_atk), buff thủ = quả cầu khiên tổ ong (common/buff_def) dưới chân/quanh từng đồng đội.
##
## 4 KEY POSE là tranh 2D do user vẽ (tools/build_nghitrua_pose_assets.py) đè lên hero 3D trong lúc tung skill; hết skill mờ trả về 3D.
## Squash & stretch là lò xo tắt dần quanh chân ở mỗi lần vào pose (+ nhún nhai riêng ở pose An). Đùi gà CHỈ có trong 4 pose này.
##
## Dùng:  var fx = preload(".../nghi_trua_vfx.tscn").instantiate(); main_ui.add_child(fx)
##        fx.play(main_ui.get_node("Hero_BatGioi"), [allies...])
## Node phải cùng không gian toạ độ với các Hero (con của MainUI) và vẽ sau chúng.

signal finished

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const GameConfig := preload("res://core/game_config.gd")
const BuffAtkAura := preload("res://assets/fx/common/buff_atk/buff_atk_aura.gd")
const BuffDefAura := preload("res://assets/fx/common/buff_def/buff_def_aura.gd")

## Hero (hero_runner.tscn): viewport 300x340, chân tại ~(161, 294) trong khung.
const HERO_FEET := Vector2(161, 294)
const POSE_TEX_PATH := "res://assets/characters/bat_gioi/nghi_trua/CHAR_BatGioi_NghiTrua_%s_v01.png"
const POSE_KINDS := ["Rut", "An", "No", "Chia"]
## Canvas pose 704x704, tâm hai bàn chân ở POSE_ANCHOR. POSE_SCALE = px màn hình / px ảnh.
const POSE_ANCHOR := Vector2(352, 660)
const POSE_SCALE := 0.42
## Vị trí đùi gà / miệng so với POSE_ANCHOR (px ảnh) — do tools/build_nghitrua_pose_assets.py in ra.
const POSE_DRUM := [Vector2(136, -458), Vector2(92, -394), Vector2(-164, -279), Vector2(179, -554)]
const POSE_MOUTH := [Vector2(16, -453), Vector2(67, -414), Vector2(126, -514), Vector2(-66, -454)]
## Mỗi pose: [khung hiện ĐỦ, số khung mờ vào, biên độ squash(-)/stretch(+) lúc vào pose]
const POSE_CUTS := [
	[2.0, 2.0, 0.07],       # 1 Rut: vươn lên rút đùi gà
	[15.0, 1.5, -0.10],     # 2 An: cắn miếng to, má phồng => bè ra
	[35.0, 1.5, 0.08],      # 3 No: ưỡn bụng ngửa đầu
	[45.0, 1.5, 0.14],      # 4 Chia: giơ cao đùi gà (khung 45 = áp buff)
]
const POSE_FADE_OUT := 3.0
const POSE_SPRING := Vector2(0.30, 0.80)
const CHEW := Vector2(17.0, 34.0)       # khoảng khung nhai nhún nhún
const CHEW_PERIOD := 3.0                # khung / nhịp nhai
const CHEW_AMP := 0.03
const BITES := [16.0, 22.0, 28.0]       # khung cắn: bắn vụn thịt
const CRUMBS_PER_BITE := 7
const CRUMB_FRAMES := 14.0
const EFFECT_FRAME := 45.0
const RUN_SLOW := 0.3

## 6 khung hiệu ứng phát sáng (nền đen -> khoá sáng, vẽ cộng sáng): tools/build_nghitrua_vfx_assets.py. Canvas 640x640.
## Mui/Xoay/Bung neo = tâm vòng đất (320,500) đặt ở CHÂN Bát Giới; No neo = lõi vụ nổ (320,320), Vong/Tan neo = tâm elip rỗng (320,320)
## đặt giữa cả đội. Mỗi khung: [neo ("feet"|"team"), tâm ảnh, khung bắt đầu, khung hết, số khung mờ vào, số khung mờ ra].
const GLOW_TEX_PATH := "res://assets/fx/bat_gioi/nghi_trua/FX_BatGioi_NghiTrua_%s_v01.png"
const GLOW_KINDS := ["Mui", "Xoay", "Bung", "No", "Vong", "Tan"]
const GLOW_TEX_SIZE := 640.0
const GLOW_ANCHORS := {"Mui": Vector2(320, 500), "Xoay": Vector2(320, 500), "Bung": Vector2(320, 500),
		"No": Vector2(320, 320), "Vong": Vector2(320, 320), "Tan": Vector2(320, 320)}
const GLOW_WINDOWS := {
	"Mui": ["feet", 0.0, 15.0, 2.0, 3.0],       # ngửi thấy mùi đùi gà: dấu "?" + khói + đùi gà nhỏ (pose Rut)
	"Xoay": ["feet", 10.0, 37.0, 3.0, 4.0],     # xoáy hương thơm, tim bay lên (pose An: ăn ngấu nghiến)
	"Bung": ["feet", 30.0, 47.0, 4.0, 4.0],     # quả cầu sáng bung ra (pose No: no căng bụng)
	"No": ["team", 44.0, 54.0, 1.5, 4.0],       # KHUNG 45: vụ nổ sao áp buff giữa đội
	"Vong": ["team", 46.0, 58.0, 2.0, 3.0],     # vòng sáng bao cả đội
	"Tan": ["team", 54.0, 60.0, 2.0, 3.0],      # vòng tan dần
}
## Độ đục tối đa từng khung (blend cộng chồng nhau dễ cháy trắng; khung đội phải nhường chỗ cho hào quang lửa từng người).
const GLOW_MAX_ALPHA := {"No": 0.45, "Vong": 0.22, "Tan": 0.22}
const GLOW_FEET_SCALE := 0.55          # px màn hình / px ảnh cho 3 khung dưới chân
const TEAM_PAD := 170.0                 # vòng đội rộng hơn khoảng cách giữa hai hero xa nhất bấy nhiêu px
const TEAM_RING_W := 471.0              # bề ngang elip Vong trong ảnh (px)
const TEAM_CENTER_UP := 120.0           # tâm vòng đội nằm trên chân hero bấy nhiêu px (ngang thân)

## Hào quang lửa + chevron BUFF CÔNG dưới chân từng đồng đội (buff_atk_aura.gd): bắt đầu ngay trước khung áp buff.
const AURA_START := 44.5
const AURA_FRAMES := 9.0

## Quả cầu khiên BUFF THỦ bao từng đồng đội (buff_def_aura.gd): lên sau lửa một nhịp, mờ hẳn trước khi hết skill.
const SHIELD_START := 48.0
const SHIELD_FRAMES := 10.0

const COL_CRUMB := [Color("b8651e"), Color("e0933a"), Color("ffcf6b")]
const COL_STAR := Color("fff2a8")

## Chữ tượng thanh: [nội dung, khung bắt đầu, số khung, cỡ chữ, màu, neo ("caster"|"team"), lệch].
## Dòng buff (%) được ghép từ cấu hình lúc _ready.
var _texts: Array = [
	["Giờ nghỉ trưa là thiêng liêng!", 1.0, 14.0, 32, Color("fffaf0"), "caster", Vector2(20, -285)],
	["NHAM NHAM!", 16.0, 18.0, 46, Color("ffd66b"), "caster", Vector2(30, -270)],
	["Ợ~~!", 36.0, 10.0, 54, Color("fff2b0"), "caster", Vector2(70, -290)],
	["NẠP NĂNG LƯỢNG!", 45.0, 15.0, 52, Color("fff2b0"), "team", Vector2(0, -255)],
]
const BUFF_TEXT_START := 47.0
const BUFF_TEXT_FRAMES := 13.0
const SCREEN_W := 941.0


## Lớp vẽ hình học: ngôi sao long lanh, vụn thịt, vòng sáng, mũi tên buff, giọt dãi. Danh sách lệnh do _update dựng lại mỗi khung.
class Marks extends Node2D:
	var cmds: Array = []        # ["star"|"crumb"|"ring"|"arrow"|"drop", ...]

	func _draw() -> void:
		for c in cmds:
			match String(c[0]):
				"star":       # [pos, bán kính, góc, màu]
					_star(c[1], c[2], c[3], c[4])
				"crumb":      # [pos, cỡ, góc, màu]
					draw_set_transform(c[1], c[3], Vector2.ONE)
					draw_rect(Rect2(-c[2] * 0.5, -c[2] * 0.35, c[2], c[2] * 0.7), c[4])
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				"ring":       # [tâm, bán kính, alpha]
					var pts := PackedVector2Array()
					for i in 41:
						var ang := TAU * i / 40.0
						pts.append(c[1] + Vector2(cos(ang) * c[2], sin(ang) * c[2] * 0.22))
					draw_polyline(pts, Color(1.0, 0.72, 0.22, c[3] * 0.5), 12.0 * c[3] + 3.0, true)
					draw_polyline(pts, Color(1.0, 0.95, 0.72, c[3]), 3.0, true)
				"arrow":      # [pos (đỉnh), cỡ, màu]
					var p: Vector2 = c[1]
					var s: float = c[2]
					var col: Color = c[3]
					var poly := PackedVector2Array([p, p + Vector2(-s, s * 1.1), p + Vector2(-s * 0.4, s * 1.1), p + Vector2(-s * 0.4, s * 2.0), p + Vector2(s * 0.4, s * 2.0), p + Vector2(s * 0.4, s * 1.1), p + Vector2(s, s * 1.1)])
					draw_colored_polygon(poly, col)
					draw_polyline(poly + PackedVector2Array([p]), Color(0.2, 0.08, 0.02, col.a), 2.0, true)
				"drop":       # [pos, bán kính, alpha]
					draw_circle(c[1], c[2], Color(0.78, 0.92, 1.0, c[3]))
					draw_circle(c[1] + Vector2(-c[2] * 0.3, -c[2] * 0.3), c[2] * 0.35, Color(1, 1, 1, c[3]))

	func _star(p: Vector2, r: float, rot: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 8:
			var rad := r if i % 2 == 0 else r * 0.28
			var a := rot + TAU * i / 8.0
			pts.append(p + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, col)


var _poses: Array[Sprite2D] = []
var _glow: Dictionary = {}              # tên khung -> Sprite2D (cộng sáng)
var _aura: Node2D                       # BuffAtkAura
var _shield: Node2D                     # BuffDefAura
var _marks: Marks
var _labels: Array[Label] = []
var _buff_labels: Array[Label] = []
var _buff_text := ""

var _caster: Control
var _allies: Array = []
var _playing := false
var _t := 0.0
var _fps := 30.0
var _total := 60.0
var _base_run := 0.9
var _base_pivot := Vector2.ZERO
var _base_scale := Vector2.ONE
var _base_rot := 0.0
var _base_mod := Color.WHITE


func _ready() -> void:
	z_index = 22
	var c: Dictionary = GameConfig.skills()["nghi_trua"]
	_fps = float(c["fps"])
	_total = float(c["total_frames"])
	_buff_text = "CÔNG +%d%%  •  THỦ +%d%%" % [roundi(float(c["atk_buff"]) * 100.0), roundi(float(c["def_buff"]) * 100.0)]
	for k in POSE_KINDS:
		var ps := Sprite2D.new()
		ps.texture = load(POSE_TEX_PATH % k) as Texture2D if _art_ok(POSE_TEX_PATH % k) else null
		ps.centered = false
		ps.offset = -POSE_ANCHOR
		ps.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ps.visible = false
		add_child(ps)
		_poses.append(ps)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for k in GLOW_KINDS:
		var gs := Sprite2D.new()
		gs.texture = load(GLOW_TEX_PATH % k) as Texture2D
		gs.offset = Vector2(GLOW_TEX_SIZE * 0.5, GLOW_TEX_SIZE * 0.5) - (GLOW_ANCHORS[k] as Vector2)   # neo ảnh đúng gốc node
		gs.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		gs.material = add
		gs.visible = false
		add_child(gs)
		_glow[k] = gs
	_aura = BuffAtkAura.new()
	add_child(_aura)
	_shield = BuffDefAura.new()
	add_child(_shield)
	_marks = Marks.new()
	add_child(_marks)
	for t in _texts:
		_labels.append(_make_label())
	_buff_labels.append(_make_label())
	_hide_all()
	set_process(true)


## caster: Hero_BatGioi. allies: các Hero nhận buff (kể cả caster).
func play(caster: Control, allies: Array = []) -> void:
	stop()
	_caster = caster
	_allies = allies
	_base_run = float(caster.get("run_speed")) if caster.get("run_speed") != null else 0.9
	_base_pivot = caster.pivot_offset
	_base_scale = caster.scale
	_base_rot = caster.rotation
	_base_mod = caster.modulate
	caster.pivot_offset = HERO_FEET
	if caster.get("run_speed") != null:
		caster.set("run_speed", _base_run * RUN_SLOW)
	_t = 0.0
	_playing = true
	_update()


## Nhảy tới thời điểm t giây (cho công cụ chụp khung). Đóng băng ở khung đó.
func seek(t: float, caster: Control = null, allies: Array = []) -> void:
	if not _playing or (caster != null and caster != _caster):
		if caster != null:
			play(caster, allies)
	_playing = true
	_t = t
	_update()
	_playing = false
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


func _process(delta: float) -> void:
	if _playing:
		_t += delta
		if _t >= _total / _fps:
			_finish()
		else:
			_update()


func _finish() -> void:
	_restore_caster()
	_playing = false
	_hide_all()
	finished.emit()


func _restore_caster() -> void:
	if _caster != null and is_instance_valid(_caster):
		_caster.pivot_offset = _base_pivot
		_caster.scale = _base_scale
		_caster.rotation = _base_rot
		_caster.modulate = _base_mod
		if _caster.get("run_speed") != null:
			_caster.set("run_speed", _base_run)


# ---------------------------------------------------------------- vẽ theo khung

func _update() -> void:
	var f := _t * _fps
	var feet := _feet_of(_caster)
	var cmds: Array = []
	_update_pose_art(f, feet)
	_update_glow(f, feet)
	_update_aura(f, feet)
	_add_sparkles(f, feet, cmds)
	_add_drool(f, feet, cmds)
	_add_crumbs(f, feet, cmds)
	_marks.cmds = cmds
	_marks.queue_redraw()
	_update_texts(f, feet)


## Chân hero theo vị trí bố cục (không tính co giãn/nghiêng quanh pivot, nếu không chân trôi theo squash).
func _feet_of(c: Control) -> Vector2:
	var par := c.get_parent() as CanvasItem
	if par == null:
		return to_local(c.global_position) + HERO_FEET
	return to_local(par.get_global_transform() * (c.position + HERO_FEET))


func _win(f: float, a: float, b: float, fi: float, fo: float) -> float:
	return clampf(minf((f - a) / fi, (b - f) / fo), 0.0, 1.0)


## Hệ số hiện của pose 2D (0 = chỉ thấy hero 3D, 1 = hoàn toàn 2D).
func _pose_cover(f: float) -> float:
	var c: Array = POSE_CUTS[0]
	return minf(clampf(f / float(c[0]), 0.0, 1.0), clampf((_total - f) / POSE_FADE_OUT, 0.0, 1.0))


## Pose "chủ" ở khung f (pose đã hiện đủ gần nhất).
func pose_index(f: float) -> int:
	var idx := 0
	for i in POSE_CUTS.size():
		if f >= float((POSE_CUTS[i] as Array)[0]):
			idx = i
	return idx


## Squash & stretch của pose i: lò xo tắt dần quanh chân từ lúc pose bắt đầu mờ vào. Pose An có thêm nhịp nhai. Trả (scale_x, scale_y).
func _pose_squash(i: int, f: float) -> Vector2:
	var c: Array = POSE_CUTS[i]
	var d := f - (float(c[0]) - float(c[1]))
	var out := Vector2.ONE
	if d >= 0.0:
		var s := float(c[2]) * exp(-POSE_SPRING.x * d) * cos(POSE_SPRING.y * d)
		out = Vector2(1.0 - 0.7 * s, 1.0 + s)
	if i == 1 and f > CHEW.x and f < CHEW.y:
		var env := clampf(minf(f - CHEW.x, CHEW.y - f) / 2.0, 0.0, 1.0)
		var ch := CHEW_AMP * env * sin((f - CHEW.x) / CHEW_PERIOD * TAU)
		out *= Vector2(1.0 + ch, 1.0 - ch * 0.8)
	return out


## Pose kế mờ vào phía trên pose hiện tại; pose cũ tắt khi pose kế đã hiện đủ.
func _update_pose_art(f: float, feet: Vector2) -> void:
	var cover := _pose_cover(f)
	_caster.modulate = Color(_base_mod.r, _base_mod.g, _base_mod.b, _base_mod.a * (1.0 - cover))
	var top := pose_index(f)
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


## Điểm (toạ độ node) của vật trong pose i ở khung f, theo squash hiện tại.
func _point_of(arr: Array, i: int, f: float, feet: Vector2) -> Vector2:
	var sq := _pose_squash(i, f)
	var p: Vector2 = arr[i]
	return feet + Vector2(p.x * sq.x, p.y * sq.y) * POSE_SCALE


func _add_sparkles(f: float, feet: Vector2, cmds: Array) -> void:
	# mắt sáng + đùi gà lấp lánh: pose Rut (khung 3..14) và pose Chia (khung 46..58)
	var spans := [[3.0, 14.5, 0], [46.0, 58.0, 3]]
	for s in spans:
		var a := _win(f, s[0], s[1], 1.5, 2.5)
		if a <= 0.0:
			continue
		var centre := _point_of(POSE_DRUM, int(s[2]), f, feet)
		for k in 3:
			var ph := fposmod(f / 6.0 + float(k) / 3.0, 1.0)
			var ang := TAU * (float(k) / 3.0) + 0.7
			var at := centre + Vector2(cos(ang), sin(ang) * 0.8) * (34.0 + 10.0 * k)
			var r := 15.0 * sin(ph * PI) * a
			if r > 0.5:
				cmds.append(["star", at, r, ph * 1.6, COL_STAR])


## Dãi nhỏ chảy ở khoé miệng pose Rut (khung 5..14).
func _add_drool(f: float, feet: Vector2, cmds: Array) -> void:
	var a := _win(f, 5.0, 15.0, 2.0, 1.0)
	if a <= 0.0:
		return
	var m := _point_of(POSE_MOUTH, 0, f, feet)
	var p := fposmod((f - 5.0) / 6.0, 1.0)
	cmds.append(["drop", m + Vector2(10, 8 + 26.0 * p * p), lerpf(4.0, 2.5, p), a * (1.0 - p * 0.6)])


## Vụn thịt bắn ra ở mỗi miếng cắn: hàm của tuổi (khung) => không cần trạng thái.
func _add_crumbs(f: float, feet: Vector2, cmds: Array) -> void:
	for b in BITES.size():
		var age := f - float(BITES[b])
		if age < 0.0 or age > CRUMB_FRAMES:
			continue
		var mouth := _point_of(POSE_MOUTH, 1, float(BITES[b]), feet)
		for i in CRUMBS_PER_BITE:
			var sd := float(b * 13 + i * 7)
			var ang := -PI * 0.5 + (float(i) - float(CRUMBS_PER_BITE - 1) * 0.5) * 0.42 + sin(sd) * 0.25
			var spd := 3.2 + fposmod(sd * 1.7, 2.6)
			var pos := mouth + Vector2(cos(ang), sin(ang)) * spd * age + Vector2(0, 0.32 * age * age)
			var life := 1.0 - age / CRUMB_FRAMES
			var col: Color = COL_CRUMB[i % COL_CRUMB.size()]
			col.a = clampf(life * 2.0, 0.0, 1.0)
			cmds.append(["crumb", pos, 6.0 + fposmod(sd, 4.0), age * 0.5 + sd, col])


## Tâm và bề ngang (theo chân) của cả đội: [tâm chân, bề ngang]. Không có đồng đội => chỉ caster.
func _team_info(feet: Vector2) -> Array:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var n := 0
	for a in _allies:
		if not is_instance_valid(a):
			continue
		var fe := _feet_of(a as Control)
		lo = Vector2(minf(lo.x, fe.x), minf(lo.y, fe.y))
		hi = Vector2(maxf(hi.x, fe.x), maxf(hi.y, fe.y))
		n += 1
	if n == 0:
		return [feet, 0.0]
	return [(lo + hi) * 0.5, hi.x - lo.x]


## 6 khung phát sáng: Mui/Xoay/Bung quanh chân Bát Giới theo 3 pose rút/ăn/no; No/Vong/Tan ở giữa đội từ khung áp buff.
func _update_glow(f: float, feet: Vector2) -> void:
	var team := _team_info(feet)
	var team_at: Vector2 = (team[0] as Vector2) + Vector2(0, -TEAM_CENTER_UP)
	var team_s := clampf((float(team[1]) + TEAM_PAD) / TEAM_RING_W, 0.7, 2.0)
	for k in GLOW_KINDS:
		var w: Array = GLOW_WINDOWS[k]
		var a := _win(f, float(w[1]), float(w[2]), float(w[3]), float(w[4]))
		var s: Sprite2D = _glow[k]
		s.visible = a > 0.005
		if not s.visible:
			continue
		var p := clampf((f - float(w[1])) / (float(w[2]) - float(w[1])), 0.0, 1.0)
		var sc := Vector2.ONE
		match String(k):
			"Mui", "Xoay":
				sc = Vector2.ONE * GLOW_FEET_SCALE * lerpf(0.95, 1.05, p)
			"Bung":
				sc = Vector2.ONE * GLOW_FEET_SCALE * lerpf(0.85, 1.15, p)
			"No":       # nổ bung nhanh rồi chậm lại
				sc = Vector2.ONE * team_s * 0.8 * lerpf(0.55, 1.0, 1.0 - pow(1.0 - p, 2.5))
			"Vong":
				sc = Vector2(team_s * lerpf(0.92, 1.04, p), minf(team_s, 1.15) * lerpf(0.92, 1.04, p))
			"Tan":      # tan ra: nở thêm
				sc = Vector2(team_s * lerpf(1.04, 1.18, p), minf(team_s, 1.15) * lerpf(1.04, 1.18, p))
		s.position = feet if String(w[0]) == "feet" else team_at
		s.scale = sc
		s.modulate = Color(1, 1, 1, a * float(GLOW_MAX_ALPHA.get(k, 1.0)))


## Hào quang buff công (lửa + chevron) và quả cầu khiên buff thủ ở chân từng đồng đội; không có đồng đội => chỉ caster.
func _update_aura(f: float, feet: Vector2) -> void:
	var feets: Array = []
	for a in _allies:
		if is_instance_valid(a):
			feets.append(_feet_of(a as Control))
	if feets.is_empty():
		feets.append(feet)
	(_aura as Object).call("update_aura", f, AURA_START, AURA_FRAMES, feets)
	(_shield as Object).call("update_aura", f, SHIELD_START, SHIELD_FRAMES, feets)


func _update_texts(f: float, feet: Vector2) -> void:
	var team := feet
	if not _allies.is_empty():
		team = Vector2.ZERO
		for a in _allies:
			team += _feet_of(a as Control)
		team /= _allies.size()
	for i in _texts.size():
		var t: Array = _texts[i]
		var anchor := team if String(t[5]) == "team" else feet
		_place_label(_labels[i], String(t[0]), int(t[3]), t[4], anchor + (t[6] as Vector2), f, float(t[1]), float(t[2]))
	_place_label(_buff_labels[0], _buff_text, 34, Color("ffe08a"), team + Vector2(0, -180), f, BUFF_TEXT_START, BUFF_TEXT_FRAMES)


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
	pos.x = clampf(pos.x, l.size.x * 0.5, SCREEN_W - l.size.x * 0.5)
	l.position = pos - l.size * 0.5 + Vector2(0, -40.0 * p)
	l.modulate.a = 1.0 if p < 0.6 else 1.0 - (p - 0.6) / 0.4
	l.visible = true


# ---------------------------------------------------------------- tiện ích

func _hide_all() -> void:
	for sp in _poses:
		sp.visible = false
	for k in _glow:
		(_glow[k] as Sprite2D).visible = false
	if _aura != null:
		(_aura as Object).call("hide_all")
	if _shield != null:
		(_shield as Object).call("hide_all")
	for l in _labels:
		l.visible = false
	for l in _buff_labels:
		l.visible = false
	if _marks != null:
		_marks.cmds = []
		_marks.queue_redraw()


func _make_label() -> Label:
	var l := UIKit.label("", 40, UIKit.C_GOLD, 8, HORIZONTAL_ALIGNMENT_CENTER)
	l.visible = false
	add_child(l)
	return l


## Art 4 thầy trò có thể đang tạm tắt bằng .gdignore (xem assets/characters/TAT_TAM_THOI.md): khi đó bỏ qua, không load.
static func _art_ok(path: String) -> bool:
	var d := path.get_base_dir()
	while d.begins_with("res://assets/characters"):
		if FileAccess.file_exists(d.path_join(".gdignore")):
			return false
		d = d.get_base_dir()
	return ResourceLoader.exists(path)
