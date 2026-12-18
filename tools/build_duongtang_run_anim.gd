## Sinh animation cho rig Mixamo của Đường Tăng bằng toán FK (không cần Blender/Mixamo), cùng cách làm với Ngộ Không:
##   - "Run_Slow": chạy lon ton lặp vô hạn (pha bay, gối co, thân hơi chúi), đầu cúi, HAI TAY CẦM PHÁP BẢO đưa trước mặt
##                 (IK tới mặt sau tablet gắn vào Spine2, xem duongtang_hold.gd). Sải ngắn hơn Ngộ Không vì
##                 chân Đường Tăng ngắn và bị áo choàng dài che; chu kỳ tự tính để tốc độ chạm đất = TARGET_GV (khớp mặt đường).
##   - "Pose_Front": đứng thẳng, hai tay cầm Pháp Bảo.
## Mọi góc FK là phép xoay TUYỆT ĐỐI trong không gian skeleton
## (X = hướng nhìn, Y = lên, Z = trục ngang, phải = +Z; góc dương quanh +Z = đầu mút chi vung RA TRƯỚC).
## Dùng: godot --headless --path . --script tools/build_duongtang_run_anim.gd
## Đầu ra: res://assets/characters/duong_tang/ANIM_DuongTang_RunSlow_v01.res, ANIM_DuongTang_PoseFront_v01.res
## Chạy TRƯỚC build_duongtang_scene.gd.
extends SceneTree

const Hold = preload("res://tools/duongtang_hold.gd")

const MODEL := "res://assets/characters/duong_tang/CHAR_DuongTang_Model_v01.glb"
const OUT := "res://assets/characters/duong_tang/ANIM_DuongTang_RunSlow_v01.res"
const OUT_FRONT := "res://assets/characters/duong_tang/ANIM_DuongTang_PoseFront_v01.res"
const ANIM_NAME := "Run_Slow"
const FRONT_NAME := "Pose_Front"

const TARGET_GV := 1.579   # m/s tốc độ chạm đất của Ngộ Không ở speed 1 (xem build_ngokhong_run_anim.gd) = tốc độ mặt đường
const LEN_MIN := 0.4       # chu kỳ ngắn nhất cho phép (giây) — nhanh hơn nữa trông như rung; chân ngắn nên ~0.43 s để khớp mặt đường
const LEN_MAX := 0.9
const KEYS := 28           # số key / chu kỳ (key cuối trùng key đầu để lặp liền mạch)
const NECK_DOWN := 8.0     # cúi cổ / đầu (độ) để nhìn Pháp Bảo
const HEAD_DOWN := 14.0
const THIGH_SWING := 40.0  # biên độ vung đùi (độ), gần bằng Ngộ Không (38) để bù chân ngắn; áo choàng vẫn giữ form
const THIGH_MID := 8.0
const KNEE_MIN := 22.0
const KNEE_PEAK := 98.0
const FLIGHT := 0.026      # độ nâng hông thêm ở pha bay (m)
const FLIGHT_PHASE := 0.35
const FLIGHT_WIDTH := 0.5

const LEAN := {"Hips": 3.0, "Spine": 5.0, "Spine1": 7.0, "Spine2": 8.0}   # nghiêng người về trước
const TWIST := {"Hips": -6.0, "Spine": -2.0, "Spine1": 3.0, "Spine2": 7.0}
const GROUND_BONES := ["LeftFoot", "LeftToeBase", "RightFoot", "RightToeBase"]

var sk: Skeleton3D
var n := 0
var rest_rot: Array = []
var rest_pos: Array = []
var g_rest: Array = []
var hand_frames := {}      # "Left"/"Right" -> khung bàn tay rest (duongtang_hold.gd)
var hold_reach := {}       # độ duỗi tay lớn nhất (0..1) mỗi bên, để kiểm tra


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
		t[nm] = _rz(-float(LEAN[nm])) * _ry(float(TWIST[nm]) * s)
	t["Neck"] = _rz(-3.0 - NECK_DOWN)
	t["Head"] = _rz(-1.0 - HEAD_DOWN + 1.5 * cos(2.0 * phi))     # cúi nhìn Pháp Bảo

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
	# hai tay KHÔNG nằm ở đây: chúng IK tới Pháp Bảo (xem _hold_arms)
	return t


