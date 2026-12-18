## Sinh animation cho rig Mixamo của Bát Giới bằng toán FK (không cần Blender/Mixamo), cùng cách làm với Ngộ Không / Đường Tăng:
##   - "Run_Slow": chạy lạch bạch lặp vô hạn (pha bay ngắn, gối co, thân chúi, hai tay vung ngược chân). Bát Giới mập,
##                 quần ống rộng nên sải ngắn, hông lắc nghiêng + nhún mạnh hơn; chu kỳ tự tính để tốc độ chạm đất = TARGET_GV.
##   - "Pose_Front": đứng thẳng, hai tay buông.
## Mọi góc FK là phép xoay TUYỆT ĐỐI trong không gian skeleton
## (X = hướng nhìn, Y = lên, Z = trục ngang, phải = +Z; góc dương quanh +Z = đầu mút chi vung RA TRƯỚC).
## TAY PHẢI CẦM CÀO BA RĂNG (giống Ngộ Không cầm gậy, xem build_ngokhong_run_anim.gd): IK tay + cuộn ngón tính bằng toán
## (ngokhong_grip.gd). Run_Slow: vác cào trên vai phải, đầu cào chếch lên sau lưng (mặt cào quay ra phía camera, bên phải nhân vật).
## Pose_Front: cào dựng thẳng trong tay. Mọi con số cào (dài, điểm nắm) phải KHỚP build_batgioi_scene.gd.
## Dùng: godot --headless --path . --script tools/build_batgioi_run_anim.gd
## Đầu ra: res://assets/characters/bat_gioi/ANIM_BatGioi_RunSlow_v01.res, ANIM_BatGioi_PoseFront_v01.res
## Chạy SAU build_cao_texture.py (+ import) và TRƯỚC build_batgioi_scene.gd.
extends SceneTree

const Grip = preload("res://tools/ngokhong_grip.gd")
const Cao = preload("res://tools/cao_ba_rang.gd")

const MODEL := "res://assets/characters/bat_gioi/CHAR_BatGioi_Model_v01.glb"
const OUT := "res://assets/characters/bat_gioi/ANIM_BatGioi_RunSlow_v01.res"
const OUT_FRONT := "res://assets/characters/bat_gioi/ANIM_BatGioi_PoseFront_v01.res"
const ANIM_NAME := "Run_Slow"
const FRONT_NAME := "Pose_Front"

const TARGET_GV := 1.579   # m/s tốc độ chạm đất của Ngộ Không ở speed 1 (xem build_ngokhong_run_anim.gd) = tốc độ mặt đường
const LEN_MIN := 0.4       # chu kỳ ngắn nhất cho phép (giây) — nhanh hơn nữa trông như rung
const LEN_MAX := 0.9
const KEYS := 28           # số key / chu kỳ (key cuối trùng key đầu để lặp liền mạch)
const ADDUCT := 20.0       # khép tay vào thân (rest là A-pose, tay áo hoodie rộng)
const THIGH_SWING := 41.0  # biên độ vung đùi (độ): chân ngắn nên cần sải này để chu kỳ >= LEN_MIN mà chân vẫn không trượt trên đường
const THIGH_MID := 8.0
const KNEE_MIN := 22.0
const KNEE_PEAK := 92.0
const ARM_SWING := 28.0
const ELBOW := 58.0        # khuỷu tay gập khi chạy
const FLIGHT := 0.020      # độ nâng hông thêm ở pha bay (m): nặng nề hơn nên bay ngắn
const FLIGHT_PHASE := 0.35
const FLIGHT_WIDTH := 0.55
const HEAD_STAB := 0.6     # ổn định đầu: cổ nâng lại bao nhiêu phần của độ nhún hông, để đầu không chìm vào mũ trùm hoodie khi hông hạ
const ROLL := 4.0          # độ nghiêng hông/thân sang bên (quanh trục nhìn X) tạo dáng lạch bạch

