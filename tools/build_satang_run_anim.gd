## Sinh animation cho rig Mixamo của Sa Tăng bằng toán FK (không cần Blender/Mixamo), cùng cách làm với Ngộ Không / Bát Giới / Đường Tăng:
##   - "Run_Slow": chạy bộ nhẹ (jog) lặp vô hạn: có pha bay, gối co cao, thân chúi, hai tay vung ngược chân (CHƯA có vũ khí nên tay không cầm gì).
##   - "Pose_Front": đứng thẳng, hai tay buông.
## Các góc FK được VIẾT trong "khung quy ước" (X = hướng nhìn, Y = lên, Z = trục ngang, phải = +Z; góc dương quanh +Z = đầu mút chi vung RA TRƯỚC)
## rồi đổi sang khung THẬT của rig Sa Tăng bằng phép đổi trục M: rig này nhìn về +Z, trái = +X, phải = -X (khác Bát Giới/Đường Tăng).
## Mọi góc là phép xoay TUYỆT ĐỐI trong không gian skeleton. Nếu quên đổi trục, chân/tay sẽ vung NGANG thay vì tiến-lùi.
## Chu kỳ tự tính để tốc độ chạm đất của chân = TARGET_GV (khớp tốc độ mặt đường trong main_ui.gd) -> chân không trượt.
## Dùng: godot --headless --path . --script tools/build_satang_run_anim.gd
## Đầu ra: res://assets/characters/sa_tang/ANIM_SaTang_RunSlow_v01.res, ANIM_SaTang_PoseFront_v01.res
## Chạy SAU build_satang_glb.py (+ godot --import) và TRƯỚC build_satang_scene.gd.
extends SceneTree

const MODEL := "res://assets/characters/sa_tang/CHAR_SaTang_Model_v01.glb"
const OUT := "res://assets/characters/sa_tang/ANIM_SaTang_RunSlow_v01.res"
const OUT_FRONT := "res://assets/characters/sa_tang/ANIM_SaTang_PoseFront_v01.res"
const ANIM_NAME := "Run_Slow"
const FRONT_NAME := "Pose_Front"

const TARGET_GV := 1.579   # m/s tốc độ chạm đất của Ngộ Không ở speed 1 (xem build_ngokhong_run_anim.gd) = tốc độ mặt đường
const LEN_MIN := 0.4       # chu kỳ ngắn nhất cho phép (giây) — nhanh hơn nữa trông như rung
const LEN_MAX := 0.9
const KEYS := 28           # số key / chu kỳ (key cuối trùng key đầu để lặp liền mạch)
const ADDUCT := 18.0       # khép tay vào thân (rest là A-pose)
const THIGH_SWING := 38.0  # biên độ vung đùi (độ)
const THIGH_MID := 8.0     # đùi trung bình hơi đưa về trước
const KNEE_MIN := 26.0     # gối co tối thiểu khi chống đất
const KNEE_PEAK := 100.0   # gối co tối đa khi đạp gót lên (pha vung)
const ARM_SWING := 34.0    # biên độ vung tay
const ELBOW := 78.0        # khuỷu tay gập khi chạy
const FLIGHT := 0.030      # độ nâng hông thêm ở pha bay (m)
const FLIGHT_PHASE := 0.35 # pha bay đến SỚM hơn lúc hai chân dạng tối đa (rad)
const FLIGHT_WIDTH := 0.5  # bump>0 khi cos > ngưỡng này
const ROLL := 2.5          # nghiêng hông/thân sang bên (quanh trục nhìn X): dáng vạm vỡ, lắc nhẹ

const LEAN := {"Hips": 5.0, "Spine": 8.0, "Spine1": 10.0, "Spine2": 12.0}   # nghiêng người về trước
const TWIST := {"Hips": -8.0, "Spine": -3.0, "Spine1": 4.0, "Spine2": 9.0}  # xoay thân (vai ngược hông)
const ROLL_K := {"Hips": 1.0, "Spine": -0.4, "Spine1": -0.4, "Spine2": -0.5}   # thân bù ngược để đầu không lắc theo hông
# Cuộn ngón: {ngón: [hệ số, góc khớp 1, khớp 2, khớp 3 (độ)]}. Nắm hờ lúc chạy; k (tham số hàm) = 1 khi chạy, nhẹ hơn khi đứng.
const FINGER_CURL := {
	"Index": [0.85, 38.0, 55.0, 30.0],
	"Middle": [1.0, 42.0, 60.0, 34.0],
	"Ring": [1.1, 46.0, 62.0, 34.0],
	"Pinky": [1.2, 50.0, 64.0, 34.0],
	"Thumb": [0.5, 10.0, 24.0, 16.0],
}
const GROUND_BONES := ["LeftFoot", "LeftToeBase", "RightFoot", "RightToeBase"]

