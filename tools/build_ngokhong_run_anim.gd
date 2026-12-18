## Sinh animation cho rig Mixamo của Ngộ Không bằng toán FK + IK (không cần Blender/Mixamo):
##   - "Run_Slow": CHẠY BỘ NHẸ (jog) lặp vô hạn: có pha bay, gối co cao, thân chúi, tay phải NẮM GẬY (IK + cuộn ngón tay)
##   - "Pose_Front": tư thế đứng, tay phải cầm gậy thẳng đứng (dùng để render ảnh mặt trước)
## Mọi góc FK là phép xoay TUYỆT ĐỐI trong không gian skeleton
## (X = hướng nhìn, Y = lên, Z = trục ngang; góc dương quanh +Z = đầu mút chi vung RA TRƯỚC).
## Dùng: godot --headless --path . --script tools/build_ngokhong_run_anim.gd
## Đầu ra: res://assets/characters/ngo_khong/ANIM_NgoKhong_RunSlow_v01.res
##         res://assets/characters/ngo_khong/ANIM_NgoKhong_PoseFront_v01.res
## Chạy TRƯỚC build_ngokhong_scene.gd (scene đó nhúng các animation này vào AnimationPlayer).
extends SceneTree

const Grip = preload("res://tools/ngokhong_grip.gd")
const Staff = preload("res://tools/ngokhong_staff.gd")

const MODEL := "res://assets/characters/ngo_khong/CHAR_NgoKhong_Model_v01.glb"
const OUT := "res://assets/characters/ngo_khong/ANIM_NgoKhong_RunSlow_v01.res"
const OUT_FRONT := "res://assets/characters/ngo_khong/ANIM_NgoKhong_PoseFront_v01.res"
const ANIM_NAME := "Run_Slow"
const FRONT_NAME := "Pose_Front"

# Hai biến thể đòn đánh chỉ khác pha chân (0 và nửa chu kỳ): hero_runner.gd chọn biến thể gần pha chạy hiện tại để hoà trộn không bắt chéo chân.
const ATTACK_VARIANTS := [
	{"name": "Attack_Swing", "out": "res://assets/characters/ngo_khong/ANIM_NgoKhong_AttackSwing_v01.res", "phi0": 0.0},
	{"name": "Attack_Swing_B", "out": "res://assets/characters/ngo_khong/ANIM_NgoKhong_AttackSwingB_v01.res", "phi0": PI},
]
const ATTACK_LENGTH := 0.48   # giây cho một đòn (speed_scale = 1)
const ATTACK_KEYS := 32
const ATTACK_HIT_T := 0.25    # giây kể từ đầu đòn tới khoảnh khắc gậy trúng (đưa sang hero_runner.gd để khớp sát thương)
const ATTACK_POSES := [
	{"t": 0.00, "tilt": 60.0, "roll": 0.0, "off": Vector3(0.10, -0.05, 0.14), "lean": 0.0, "twist": 0.0, "ease": 0},
	{"t": 0.13, "tilt": 66.0, "roll": 34.0, "off": Vector3(0.14, 0.0, 0.22), "lean": -10.0, "twist": -24.0, "ease": 0},
	{"t": 0.25, "tilt": -64.0, "roll": 8.0, "off": Vector3(0.05, 0.0, 0.16), "lean": 10.0, "twist": 16.0, "ease": 1},
	{"t": 0.33, "tilt": -78.0, "roll": 4.0, "off": Vector3(0.05, -0.02, 0.16), "lean": 11.0, "twist": 18.0, "ease": 2},
	{"t": 0.40, "tilt": 15.0, "roll": 42.0, "off": Vector3(0.12, 0.0, 0.25), "lean": 6.0, "twist": 8.0, "ease": 0},
	{"t": 0.48, "tilt": 60.0, "roll": 0.0, "off": Vector3(0.10, -0.05, 0.14), "lean": 0.0, "twist": 0.0, "ease": 0},
]
const LENGTH := 0.7        # giây cho 1 chu kỳ (2 bước) ở speed_scale = 1 (~170 bước/phút); chạy chậm = hạ speed_scale
const KEYS := 28           # số key / chu kỳ (key cuối trùng key đầu để lặp liền mạch)
const ADDUCT := 18.0       # khép tay vào thân (rest là A-pose ~32° so với phương thẳng đứng)
const THIGH_SWING := 38.0  # biên độ vung đùi (độ)
const THIGH_MID := 8.0     # đùi trung bình hơi đưa về trước
const KNEE_MIN := 28.0     # gối co tối thiểu khi chống đất
const KNEE_PEAK := 108.0   # gối co tối đa khi đạp gót lên (pha vung)
const ARM_SWING := 38.0    # biên độ vung tay trái
const ELBOW := 88.0        # khuỷu tay trái gập ~90° khi chạy
const FLIGHT := 0.034      # độ nâng hông thêm ở pha bay (m)
const FLIGHT_PHASE := 0.35 # pha bay đến SỚM hơn lúc hai chân dạng tối đa (rad)
const FLIGHT_WIDTH := 0.5  # bump>0 khi cos > ngưỡng này (0.5 => ~1/3 chu kỳ là pha bay)
const PUMP_X := 0.012      # tay phải (giữ gậy vác vai) đưa trước/sau (m), chỉ nhún nhẹ
const PUMP_Y := 0.015      # tay phải nhấp lên/xuống (m)