## Hai tay cầm Pháp Bảo: IK theo tư thế Spine2 của lời giải `sol` (= _solve không có tay). Trả {bone: Quaternion tuyệt đối}.
func _hold_arms(sol: Array) -> Dictionary:
	var gp: Array = sol[0]
	var pos: Array = sol[1]
	var s2 := _bi("Spine2")
	var tablet := Hold.tablet_at(sk, Transform3D(Basis(gp[s2] as Quaternion), pos[s2] as Vector3))
	var out := {}
	for side in ["Left", "Right"]:
		var res: Dictionary = Hold.solve_arm(sk, side, hand_frames[side], pos[_bi(side + "Arm")] as Vector3, tablet)
		for nm in res:
			if nm != "_info":
				out[nm] = res[nm]
		hold_reach[side] = maxf(float(hold_reach.get(side, 0.0)), float((res["_info"] as Dictionary)["reach"]))
	return out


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
	for side in ["Left", "Right"]:
		hand_frames[side] = Hold.hand_frame(sk, side)
		var hf: Dictionary = hand_frames[side]
		print(side, " hand frame f=", (hf["f"] as Vector3).snapped(Vector3.ONE * 0.01), " a=", (hf["a"] as Vector3).snapped(Vector3.ONE * 0.01),
			" n=", (hf["n"] as Vector3).snapped(Vector3.ONE * 0.01), " palm_len=", snappedf(float(hf["palm_len"]), 0.001))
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
	var hy_min := INF
	var hy_max := -INF
	var clr_l: Array = []
	var clr_r: Array = []
	var fx_l: Array = []
	var fx_r: Array = []
	var flight_n := 0
	var arm_body := INF      # khoảng cách nhỏ nhất cổ tay trái/phải tới trục thân (m), để biết tay có chui vào áo không
	for k in KEYS + 1:
		var phi := TAU * float(k) / float(KEYS)
		var tg := _targets(phi)
		var R := {}
		for nm in tg:
			R[_bi(nm)] = tg[nm]
		var hold := _hold_arms(_solve(R))        # lượt 1: thân + chân -> tư thế Spine2 + vị trí vai
		for nm in hold:
			tg[nm] = hold[nm]
			R[_bi(nm)] = hold[nm]
		var sol := _solve(R)
		var pos: Array = sol[1]
		var loc: Array = sol[2]
		var hy := rest_low - _lowest(pos, ground)        # khoá đất: hông nhún đúng theo chân
		var fb := maxf(0.0, cos(2.0 * (phi - (PI * 0.5 - FLIGHT_PHASE))) - FLIGHT_WIDTH) / (1.0 - FLIGHT_WIDTH)
		hy += FLIGHT * fb
		hip_keys.append((rest_pos[hips] as Vector3) + Vector3(0, hy, 0))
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
			var spine := pos[_bi("Spine1")] as Vector3
			for hn in ["LeftHand", "RightHand"]:
				arm_body = minf(arm_body, absf(((pos[_bi(hn)] as Vector3) - spine).z))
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
	var err := ResourceSaver.save(anim, OUT)
	print("saved ", OUT, " err=", err, " tracks=", anim.get_track_count(), " len=", snappedf(length, 0.001), " s")
	print("hips bounce y: ", snappedf(hy_min, 0.001), " .. ", snappedf(hy_max, 0.001), " (range ", snappedf(hy_max - hy_min, 0.001), ")")
	print("PHA BAY: %.0f%% chu kỳ cả hai chân rời đất; chạm đất %.0f%% mỗi chân" % [100.0 * float(flight_n) / float(KEYS), 100.0 * float(contact_n) / float(2 * KEYS)])
	print("chân nhấc cao nhất: trái %.3f m, phải %.3f m" % [(clr_l.max() as float), (clr_r.max() as float)])
	print("VẬN TỐC MẶT ĐẤT %.3f m/s @speed 1 (mục tiêu %.3f)%s" % [gv, TARGET_GV, "" if absf(gv - TARGET_GV) < 0.02 else "  <- bị chặn chu kỳ, cần hệ số tốc độ riêng %.3f trong hero" % (TARGET_GV / gv)])
	print("cổ tay gần cột sống nhất (theo trục ngang): %.0f mm" % (arm_body * 1000.0))
	print("độ duỗi tay khi cầm Pháp Bảo (1.0 = thẳng hết cỡ): trái %.2f, phải %.2f" % [hold_reach["Left"], hold_reach["Right"]])


func _build_front(sk_path: String) -> void:
	var t := _hold_arms(_solve({}))
	var R := {}
	for nm in t:
		R[_bi(nm)] = t[nm]
	var loc: Array = _solve(R)[2]
	var anim := Animation.new()
	anim.resource_name = FRONT_NAME
	anim.length = 0.1
	anim.loop_mode = Animation.LOOP_NONE
	for nm in t:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.rotation_track_insert_key(ti, 0.0, (loc[_bi(nm)] as Quaternion).normalized())
	print("saved ", OUT_FRONT, " err=", ResourceSaver.save(anim, OUT_FRONT), " tracks=", anim.get_track_count())