# khung quy ước -> khung rig: X(nhìn) -> +Z, Y -> Y, Z(phải) -> -X  == xoay -90 độ quanh Y
const AXIS_M := Quaternion(Vector3(0, 1, 0), -PI * 0.5)

var sk: Skeleton3D
var n := 0
var rest_rot: Array = []
var rest_pos: Array = []
var g_rest: Array = []


func _rz(d: float) -> Quaternion:
	return Quaternion(Vector3(0, 0, 1), deg_to_rad(d))


func _ry(d: float) -> Quaternion:
	return Quaternion(Vector3(0, 1, 0), deg_to_rad(d))


func _rx(d: float) -> Quaternion:
	return Quaternion(Vector3(1, 0, 0), deg_to_rad(d))


## Đổi phép xoay viết theo khung quy ước sang khung rig.
func _conv(q: Quaternion) -> Quaternion:
	return AXIS_M * q * AXIS_M.inverse()


## Thành phần theo hướng nhìn / trục ngang (phải dương) của một vector trong không gian skeleton.
func _fwd(v: Vector3) -> float:
	return v.z


func _lat(v: Vector3) -> float:
	return -v.x


func _bi(nm: String) -> int:
	return sk.find_bone("mixamorig_" + nm)


## Phép xoay tuyệt đối (không gian skeleton) cho từng bone tại pha phi (0..2π).
func _targets(phi: float) -> Dictionary:
	var s := sin(phi)
	var yaw_h := -5.0 * s
	var t := {}
	for nm in LEAN:
		t[nm] = _rx(ROLL * float(ROLL_K[nm]) * cos(phi)) * _rz(-float(LEAN[nm])) * _ry(float(TWIST[nm]) * s)
	t["Neck"] = _rz(-4.0)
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
		# tay vung ngược chân cùng bên; khép tay vào thân: trái xoay -ADDUCT quanh X, phải +ADDUCT (đối xứng gương)
		var pa := ph + PI
		var sw := ARM_SWING * sin(pa)
		var ad := _rx(-ADDUCT if left else ADDUCT)
		t[side + "Arm"] = _rz(sw) * ad
		t[side + "ForeArm"] = _rz(sw + ELBOW + 8.0 * sin(pa)) * ad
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
	var arm_body := INF      # khoảng cách ngang nhỏ nhất cổ tay tới cột sống (m): tay không được chui vào thân
	var foot_gap := INF      # khoảng cách ngang nhỏ nhất giữa hai mắt cá (m)
	for k in KEYS + 1:
		var phi := TAU * float(k) / float(KEYS)
		var tg := _targets(phi)
		var R := {}
		for nm in tg:
			R[_bi(nm)] = _conv(tg[nm])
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
			fx_l.append(_fwd((pos[lf] as Vector3) - (pos[hips] as Vector3)))
			fx_r.append(_fwd((pos[rf] as Vector3) - (pos[hips] as Vector3)))
			foot_gap = minf(foot_gap, absf(_lat((pos[lf] as Vector3) - (pos[rf] as Vector3))))
			var spine := pos[_bi("Spine1")] as Vector3
			for hn in ["LeftHand", "RightHand"]:
				arm_body = minf(arm_body, absf(_lat((pos[_bi(hn)] as Vector3) - spine)))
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
	print("ngón tay (chạy): ", _add_finger_curl(anim, sk_path, 1.0), " track")
	var err := ResourceSaver.save(anim, OUT)
	print("saved ", OUT, " err=", err, " tracks=", anim.get_track_count(), " len=", snappedf(length, 0.001), " s")
	print("hips bounce y: ", snappedf(hy_min, 0.001), " .. ", snappedf(hy_max, 0.001), " (range ", snappedf(hy_max - hy_min, 0.001), ")")
	print("PHA BAY: %.0f%% chu kỳ cả hai chân rời đất; chạm đất %.0f%% mỗi chân" % [100.0 * float(flight_n) / float(KEYS), 100.0 * float(contact_n) / float(2 * KEYS)])
	print("chân nhấc cao nhất: trái %.3f m, phải %.3f m" % [(clr_l.max() as float), (clr_r.max() as float)])
	print("VẬN TỐC MẶT ĐẤT %.3f m/s @speed 1 (mục tiêu %.3f)%s" % [gv, TARGET_GV, "" if absf(gv - TARGET_GV) < 0.02 else "  <- bị chặn chu kỳ, cần hệ số tốc độ riêng %.3f trong hero" % (TARGET_GV / gv)])
	print("cổ tay gần cột sống nhất (theo trục ngang): %.0f mm; mắt cá gần nhau nhất (ngang): %.0f mm" % [arm_body * 1000.0, foot_gap * 1000.0])