const LEAN := {"Hips": 6.0, "Spine": 9.0, "Spine1": 12.0, "Spine2": 14.0}   # nghiêng người về trước
const TWIST := {"Hips": -8.0, "Spine": -3.0, "Spine1": 4.0, "Spine2": 9.0}  # xoay thân (vai ngược hông)
const GROUND_BONES := ["LeftFoot", "LeftToeBase", "RightFoot", "RightToeBase"]

# Tay phải cầm gậy: điểm nắm cách vai (không gian skeleton: x trước, y lên, z phải), khuỷu hướng xuống/sau/ra ngoài.
const POLE_OFFSET := Vector3(0.12, -0.14, 0.09)
const ELBOW_HINT := Vector3(-0.3, -1.0, 0.5)

# VÁC GẬY TRÊN VAI PHẢI khi chạy: tay nắm phía trước vai, thân gậy gác lên vai, đầu dài chếch lên sau lưng,
# đầu ngắn (đáy) chúc xuống trước ngực. Trục gậy nằm trong mặt phẳng dọc thân.
const CARRY_TILT_DEG := 60.0    # gậy ngả ra SAU so với phương thẳng đứng (độ); 60 => đầu dài chếch ~30° so với ngang
const CARRY_WOBBLE_DEG := 2.5   # gậy lắc nhẹ theo nhịp bước (độ)
const CARRY_OFFSET := Vector3(0.10, -0.05, 0.14)   # điểm nắm so với vai phải (x trước, y lên, z phải)
const CARRY_ELBOW_HINT := Vector3(-0.2, -1.0, 0.7)  # khuỷu chếch xuống/ra ngoài, không chui vào thân
const STAFF_RUN_LEN := 0.95     # chiều dài gậy trong scene chạy
const RUN_GRIP_BELOW := 0.27    # khoảng từ đáy gậy tới tay (khớp build_ngokhong_scene.gd)
const STAFF_R := 0.0173         # bán kính thân gậy (m)
# Đầu xấp xỉ ellipsoid (đo từ lưới: đỉnh có trọng số Head > 0.5): tâm lệch so với xương Head (không gian rest), 3 bán kính (x, y, z)
const HEAD_CENTER_OFF := Vector3(-0.025, 0.134, 0.019)
const HEAD_RADII := Vector3(0.166, 0.194, 0.23)

var sk: Skeleton3D
var n := 0
var rest_rot: Array = []   # quaternion rest cục bộ
var rest_pos: Array = []   # vị trí rest cục bộ
var g_rest: Array = []     # quaternion rest toàn cục (không gian skeleton)
var grip: Dictionary


func _rz(d: float) -> Quaternion:
	return Quaternion(Vector3(0, 0, 1), deg_to_rad(d))


func _ry(d: float) -> Quaternion:
	return Quaternion(Vector3(0, 1, 0), deg_to_rad(d))


func _rx(d: float) -> Quaternion:
	return Quaternion(Vector3(1, 0, 0), deg_to_rad(d))


## Phép xoay tuyệt đối (không gian skeleton) cho từng bone tại pha phi (0..2π), KHÔNG gồm tay phải (IK lo).
func _targets(phi: float) -> Dictionary:
	var s := sin(phi)
	var yaw_h := -6.0 * s
	var t := {}
	for nm in LEAN:
		t[nm] = _rz(-float(LEAN[nm])) * _ry(float(TWIST[nm]) * s)
	t["Neck"] = _rz(-6.0)
	t["Head"] = _rz(-2.0 + 1.5 * cos(2.0 * phi))

	for side in ["Left", "Right"]:
		var left: bool = side == "Left"
		var ph := phi if left else phi + PI                 # chân phải lệch pha nửa chu kỳ
		var th := THIGH_MID + THIGH_SWING * sin(ph)         # đùi vung trước (+)
		var flex := KNEE_MIN + (KNEE_PEAK - KNEE_MIN) * pow((1.0 + cos(ph + 0.25)) * 0.5, 2.2)  # gối co nhiều nhất lúc đạp gót lên, sát hông
		var fp := -8.75 + 15.0 * sin(ph) - 12.5 * cos(ph) - 3.75 * cos(2.0 * ph)  # bàn chân: tiếp đất mũi hơi ngẩng, đẩy đất mũi chúi
		var yaw := _ry(yaw_h)
		t[side + "UpLeg"] = _rz(th) * yaw
		t[side + "Leg"] = _rz(th - flex) * yaw
		t[side + "Foot"] = _rz(fp) * yaw
		if not left:
			continue          # tay phải: cầm gậy, giải bằng IK

		# Tay trái vung ngược chân cùng bên.
		var pa := ph + PI
		var sw := ARM_SWING * sin(pa)
		t["LeftArm"] = _rz(sw) * _rx(-ADDUCT)
		t["LeftForeArm"] = _rz(sw + ELBOW + 10.0 * sin(pa)) * _rx(-ADDUCT)
	return t