# --- Cào Ba Răng ---
const CAO_LEN := 0.86           # tổng chiều dài (đỉnh đầu cào -> đáy cán), m  (KHỚP build_batgioi_scene.gd)
const CAO_GRIP_BELOW := 0.33    # từ đáy cán tới điểm nắm (nắm ngay dưới dải quấn đỏ)
const CARRY_TILT_DEG := 60.0    # cào ngả ra SAU so với phương thẳng đứng (độ) — như gậy Ngộ Không
const CARRY_WOBBLE_DEG := 2.5
const CARRY_OFFSET := Vector3(0.10, -0.05, 0.14)    # điểm nắm so với vai phải (x trước, y lên, z phải)
const CARRY_ELBOW_HINT := Vector3(-0.2, -1.0, 0.7)
const PUMP_X := 0.012
const PUMP_Y := 0.015
const POLE_OFFSET := Vector3(0.10, -0.12, 0.10)     # Pose_Front: điểm nắm so với vai
const ELBOW_HINT := Vector3(-0.3, -1.0, 0.5)
# Đầu Bát Giới ≈ ellipsoid (đo từ lưới, đỉnh có trọng số Head > 0.5): tâm lệch xương Head (rest) + 3 bán kính (x, y, z)
const HEAD_CENTER_OFF := Vector3(-0.057, 0.1206, 0.0034)
const HEAD_RADII := Vector3(0.2007, 0.1686, 0.2632)

const LEAN := {"Hips": 3.0,"Spine": 5.0, "Spine1": 6.0, "Spine2": 7.0}   # nghiêng người về trước
const TWIST := {"Hips": -7.0, "Spine": -2.0, "Spine1": 3.0, "Spine2": 8.0}
const ROLL_K := {"Hips": 1.0, "Spine": -0.4, "Spine1": -0.4, "Spine2": -0.5}   # thân bù ngược để đầu không lắc theo hông
const GROUND_BONES := ["LeftFoot", "LeftToeBase", "RightFoot", "RightToeBase"]

var sk: Skeleton3D
var n := 0
var rest_rot: Array = []
var rest_pos: Array = []
var g_rest: Array = []
var grip: Dictionary
var cao_meta: Dictionary


func _rz(d: float) -> Quaternion:
	return Quaternion(Vector3(0, 0, 1), deg_to_rad(d))


func _ry(d: float) -> Quaternion:
	return Quaternion(Vector3(0, 1, 0), deg_to_rad(d))


func _rx(d: float) -> Quaternion:
	return Quaternion(Vector3(1, 0, 0), deg_to_rad(d))


func _bi(nm: String) -> int:
	return sk.find_bone("mixamorig_" + nm)


## Phép xoay tuyệt đối (không gian skeleton) cho từng bone tại pha phi (0..2π).
func _targets(phi: float) -> Dictionary:
	var s := sin(phi)
	var yaw_h := -5.0 * s
	var t := {}
	for nm in LEAN:
		t[nm] = _rx(ROLL * float(ROLL_K[nm]) * cos(phi)) * _rz(-float(LEAN[nm])) * _ry(float(TWIST[nm]) * s)
	t["Neck"] = _rz(-3.0)
	t["Head"] = _rz(-1.0 + 1.5 * cos(2.0 * phi))

	for side in ["Left", "Right"]:
		var left: bool = side == "Left"
		var ph := phi if left else phi + PI                 # chân phải lệch pha nửa chu kỳ
		var th := THIGH_MID + THIGH_SWING * sin(ph)
		var flex := KNEE_MIN + (KNEE_PEAK - KNEE_MIN) * pow((1.0 + cos(ph + 0.25)) * 0.5, 2.2)
		var fp := -8.75 + 13.0 * sin(ph) - 10.0 * cos(ph) - 3.0 * cos(2.0 * ph)
		var yaw := _ry(yaw_h)
		t[side + "UpLeg"] = _rz(th) * yaw
		t[side + "Leg"] = _rz(th - flex) * yaw
		t[side + "Foot"] = _rz(fp) * yaw
		if not left:
			continue          # tay phải: cầm cào, giải bằng IK (_add_right_arm)
		# tay trái vung ngược chân cùng bên
		var pa := ph + PI
		var sw := ARM_SWING * sin(pa)
		t["LeftArm"] = _rz(sw) * _rx(-ADDUCT)
		t["LeftForeArm"] = _rz(sw + ELBOW + 8.0 * sin(pa)) * _rx(-ADDUCT)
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


## Thêm nghiệm IK tay phải (tên không tiền tố -> quaternion) vào dict tg. Trả info để kiểm tra.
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


func _p_rest(nm: String) -> Vector3:
	return sk.get_bone_global_rest(_bi(nm)).origin


## Phép xoay xương Head / bàn tay phải (so với rest) từ kết quả FK.
func gp_hand_head(sol: Array) -> Quaternion:
	var h := _bi("Head")
	return (sol[0][h] as Quaternion) * (g_rest[h] as Quaternion).inverse()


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