## Cuộn ngón tay (nắm hờ) — gập các khớp ngón 1..3 quanh trục X cục bộ của bone (trục ngang bàn tay, vuông góc ngón).
## Chiều gập chọn tự động theo hình học: đầu ngón phải dịch về phía LÒNG BÀN TAY = phía thân (x toàn cục hướng vào giữa người)
## vì bàn tay A-pose của rig này quay lòng tay vào đùi. Giá trị cục bộ không phụ thuộc chuyển động tay nên đặt hằng số cả chu kỳ.
func _add_finger_curl(anim: Animation, sk_path: String, k: float) -> int:
	var added := 0
	for side in ["Left", "Right"]:
		var medial := -1.0 if side == "Left" else 1.0     # hướng x toàn cục "vào thân" của bên này
		for f in FINGER_CURL:
			var cfg: Array = FINGER_CURL[f]
			var scale: float = cfg[0]
			for j in 3:
				var nm := "%sHand%s%d" % [side, f, j + 1]
				var bi := _bi(nm)
				var ci := _bi("%sHand%s%d" % [side, f, j + 2])
				if bi < 0 or ci < 0:
					continue
				var g := sk.get_bone_global_rest(bi)
				var axis_g := g.basis.x.normalized()
				var d := (sk.get_bone_global_rest(ci).origin - g.origin).normalized()
				# dịch chuyển x của đầu ngón khi xoay +10 độ quanh trục: quyết định dấu để đầu ngón đi vào phía thân
				var moved := Quaternion(axis_g, deg_to_rad(10.0)) * d
				var sgn := 1.0 if (moved.x - d.x) * medial > 0.0 else -1.0
				var ang: float = float(cfg[1 + j]) * k * scale
				var lq: Quaternion = (rest_rot[bi] as Quaternion) * Quaternion(Vector3(1, 0, 0), deg_to_rad(sgn * ang))
				var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(bi)]))
				anim.rotation_track_insert_key(ti, 0.0, lq.normalized())
				added += 1
	return added


func _build_front(sk_path: String) -> void:
	var t := {}
	t["LeftArm"] = _rx(-ADDUCT)
	t["LeftForeArm"] = _rx(-ADDUCT)
	t["RightArm"] = _rx(ADDUCT)
	t["RightForeArm"] = _rx(ADDUCT)
	var R := {}
	for nm in t:
		R[_bi(nm)] = _conv(t[nm])
	var loc: Array = _solve(R)[2]
	var anim := Animation.new()
	anim.resource_name = FRONT_NAME
	anim.length = 0.1
	anim.loop_mode = Animation.LOOP_NONE
	for nm in t:
		var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(ti, NodePath("%s:%s" % [sk_path, sk.get_bone_name(_bi(nm))]))
		anim.rotation_track_insert_key(ti, 0.0, (loc[_bi(nm)] as Quaternion).normalized())
	_add_finger_curl(anim, sk_path, 0.5)    # đứng: ngón buông hờ, nhẹ hơn lúc chạy
	print("saved ", OUT_FRONT, " err=", ResourceSaver.save(anim, OUT_FRONT), " tracks=", anim.get_track_count())