## FK từ trên xuống. R: {bone_idx: Quaternion xoay tuyệt đối}. Trả [global_rot, pos, local_rot].
func _solve(R: Dictionary) -> Array:
	var gp: Array = []
	var pos: Array = []
	var loc: Array = []
	gp.resize(n)
	pos.resize(n)
	loc.resize(n)
	for i in n:
		var p := sk.get_bone_parent(i)
		var pg := Quaternion.IDENTITY
		if p >= 0:
			pg = gp[p]
		if R.has(i):
			gp[i] = (R[i] as Quaternion) * (g_rest[i] as Quaternion)
			loc[i] = pg.inverse() * (gp[i] as Quaternion)
		else:
			loc[i] = rest_rot[i]
			gp[i] = pg * (rest_rot[i] as Quaternion)
		if p < 0:
			pos[i] = rest_pos[i]
		else:
			pos[i] = (pos[p] as Vector3) + pg * (rest_pos[i] as Vector3)
	return [gp, pos, loc]


func _lowest(pos: Array, ids: Array) -> float:
	var m := INF
	for i in ids:
		m = minf(m, (pos[i] as Vector3).y)
	return m


func _bi(nm: String) -> int:
	return sk.find_bone("mixamorig_" + nm)


## Thêm nghiệm IK tay phải (tên không tiền tố -> quaternion) vào dict tg (tên -> quaternion).
## Trả info để kiểm tra.
func _add_right_arm(tg: Dictionary, a_t: Vector3, f_t: Vector3, offset: Vector3, hint: Vector3 = ELBOW_HINT) -> Dictionary:
	var R := {}
	for nm in tg:
		R[_bi(nm)] = tg[nm]
	var sol: Array = _solve(R)
	var S: Vector3 = (sol[1] as Array)[_bi("RightArm")]
	var ik := Grip.solve_right_arm(sk, grip, S, S + offset, a_t, f_t, hint)
	for nm in ik:
		if nm != "_info":
			tg[nm] = ik[nm]
	var info: Dictionary = ik["_info"]
	info["S"] = S
	info["pole_target"] = S + offset
	return info


## Kiểm tra sau FK cuối: sai lệch điểm nắm, trục gậy, và khoảng cách các khớp ngón tới trục gậy.
func _check(sol: Array, label: String, info: Dictionary) -> Dictionary:
	var gp: Array = sol[0]
	var pos: Array = sol[1]
	var hand := _bi("RightHand")
	var rh: Quaternion = (gp[hand] as Quaternion) * (g_rest[hand] as Quaternion).inverse()
	var hand_rest := (sk.get_bone_global_rest(hand) as Transform3D).origin
	var pole_p: Vector3 = (pos[hand] as Vector3) + rh * ((grip["pole_origin"] as Vector3) - hand_rest)
	var axis: Vector3 = rh * (grip["a"] as Vector3)
	var rc: float = grip["rc"]
	var worst := 0.0
	var worst_nm := ""
	for fg in ["Index", "Middle", "Pinky"]:
		for j in [2, 3]:
			var b := _bi("RightHand%s%d" % [fg, j])
			var d: Vector3 = (pos[b] as Vector3) - pole_p
			var e := absf((d - axis * d.dot(axis)).length() - rc)
			if e > worst:
				worst = e
				worst_nm = "%s%d" % [fg, j]
	var tw := 0.0
	for j in [2, 3]:
		var b2 := _bi("RightHandThumb%d" % j)
		var d2: Vector3 = (pos[b2] as Vector3) - pole_p
		tw = maxf(tw, absf((d2 - axis * d2.dot(axis)).length() - rc))
	print("[%s] điểm nắm lệch mục tiêu %.2f mm | ngón dài sai bán kính max %.1f mm (%s) | ngón cái %.1f mm | với tới %.0f%%" % [
		label, (pole_p - (info["pole_target"] as Vector3)).length() * 1000.0, worst * 1000.0, worst_nm, tw * 1000.0, float(info["reach"]) * 100.0])
	return {"pole": pole_p, "axis": axis}


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "Root"
	get_root().add_child(root)
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.name = "Model"
	root.add_child(model)
	sk = model.find_child("Skeleton3D", true, false)
	var sk_path := String(root.get_path_to(sk))
	n = sk.get_bone_count()
	for i in n:
		assert(sk.get_bone_parent(i) < i, "bone cha phải đứng trước bone con")
		var r := sk.get_bone_rest(i)
		rest_rot.append(r.basis.orthonormalized().get_rotation_quaternion())
		rest_pos.append(r.origin)
		g_rest.append(sk.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion())

	grip = Grip.compute(sk, Staff.SHAFT_R_M)
	print("== Nắm gậy ==")
	for l in grip["report"]:
		print("  ", l)

	_build_run(sk_path)
	_build_front(sk_path)
	for v in ATTACK_VARIANTS:
		_build_attack(sk_path, v["name"], v["out"], v["phi0"])
	quit()