## Kiểm tra sau FK cuối: sai lệch điểm nắm và khoảng cách các khớp ngón tới trục cán.
func _check(sol: Array, label: String, info: Dictionary) -> Dictionary:
	var pos: Array = sol[1]
	var chk := _check_quiet(sol)
	var pole_p: Vector3 = chk["pole"]
	var axis: Vector3 = chk["axis"]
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
	return chk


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
	grip = Grip.compute(sk, Cao.SHAFT_R_M)
	print("== Nắm cào ==")
	for l in grip["report"]:
		print("  ", l)
	_build_run(sk_path)
	_build_front(sk_path)
	quit()


func _build_run(sk_path: String) -> void:
	var hips := _bi("Hips")
	var ground: Array = []
	for nm in GROUND_BONES:
		ground.append(_bi(nm))
	var rest_low := _lowest((_solve({}) as Array)[1], ground)
	var lf := _bi("LeftFoot")
	var rf := _bi("RightFoot")

	var names: Array = []
	var q_keys := {}
	var hip_keys: Array = []
	var hy_keys: Array = []
	var sp2_inv: Array = []     # xoay toàn cục (nghịch đảo) của Spine2 mỗi key, để đổi độ nâng cổ theo trục Y thế giới sang toạ độ local
	var hy_min := INF
	var hy_max := -INF
	var clr_l: Array = []
	var clr_r: Array = []
	var fx_l: Array = []
	var fx_r: Array = []
	var flight_n := 0
	var arm_body := INF      # khoảng cách nhỏ nhất cổ tay trái/phải tới trục thân (m), để biết tay có chui vào áo không
	var foot_gap := INF      # khoảng cách ngang nhỏ nhất giữa hai mắt cá (m): quần ống rộng nên không được chụm vào nhau
	cao_meta = {"head_w": 0.0, "head_h": 0.0}
	var tmp := Cao.build(CAO_LEN, CAO_GRIP_BELOW)
	cao_meta["head_w"] = tmp.get_meta("head_w")
	cao_meta["head_h"] = tmp.get_meta("head_h")
	tmp.free()
	var reach_min := INF
	var cao_low := INF       # điểm thấp nhất của cào so với mặt đất (m)
	var cao_high := -INF
	var near_min := {}       # tên bộ phận -> khoảng cách nhỏ nhất từ trục cào tới tâm xương (m)
	var head_e := INF        # < 1 nghĩa là cán xuyên đầu
	var head_z_min := INF
	var head_z_max := -INF
	var head_x_min := INF
	var head_x_max := -INF
	for k in KEYS + 1:
		var phi := TAU * float(k) / float(KEYS)
		var tg := _targets(phi)
		# cào ngả ra sau (góc dương quanh +Z với vật hướng lên = đỉnh đổ về SAU), lắc nhẹ theo nhịp bước
		var tilt := CARRY_TILT_DEG + CARRY_WOBBLE_DEG * sin(phi + 0.8)
		var a_t := _rz(tilt) * Vector3.UP
		var f_t := _rz(tilt) * Vector3.RIGHT
		var off := CARRY_OFFSET + Vector3(PUMP_X * sin(phi), PUMP_Y * cos(2.0 * phi + 0.6), 0.0)
		var info := _add_right_arm(tg, a_t, f_t, off, CARRY_ELBOW_HINT)
		reach_min = minf(reach_min, float(info["reach"]))
		var R := {}
		for nm in tg:
			R[_bi(nm)] = tg[nm]
		var sol := _solve(R)
		var pos: Array = sol[1]
		var loc: Array = sol[2]
		var hy := rest_low - _lowest(pos, ground)        # khoá đất: hông nhún đúng theo chân
		var fb := maxf(0.0, cos(2.0 * (phi - (PI * 0.5 - FLIGHT_PHASE))) - FLIGHT_WIDTH) / (1.0 - FLIGHT_WIDTH)
		hy += FLIGHT * fb
		hip_keys.append((rest_pos[hips] as Vector3) + Vector3(0, hy, 0))
		hy_keys.append(hy)
		sp2_inv.append(((sol[0] as Array)[_bi("Spine2")] as Quaternion).inverse())
		hy_min = minf(hy_min, hy)
		hy_max = maxf(hy_max, hy)
		if k < KEYS:
			var cl := _lowest(pos, [ground[0], ground[1]]) + hy - rest_low
			var cr := _lowest(pos, [ground[2], ground[3]]) + hy - rest_low
			clr_l.append(cl)
			clr_r.append(cr)
			if cl > 0.006 and cr > 0.006:
				flight_n += 1
			fx_l.append((pos[lf] as Vector3).x - (pos[hips] as Vector3).x)
			fx_r.append((pos[rf] as Vector3).x - (pos[hips] as Vector3).x)
			foot_gap = minf(foot_gap, absf((pos[lf] as Vector3).z - (pos[rf] as Vector3).z))
			var spine := pos[_bi("Spine1")] as Vector3
			for hn in ["LeftHand", "RightHand"]:
				arm_body = minf(arm_body, absf(((pos[_bi(hn)] as Vector3) - spine).z))
		# --- kiểm tra cào ---
		if k == 0 or k == KEYS / 2:
			_check(sol, "chạy key %d" % k, info)
		var chk := _check_quiet(sol)
		var pole_p: Vector3 = chk["pole"]
		var axis: Vector3 = chk["axis"]
		var seg_a := pole_p - axis * CAO_GRIP_BELOW
		var seg_b := pole_p + axis * (CAO_LEN - CAO_GRIP_BELOW)
		cao_low = minf(cao_low, minf(seg_a.y, seg_b.y) + hy - rest_low)
		cao_high = maxf(cao_high, seg_b.y + hy - rest_low)
		var probes := {
			"vai": pos[_bi("RightArm")], "cổ": pos[_bi("Neck")],
			"lưng": pos[_bi("Spine2")], "xương sống": pos[_bi("Spine1")],
		}
		for pn in probes:
			var pp: Vector3 = probes[pn]
			var dd := pp.distance_to(Geometry3D.get_closest_point_to_segment(pp, seg_a, seg_b))
			if dd < float(near_min.get(pn, INF)):
				near_min[pn] = dd
		# Đầu to: kiểm bằng ellipsoid (nở thêm bán kính cán); head_e < 1 = cán xuyên đầu
		var hq: Quaternion = gp_hand_head(sol)
		var hc: Vector3 = (pos[_bi("Head")] as Vector3) + hq * HEAD_CENTER_OFF
		for si in 41:
			var pt := seg_a.lerp(seg_b, float(si) / 40.0)
			var lq := (hq.inverse() * (pt - hc)) / (HEAD_RADII + Vector3.ONE * Cao.SHAFT_R_M)
			head_e = minf(head_e, lq.length())
		# bề ngang đầu cào: đầu cào nằm ở đỉnh (z = bên phải nhân vật, rộng head_w), đo trục z + x của hai đầu mút răng
		var tip := seg_b
		var hw: float = float(cao_meta["head_w"]) * 0.5
		var hh: float = float(cao_meta["head_h"]) * 0.5
		var head_c := seg_b - axis * hh
		var fdir: Vector3 = gp_hand_rot(sol) * (grip["f"] as Vector3)
		for sgn in [-1.0, 1.0]:
			var e := head_c + fdir * hw * float(sgn)
			head_z_min = minf(head_z_min, e.z - (pos[hips] as Vector3).z)
			head_z_max = maxf(head_z_max, e.z - (pos[hips] as Vector3).z)
			head_x_min = minf(head_x_min, e.x - (pos[hips] as Vector3).x)
			head_x_max = maxf(head_x_max, e.x - (pos[hips] as Vector3).x)
		head_x_min = minf(head_x_min, tip.x - (pos[hips] as Vector3).x)
		head_x_max = maxf(head_x_max, tip.x - (pos[hips] as Vector3).x)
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

	# vận tốc mặt đất tại chu kỳ 1 s = tốc độ lùi của mắt cá lúc chạm đất
	var sp_sum := 0.0
	var sp_n := 0
	var contact_n := 0
	for side in 2:
		var clr: Array = clr_l if side == 0 else clr_r
		var fxs: Array = fx_l if side == 0 else fx_r
		for k in KEYS:
			var k2 := (k + 1) % KEYS
			if float(clr[k]) < 0.006 and float(clr[k2]) < 0.006:
				sp_sum += -(float(fxs[k2]) - float(fxs[k])) / (1.0 / float(KEYS))
				sp_n += 1
			if float(clr[k]) < 0.006:
				contact_n += 1
	var gv1 := sp_sum / float(maxi(sp_n, 1))               # m/s khi LENGTH = 1 s
	var length := clampf(gv1 / TARGET_GV, LEN_MIN, LEN_MAX)
	var gv := gv1 / length

	var neck := _bi("Neck")
	var hy_mean := 0.0
	for k in KEYS:
		hy_mean += float(hy_keys[k])
	hy_mean /= float(KEYS)
	var neck_keys: Array = []
	for k in KEYS + 1:
		var lift := -HEAD_STAB * (float(hy_keys[k]) - hy_mean)    # hông hạ -> cổ nâng lên
		neck_keys.append((rest_pos[neck] as Vector3) + (sp2_inv[k] as Quaternion) * Vector3(0, lift, 0))

	var anim := Animation.new()
	anim.resource_name = ANIM_NAME
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR
	for nm in names:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
		for k in KEYS + 1:
			anim.rotation_track_insert_key(ti, length * float(k) / float(KEYS), q_keys[nm][k])
	var pt := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pt, NodePath("%s:%s" % [sk_path, sk.get_bone_name(hips)]))
	anim.track_set_interpolation_type(pt, Animation.INTERPOLATION_CUBIC)
	for k in KEYS + 1:
		anim.position_track_insert_key(pt, length * float(k) / float(KEYS), hip_keys[k])
	var nt := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(nt, NodePath("%s:%s" % [sk_path, sk.get_bone_name(neck)]))
	anim.track_set_interpolation_type(nt, Animation.INTERPOLATION_CUBIC)
	for k in KEYS + 1:
		anim.position_track_insert_key(nt, length * float(k) / float(KEYS), neck_keys[k])
	var err := ResourceSaver.save(anim, OUT)
	print("saved ", OUT, " err=", err, " tracks=", anim.get_track_count(), " len=", snappedf(length, 0.001), " s")
	print("hips bounce y: ", snappedf(hy_min, 0.001), " .. ", snappedf(hy_max, 0.001), " (range ", snappedf(hy_max - hy_min, 0.001), ")")
	print("PHA BAY: %.0f%% chu kỳ cả hai chân rời đất; chạm đất %.0f%% mỗi chân" % [100.0 * float(flight_n) / float(KEYS), 100.0 * float(contact_n) / float(2 * KEYS)])
	print("chân nhấc cao nhất: trái %.3f m, phải %.3f m" % [(clr_l.max() as float), (clr_r.max() as float)])
	print("VẬN TỐC MẶT ĐẤT %.3f m/s @speed 1 (mục tiêu %.3f)%s" % [gv, TARGET_GV, "" if absf(gv - TARGET_GV) < 0.02 else "  <- bị chặn chu kỳ, cần hệ số tốc độ riêng %.3f trong hero" % (TARGET_GV / gv)])
	print("cổ tay gần cột sống nhất (theo trục ngang): %.0f mm; mắt cá gần nhau nhất (ngang): %.0f mm" % [arm_body * 1000.0, foot_gap * 1000.0])
	print("cào (dài %.2f, nắm cách đáy %.2f): đáy thấp nhất so với đất %.3f m, đỉnh cao nhất %.3f m; tầm với tay phải tối thiểu %.0f%%" % [
		CAO_LEN, CAO_GRIP_BELOW, cao_low, cao_high, reach_min * 100.0])
	var nl: Array = []
	for pn in near_min:
		nl.append("%s %.1f mm" % [pn, float(near_min[pn]) * 1000.0])
	print("VÁC VAI: khoảng cách nhỏ nhất từ TRỤC cán tới tâm xương (cán bán kính %.1f mm): %s" % [Cao.SHAFT_R_M * 1000.0, ", ".join(nl)])
	print("ĐẦU (ellipsoid chuẩn hoá, >= 1.0 là cán không xuyên đầu): min %.3f" % head_e)
	print("ĐẦU CÀO so với hông: z %.3f .. %.3f, x %.3f .. %.3f m (khung hero: ±0.625 m quanh tâm)" % [head_z_min, head_z_max, head_x_min, head_x_max])


func _build_front(sk_path: String) -> void:
	var t := {}
	t["LeftArm"] = _rx(-ADDUCT)
	t["LeftForeArm"] = _rx(-ADDUCT)
	var info := _add_right_arm(t, Vector3.UP, Vector3.RIGHT, POLE_OFFSET)
	var R := {}
	for nm in t:
		R[_bi(nm)] = t[nm]
	var sol := _solve(R)
	_check(sol, "đứng thẳng", info)
	var loc: Array = sol[2]
	var anim := Animation.new()
	anim.resource_name = FRONT_NAME
	anim.length = 0.1
	anim.loop_mode = Animation.LOOP_NONE
	for nm in t:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.rotation_track_insert_key(ti, 0.0, (loc[_bi(nm)] as Quaternion).normalized())
	print("saved ", OUT_FRONT, " err=", ResourceSaver.save(anim, OUT_FRONT), " tracks=", anim.get_track_count())