func _build_run(sk_path: String) -> void:
	var hips := _bi("Hips")
	var ground: Array = []
	for nm in GROUND_BONES:
		ground.append(_bi(nm))
	var rest_sol: Array = _solve({})
	var rest_low := _lowest(rest_sol[1], ground)

	var names: Array = []
	var q_keys := {}          # tên -> [Quaternion...]
	var hip_keys: Array = []
	var hy_min := INF
	var hy_max := -INF
	var x_min := INF
	var x_max := -INF
	var clear_max := 0.0
	var lf := _bi("LeftFoot")
	var stf_low := INF        # điểm thấp nhất của đáy gậy so với mặt đất (m)
	var stf_high := -INF      # điểm cao nhất của đỉnh gậy so với mặt đất
	var reach_min := INF
	var clr_l: Array = []
	var clr_r: Array = []
	var fx_l: Array = []
	var fx_r: Array = []
	var flight_n := 0
	var near_min := {}        # tên bộ phận -> khoảng cách nhỏ nhất từ thân gậy tới tâm xương (m)
	var head_e := INF         # < 1 nghĩa là gậy xuyên đầu (ellipsoid chuẩn hoá)
	var wrist_max := -INF     # gập cổ tay (độ, so với rest)
	var wrist_min := INF
	var wrist_rest := rad_to_deg(
		((_p_rest("RightHand") - _p_rest("RightForeArm")).normalized()).angle_to(grip["f"] as Vector3))

	for k in KEYS + 1:
		var phi := TAU * float(k) / float(KEYS)   # k = KEYS -> phi = 2π: trùng key 0 để lặp liền
		var tg := _targets(phi)
		# gậy ngả ra sau (góc dương quanh +Z với vật hướng lên = đỉnh gậy đổ về SAU), lắc nhẹ theo nhịp bước
		var tilt := CARRY_TILT_DEG + CARRY_WOBBLE_DEG * sin(phi + 0.8)
		var a_t := _rz(tilt) * Vector3.UP
		var f_t := _rz(tilt) * Vector3.RIGHT
		# tay phải nhún nhẹ theo nhịp bước
		var off := CARRY_OFFSET + Vector3(PUMP_X * sin(phi), PUMP_Y * cos(2.0 * phi + 0.6), 0.0)
		var info := _add_right_arm(tg, a_t, f_t, off, CARRY_ELBOW_HINT)
		reach_min = minf(reach_min, float(info["reach"]))
		var R := {}
		for nm in tg:
			R[_bi(nm)] = tg[nm]
		var sol := _solve(R)
		var pos: Array = sol[1]
		var loc: Array = sol[2]
		# Khoá đất: điểm thấp nhất của hai bàn chân luôn chạm mặt đất rest => hông tự nhún đúng.
		var hy := rest_low - _lowest(pos, ground)
		var fb := maxf(0.0, cos(2.0 * (phi - (PI * 0.5 - FLIGHT_PHASE))) - FLIGHT_WIDTH) / (1.0 - FLIGHT_WIDTH)
		hy += FLIGHT * fb
		hip_keys.append((rest_pos[hips] as Vector3) + Vector3(0, hy, 0))
		hy_min = minf(hy_min, hy)
		hy_max = maxf(hy_max, hy)
		var fx := (pos[lf] as Vector3).x - (pos[hips] as Vector3).x
		x_min = minf(x_min, fx)
		x_max = maxf(x_max, fx)
		var l_low := _lowest(pos, [ground[0], ground[1]])
		var r_low := _lowest(pos, [ground[2], ground[3]])
		clear_max = maxf(clear_max, absf(l_low - r_low))
		if k < KEYS:
			var cl := l_low + hy - rest_low      # độ cao thật của chân so với mặt đất
			var cr := r_low + hy - rest_low
			clr_l.append(cl)
			clr_r.append(cr)
			if cl > 0.006 and cr > 0.006:
				flight_n += 1
			# x của mắt cá so với hông (m): khi chân chạm đất nó lùi dần => vận tốc mặt đất
			fx_l.append((pos[lf] as Vector3).x - (pos[hips] as Vector3).x)
			fx_r.append((pos[_bi("RightFoot")] as Vector3).x - (pos[hips] as Vector3).x)
		if k == 0 or k == KEYS / 2:
			_check(sol, "chạy key %d" % k, info)
		var chk := _check_quiet(sol)
		var pole_p: Vector3 = chk["pole"]
		var axis: Vector3 = chk["axis"]
		# độ cao so với mặt đất (rest_low = chân chạm đất tại y = rest_low; thêm hy vì hông nhún)
		var ground_y := rest_low
		stf_low = minf(stf_low, pole_p.y + hy - axis.y * RUN_GRIP_BELOW - ground_y)
		stf_high = maxf(stf_high, pole_p.y + hy + axis.y * (STAFF_RUN_LEN - RUN_GRIP_BELOW) - ground_y)
		# gậy (đoạn thẳng đáy -> đỉnh) so với vai / cổ / đầu / lưng: khoảng cách từ thân gậy tới tâm xương (m)
		var seg_a := pole_p - axis * RUN_GRIP_BELOW
		var seg_b := pole_p + axis * (STAFF_RUN_LEN - RUN_GRIP_BELOW)
		var head_c: Vector3 = (pos[_bi("Head")] as Vector3) + Vector3(0.0, 0.09, 0.0)
		var probes := {
			"vai": pos[_bi("RightArm")], "cổ": pos[_bi("Neck")], "đầu": head_c,
			"lưng": pos[_bi("Spine2")], "xương sống": pos[_bi("Spine1")],
		}
		for pn in probes:
			var pp: Vector3 = probes[pn]
			var dd := pp.distance_to(Geometry3D.get_closest_point_to_segment(pp, seg_a, seg_b))
			if dd < float(near_min.get(pn, INF)):
				near_min[pn] = dd
		# Đầu chibi RẤT TO (lưới: rộng ±0.23 m, cao 0.39 m) nên kiểm tra bằng ellipsoid, không bằng tâm xương.
		# ellipsoid nở thêm bán kính gậy; head_e < 1 = gậy xuyên vào đầu.
		var hq: Quaternion = gp_hand_head(sol)
		var hc: Vector3 = (pos[_bi("Head")] as Vector3) + hq * HEAD_CENTER_OFF
		for si in 41:
			var pt := seg_a.lerp(seg_b, float(si) / 40.0)
			var lq := (hq.inverse() * (pt - hc)) / (HEAD_RADII + Vector3.ONE * STAFF_R)
			head_e = minf(head_e, lq.length())
		# gập cổ tay: góc giữa hướng cẳng tay và hướng bàn tay, trừ giá trị ở rest
		var fdir_k: Vector3 = ((info["wrist"] as Vector3) - (info["elbow"] as Vector3)).normalized()
		var hdir_k: Vector3 = (gp_hand_rot(sol) * (grip["f"] as Vector3)).normalized()
		var bend := rad_to_deg(fdir_k.angle_to(hdir_k)) - wrist_rest
		wrist_max = maxf(wrist_max, bend)
		wrist_min = minf(wrist_min, bend)
		if k == 0:
			names = tg.keys()
			for nm in names:
				q_keys[nm] = []
		for nm in names:
			var q: Quaternion = loc[_bi(nm)]
			var arr: Array = q_keys[nm]
			if arr.size() > 0 and (arr[arr.size() - 1] as Quaternion).dot(q) < 0.0:
				q = Quaternion(-q.x, -q.y, -q.z, -q.w)   # giữ cùng bán cầu, tránh lật khi nội suy
			arr.append(q.normalized())

	var anim := Animation.new()
	anim.resource_name = ANIM_NAME
	anim.length = LENGTH
	anim.loop_mode = Animation.LOOP_LINEAR
	for nm in names:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
		for k in KEYS + 1:
			anim.rotation_track_insert_key(ti, LENGTH * float(k) / float(KEYS), q_keys[nm][k])
	var pt := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pt, NodePath("%s:%s" % [sk_path, sk.get_bone_name(hips)]))
	anim.track_set_interpolation_type(pt, Animation.INTERPOLATION_CUBIC)
	for k in KEYS + 1:
		anim.position_track_insert_key(pt, LENGTH * float(k) / float(KEYS), hip_keys[k])

	var err := ResourceSaver.save(anim, OUT)
	print("saved ", OUT, " err=", err, " tracks=", anim.get_track_count(), " len=", LENGTH)
	print("hips bounce y: ", snappedf(hy_min, 0.001), " .. ", snappedf(hy_max, 0.001), "  (range ", snappedf(hy_max - hy_min, 0.001), ")")
	print("ankle x so với hông: ", snappedf(x_min, 0.001), " .. ", snappedf(x_max, 0.001), "  (sải ", snappedf(x_max - x_min, 0.001), ")")
	print("lệch cao tối đa giữa 2 chân (chân vung nhấc cao): ", snappedf(clear_max, 0.001))
	# vận tốc mặt đất = tốc độ lùi của mắt cá lúc chạm đất (m/s ở speed_scale = 1)
	var sp_sum := 0.0
	var sp_n := 0
	var contact_n := 0
	for side in 2:
		var clr: Array = clr_l if side == 0 else clr_r
		var fxs: Array = fx_l if side == 0 else fx_r
		for k in KEYS:
			var k2 := (k + 1) % KEYS
			if float(clr[k]) < 0.006 and float(clr[k2]) < 0.006:
				sp_sum += -(float(fxs[k2]) - float(fxs[k])) / (LENGTH / float(KEYS))
				sp_n += 1
			if float(clr[k]) < 0.006:
				contact_n += 1
	var gv := sp_sum / float(maxi(sp_n, 1))
	print("PHA BAY: %.0f%% chu kỳ cả hai chân rời đất; chạm đất %.0f%% mỗi chân" % [100.0 * float(flight_n) / float(KEYS), 100.0 * float(contact_n) / float(2 * KEYS)])
	print("chân thấp lên cao nhất: trái %.3f m, phải %.3f m (gối cao)" % [(clr_l.max() as float), (clr_r.max() as float)])
	print("VẬN TỐC MẶT ĐẤT %.3f m/s @speed 1 (%d mẫu chạm đất) => ROAD_PX_PER_SPEED = %.1f px/s cho 1 đơn vị = 1 px*PX_PER_UNIT" % [gv, sp_n, gv])
	print("gậy (dài %.2f, nắm cách đáy %.2f): đáy cao nhất-thấp nhất so với đất tối thiểu = %.3f m, đỉnh cao nhất = %.3f m; tầm với tay phải tối thiểu %.0f%%" % [
		STAFF_RUN_LEN, RUN_GRIP_BELOW, stf_low, stf_high, reach_min * 100.0])
	var nl: Array = []
	for pn in near_min:
		nl.append("%s %.1f mm" % [pn, float(near_min[pn]) * 1000.0])
	print("VÁC VAI: khoảng cách nhỏ nhất từ TRỤC gậy tới tâm xương (gậy bán kính %.1f mm): %s" % [STAFF_R * 1000.0, ", ".join(nl)])
	print("gập cổ tay so với rest: %.0f .. %.0f độ" % [wrist_min, wrist_max])
	print("ĐẦU (ellipsoid chuẩn hoá, >= 1.0 là gậy không xuyên đầu): min %.3f" % head_e)


## Đòn đánh thường: nội suy các mốc ATTACK_POSES theo thời gian. Mỗi mốc: t, tilt (độ, + = đầu dài gậy ngả ra SAU, - = chỉ ra TRƯỚC),
## roll (độ, gậy nghiêng ra ngoài bên phải để lướt qua bên đầu), off (điểm nắm so với vai), lean (độ, + = thân chúi trước),
## twist (độ, + = vai phải đưa ra trước), ease (kiểu nội suy ĐOẠN DẪN TỚI mốc này: 0 mượt, 1 tăng tốc kiểu quất, 2 giảm tốc).
func _attack_params(t: float) -> Dictionary:
	var ks: Array = ATTACK_POSES
	if t <= float(ks[0]["t"]):
		return ks[0]
	for i in range(1, ks.size()):
		var b: Dictionary = ks[i]
		if t <= float(b["t"]):
			var a: Dictionary = ks[i - 1]
			var u := clampf((t - float(a["t"])) / (float(b["t"]) - float(a["t"])), 0.0, 1.0)
			match int(b["ease"]):
				1: u = pow(u, 2.2)
				2: u = 1.0 - pow(1.0 - u, 2.2)
				_: u = u * u * (3.0 - 2.0 * u)
			return {
				"tilt": lerpf(a["tilt"], b["tilt"], u), "roll": lerpf(a["roll"], b["roll"], u),
				"off": (a["off"] as Vector3).lerp(b["off"], u),
				"lean": lerpf(a["lean"], b["lean"], u), "twist": lerpf(a["twist"], b["twist"], u),
			}
	return ks[ks.size() - 1]


## "Attack_Swing": một lần vụt gậy ra trước (LOOP_NONE). Chân tiếp tục nhịp chạy cùng tốc độ (AnimationPlayer sẽ hoà trộn
## từ Run_Slow nên không giật), thân người + tay phải (IK) làm động tác: gồng gậy ra sau -> quất ra trước -> thu về tư thế vác.
func _build_attack(sk_path: String, attack_name: String, out_path: String, phi0: float) -> void:
	var hips := _bi("Hips")
	var ground: Array = []
	for nm in GROUND_BONES:
		ground.append(_bi(nm))
	var rest_low := _lowest((_solve({}))[1], ground)
	var names: Array = []
	var q_keys := {}
	var hip_keys: Array = []
	var head_e := INF
	var head_e_k := -1
	var reach_min := INF
	var stf_low := INF
	var tip_fwd_max := -INF
	var tip_fwd_t := 0.0
	var hit_tip := Vector3.ZERO
	for k in ATTACK_KEYS + 1:
		var t := ATTACK_LENGTH * float(k) / float(ATTACK_KEYS)
		var p := _attack_params(t)
		var phi := phi0 + TAU * t / LENGTH
		var tg := _targets(phi)
		# thân: cộng thêm độ chúi / xoay lên các đốt sống (hông chịu 1/3)
		var lean: float = p["lean"]
		var tw: float = p["twist"]
		tg["Hips"] = (tg["Hips"] as Quaternion) * _rz(-lean * 0.2) * _ry(tw * 0.3)
		tg["Spine"] = (tg["Spine"] as Quaternion) * _rz(-lean * 0.2) * _ry(tw * 0.2)
		tg["Spine1"] = (tg["Spine1"] as Quaternion) * _rz(-lean * 0.3) * _ry(tw * 0.25)
		tg["Spine2"] = (tg["Spine2"] as Quaternion) * _rz(-lean * 0.3) * _ry(tw * 0.25)
		tg["Head"] = (tg["Head"] as Quaternion) * _rz(lean * 0.35) * _ry(-tw * 0.6)   # đầu bù lại, mắt vẫn nhìn về phía quái
		var tilt: float = p["tilt"]
		var roll: float = p["roll"]
		var a_t := _rz(tilt) * (_rx(roll) * Vector3.UP)
		var f_t := _rz(tilt) * Vector3.RIGHT
		var info := _add_right_arm(tg, a_t, f_t, p["off"], CARRY_ELBOW_HINT)
		reach_min = minf(reach_min, float(info["reach"]))
		var R := {}
		for nm in tg:
			R[_bi(nm)] = tg[nm]
		var sol := _solve(R)
		var pos: Array = sol[1]
		var loc: Array = sol[2]
		var hy := rest_low - _lowest(pos, ground)
		var fb := maxf(0.0, cos(2.0 * (phi - (PI * 0.5 - FLIGHT_PHASE))) - FLIGHT_WIDTH) / (1.0 - FLIGHT_WIDTH)
		hy += FLIGHT * fb
		hip_keys.append((rest_pos[hips] as Vector3) + Vector3(0, hy, 0))
		var chk := _check_quiet(sol)
		var pole_p: Vector3 = chk["pole"]
		var axis: Vector3 = chk["axis"]
		var seg_a := pole_p - axis * RUN_GRIP_BELOW
		var seg_b := pole_p + axis * (STAFF_RUN_LEN - RUN_GRIP_BELOW)
		stf_low = minf(stf_low, minf(seg_a.y, seg_b.y) + hy - rest_low)
		var fwd := seg_b.x - (pos[hips] as Vector3).x
		if fwd > tip_fwd_max:
			tip_fwd_max = fwd
			tip_fwd_t = t
		if absf(t - ATTACK_HIT_T) < ATTACK_LENGTH / float(ATTACK_KEYS) * 0.51:
			hit_tip = seg_b - (pos[hips] as Vector3)
		var hq := gp_hand_head(sol)
		var hc: Vector3 = (pos[_bi("Head")] as Vector3) + hq * HEAD_CENTER_OFF
		var k_e := INF
		var k_si := 0
		for si in 41:
			var pt := seg_a.lerp(seg_b, float(si) / 40.0)
			var lq := (hq.inverse() * (pt - hc)) / (HEAD_RADII + Vector3.ONE * STAFF_R)
			if lq.length() < k_e:
				k_e = lq.length()
				k_si = si
		if OS.get_environment("ATK_DEBUG") != "":
			print("  k=%d t=%.3f head_e=%.3f ở điểm gậy %d/40 (0 = đáy) tip=%s" % [k, t, k_e, k_si, (seg_b - (pos[hips] as Vector3)).snapped(Vector3.ONE * 0.01)])
		if k_e < head_e:
			head_e = k_e
			head_e_k = k
		if k == 0:
			names = tg.keys()
			for nm in names:
				q_keys[nm] = []
		for nm in names:
			var q: Quaternion = loc[_bi(nm)]
			var arr: Array = q_keys[nm]
			if arr.size() > 0 and (arr[arr.size() - 1] as Quaternion).dot(q) < 0.0:
				q = Quaternion(-q.x, -q.y, -q.z, -q.w)
			arr.append(q.normalized())

	var anim := Animation.new()
	anim.resource_name = attack_name
	anim.length = ATTACK_LENGTH
	anim.loop_mode = Animation.LOOP_NONE
	for nm in names:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
		for k in ATTACK_KEYS + 1:
			anim.rotation_track_insert_key(ti, ATTACK_LENGTH * float(k) / float(ATTACK_KEYS), q_keys[nm][k])
	var pt2 := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pt2, NodePath("%s:%s" % [sk_path, sk.get_bone_name(hips)]))
	anim.track_set_interpolation_type(pt2, Animation.INTERPOLATION_CUBIC)
	for k in ATTACK_KEYS + 1:
		anim.position_track_insert_key(pt2, ATTACK_LENGTH * float(k) / float(ATTACK_KEYS), hip_keys[k])
	var err := ResourceSaver.save(anim, out_path)
	print("saved ", out_path, " err=", err, " tracks=", anim.get_track_count(), " len=", ATTACK_LENGTH)
	print("ĐÒN ĐÁNH: tầm với tay phải tối thiểu %.0f%% | đầu gậy với xa nhất %.2f m trước hông (t=%.3f s) | tại lúc trúng đòn (t=%.2f) đầu gậy lệch hông %s | gậy thấp nhất %.3f m so với đất | ĐẦU (>=1 là không xuyên): min %.3f ở key %d" % [
		reach_min * 100.0, tip_fwd_max, tip_fwd_t, ATTACK_HIT_T, hit_tip.snapped(Vector3.ONE * 0.001), stf_low, head_e, head_e_k])


## Phép xoay xương Head so với rest từ kết quả FK.
func gp_hand_head(sol: Array) -> Quaternion:
	var h := _bi("Head")
	return (sol[0][h] as Quaternion) * (g_rest[h] as Quaternion).inverse()


func _p_rest(nm: String) -> Vector3:
	return sk.get_bone_global_rest(_bi(nm)).origin


## Phép xoay bàn tay phải (so với rest) từ kết quả FK.
func gp_hand_rot(sol: Array) -> Quaternion:
	var hand := _bi("RightHand")
	return (sol[0][hand] as Quaternion) * (g_rest[hand] as Quaternion).inverse()


func _check_quiet(sol: Array) -> Dictionary:
	var gp: Array = sol[0]
	var pos: Array = sol[1]
	var hand := _bi("RightHand")
	var rh: Quaternion = (gp[hand] as Quaternion) * (g_rest[hand] as Quaternion).inverse()
	var hand_rest := (sk.get_bone_global_rest(hand) as Transform3D).origin
	return {
		"pole": (pos[hand] as Vector3) + rh * ((grip["pole_origin"] as Vector3) - hand_rest),
		"axis": rh * (grip["a"] as Vector3),
	}


func _build_front(sk_path: String) -> void:
	var tg := {}
	var info := _add_right_arm(tg, Vector3.UP, Vector3.RIGHT, POLE_OFFSET)
	var R := {}
	for nm in tg:
		R[_bi(nm)] = tg[nm]
	var sol := _solve(R)
	_check(sol, "đứng thẳng", info)
	print("  khuỷu phải ", (info["elbow"] as Vector3).snapped(Vector3.ONE * 0.001), " cổ tay ", (info["wrist"] as Vector3).snapped(Vector3.ONE * 0.001), " vai ", (info["S"] as Vector3).snapped(Vector3.ONE * 0.001))
	var anim := Animation.new()
	anim.resource_name = FRONT_NAME
	anim.length = 0.1
	anim.loop_mode = Animation.LOOP_NONE
	var loc: Array = sol[2]
	for nm in tg:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.rotation_track_insert_key(ti, 0.0, (loc[_bi(nm)] as Quaternion).normalized())
	var err := ResourceSaver.save(anim, OUT_FRONT)
	print("saved ", OUT_FRONT, " err=", err, " tracks=", anim.get_track_count())
