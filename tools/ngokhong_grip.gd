## Tính tư thế NẮM GẬY (hammer grip, ngón cái ở trên) cho bàn tay phải của Ngộ Không + IK tay phải.
## Mọi thứ tính ở REST pose của skeleton (không gian skeleton: X = trước, Y = lên, Z = phải).
##
## Khung bàn tay (rest): f = hướng ngón tay, a = trục khớp đốt ngón (ngón trỏ - ngón út, phía ngón cái),
## n = pháp tuyến lòng bàn tay (phía ngón tay cuộn vào). Trục gậy song song a.
## Các ngón cuộn quanh vòng tròn bán kính Rc = R_gậy + FINGER_PAD quanh trục gậy.
extends RefCounted

const P := "mixamorig_"
const FINGER_PAD := 0.0075      # khoảng từ trục xương ngón tới mặt gậy
const TIP_LEN := 0.014          # độ dài đốt cuối (model không có xương đầu ngón)
const THUMB_TIP_LEN := 0.012
const FIRST_CHORD_DEG := 45.0   # hướng đốt 1 so với hướng ngón tay khi nắm
const FINGERS := ["Index", "Middle", "Pinky"]


static func _p(sk: Skeleton3D, nm: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(P + nm)).origin


static func _rot_about(axis: Vector3, ang: float, v: Vector3) -> Vector3:
	return Quaternion(axis, ang) * v


static func _dist_to_axis(p: Vector3, o: Vector3, a: Vector3) -> float:
	var d := p - o
	return (d - a * d.dot(a)).length()


## Trả về Dictionary:
##  f, a, n, s, pole_origin (skeleton rest), rc, finger_phi {tên xương: góc quanh a (rad)},
##  report (mảng String để in kiểm tra)
static func compute(sk: Skeleton3D, pole_r: float) -> Dictionary:
	var rc := pole_r + FINGER_PAD
	var hand := _p(sk, "RightHand")
	var idx1 := _p(sk, "RightHandIndex1")
	var pin1 := _p(sk, "RightHandPinky1")
	var m1 := _p(sk, "RightHandMiddle1")
	var m2 := _p(sk, "RightHandMiddle2")
	var m3 := _p(sk, "RightHandMiddle3")

	var f_raw := (m3 - hand).normalized()
	var kn := idx1 - pin1
	var a := (kn - f_raw * kn.dot(f_raw)).normalized()
	var f := (f_raw - a * f_raw.dot(a)).normalized()
	var c := f.cross(a)
	# lòng bàn tay hướng vào thân (-Z với tay phải); kiểm tra thêm bằng độ cong ngón giữa ở rest
	var s := -1.0 if c.z > 0.0 else 1.0
	var n := c * s
	var rep: Array = []
	rep.append("f=%s a=%s n=%s s=%d  (n.z=%.2f)" % [f.snapped(Vector3.ONE * 0.01), a.snapped(Vector3.ONE * 0.01), n.snapped(Vector3.ONE * 0.01), int(s), n.z])
	var curl := ((m3 - m2) - (m2 - m1)).dot(n)
	rep.append("độ cong rest ngón giữa theo n = %.4f (>0 nghĩa là cùng phía lòng bàn tay)" % curl)

	var gam := deg_to_rad(FIRST_CHORD_DEG)
	var phi := {}              # tên xương -> góc quay quanh a
	var centers := {}          # ngón -> tâm vòng tròn (skeleton rest)
	var tips := {}
	var middle_first := 0.0
	var chain_pts := {}        # ngón -> 4 điểm sau khi cuộn (kiểm tra)
	for fg in FINGERS:
		var pts: Array = [_p(sk, "RightHand%s1" % fg), _p(sk, "RightHand%s2" % fg), _p(sk, "RightHand%s3" % fg)]
		var dl: Vector3 = (pts[2] - pts[1]).normalized()
		pts.append(pts[2] + dl * TIP_LEN)
		var lens: Array = []
		var rho: Array = []
		for j in 3:
			var seg: Vector3 = pts[j + 1] - pts[j]
			lens.append(seg.length())
			rho.append(atan2(seg.dot(n), seg.dot(f)))
		# tâm vòng tròn từ dây cung đầu tiên (góc gam), tâm nằm phía n
		var half := float(lens[0]) * 0.5
		var h := sqrt(maxf(rc * rc - half * half, 0.0))
		var d1 := f * cos(gam) + n * sin(gam)
		var perp := f * -sin(gam) + n * cos(gam)
		var cen: Vector3 = pts[0] + d1 * half + perp * h
		var alpha := gam
		var cur: Vector3 = pts[0]
		var post: Array = [cur]
		for j in 3:
			var chord := 2.0 * asin(minf(float(lens[j]) / (2.0 * rc), 1.0))
			if j > 0:
				var prev_chord := 2.0 * asin(minf(float(lens[j - 1]) / (2.0 * rc), 1.0))
				alpha += (prev_chord + chord) * 0.5
			var theta := alpha - float(rho[j])             # góc cần quay so với rest, theo chiều f -> n
			phi["RightHand%s%d" % [fg, j + 1]] = -s * theta
			cur += (f * cos(alpha) + n * sin(alpha)) * float(lens[j])
			post.append(cur)
		centers[fg] = cen
		chain_pts[fg] = post
		if fg == "Middle":
			middle_first = float(phi["RightHandMiddle1"])
	# ngón áp út chỉ có xương Ring1 (gốc): bắt chước đốt 1 ngón giữa
	phi["RightHandRing1"] = middle_first

	# trục gậy đi qua tâm vòng tròn ngón giữa
	var pole_origin: Vector3 = centers["Middle"]
	var res_lines: Array = []
	for fg in FINGERS:
		var worst := 0.0
		var pts2: Array = chain_pts[fg]
		for j in range(1, pts2.size()):
			worst = maxf(worst, absf(_dist_to_axis(pts2[j], pole_origin, a) - rc))
		res_lines.append("%s: sai số bán kính tối đa %.1f mm" % [fg, worst * 1000.0])

	# ngón cái: tìm lưới 3 góc quanh k = n x d (quay về phía n), cho T2/T3/đầu mút cách trục gậy ~ rc
	var t1 := _p(sk, "RightHandThumb1")
	var t2 := _p(sk, "RightHandThumb2")
	var t3 := _p(sk, "RightHandThumb3")
	var dth := (t3 - t1).normalized()
	var k := n.cross(dth).normalized()
	var seg1 := t2 - t1
	var seg2 := t3 - t2
	var seg3 := (t3 - t2).normalized() * THUMB_TIP_LEN
	var best := INF
	var bp := Vector3.ZERO
	for i1 in range(-80, 81, 10):
		for i2 in range(-80, 81, 10):
			for i3 in range(-80, 81, 10):
				var q1 := Quaternion(k, deg_to_rad(float(i1)))
				var q2 := Quaternion(k, deg_to_rad(float(i2)))
				var q3 := Quaternion(k, deg_to_rad(float(i3)))
				var p2 := t1 + q1 * seg1
				var p3 := p2 + q2 * seg2
				var p4 := p3 + q3 * seg3
				var e2 := _dist_to_axis(p2, pole_origin, a) - rc
				var e3 := _dist_to_axis(p3, pole_origin, a) - rc
				var e4 := _dist_to_axis(p4, pole_origin, a) - rc
				var cost := e2 * e2 + e3 * e3 + e4 * e4 + 1e-9 * float(i1 * i1 + i2 * i2 + i3 * i3)
				if cost < best:
					best = cost
					bp = Vector3(i1, i2, i3)
	phi["RightHandThumb1"] = deg_to_rad(bp.x)
	phi["RightHandThumb2"] = deg_to_rad(bp.y)
	phi["RightHandThumb3"] = deg_to_rad(bp.z)
	res_lines.append("Ngón cái: góc (độ) quanh k = " + str(bp) + ", căn chi phí = %.2f mm" % (sqrt(best) * 1000.0))
	var thumb_axis := k

	rep.append_array(res_lines)
	var clearance := n.dot(pole_origin - m1) - rc
	rep.append("Mặt gậy so với mặt phẳng lòng bàn tay qua Middle1: %.1f mm (âm = gậy lún vào da)" % (clearance * 1000.0))
	rep.append("Gốc gậy so với Middle1 (f,a,n) = (%.1f, %.1f, %.1f) mm" % [
		(pole_origin - m1).dot(f) * 1000.0, (pole_origin - m1).dot(a) * 1000.0, (pole_origin - m1).dot(n) * 1000.0])
	return {
		"f": f, "a": a, "n": n, "s": s, "rc": rc,
		"pole_origin": pole_origin, "finger_phi": phi, "thumb_axis": thumb_axis,
		"report": rep,
	}


## Khung gậy trong không gian skeleton (rest): Y = a, Z = f, X = a x f, gốc = điểm nắm.
static func pole_transform_rest(g: Dictionary) -> Transform3D:
	var a: Vector3 = g["a"]
	var f: Vector3 = g["f"]
	return Transform3D(Basis(a.cross(f), a, f), g["pole_origin"])


## Transform cục bộ của node gậy (con của BoneAttachment3D ở RightHand) để gậy nằm đúng trong lòng bàn tay ở rest pose.
## sk_world: transform của skeleton trong không gian gốc scene.
static func staff_local(sk: Skeleton3D, sk_world: Transform3D, g: Dictionary) -> Transform3D:
	var hand := sk.find_bone(P + "RightHand")
	var hand_world: Transform3D = sk_world * sk.get_bone_global_rest(hand)
	var pole := pole_transform_rest(g)
	var target := Transform3D(sk_world.basis.orthonormalized() * pole.basis, sk_world * pole.origin)
	return hand_world.affine_inverse() * target


## IK tay phải: đặt điểm nắm gậy (pole_t) với trục a_t / hướng f_t.
## S = vị trí vai phải (xương RightArm) tại thời điểm đó. elbow_hint: hướng mong muốn của khuỷu (so với đường vai-cổ tay).
## Trả {tên xương không tiền tố: Quaternion xoay TUYỆT ĐỐI} cho RightArm, RightForeArm, RightHand + các ngón.
## Kèm "_info" {wrist, elbow, reach, q_hand(Basis)}.
static func solve_right_arm(sk: Skeleton3D, g: Dictionary, S: Vector3, pole_t: Vector3, a_t: Vector3, f_t: Vector3, elbow_hint: Vector3) -> Dictionary:
	var arm_r := _p(sk, "RightArm")
	var fore_r := _p(sk, "RightForeArm")
	var hand_r := _p(sk, "RightHand")
	var d1r := fore_r - arm_r
	var d2r := hand_r - fore_r
	var l1 := d1r.length()
	var l2 := d2r.length()
	var f: Vector3 = g["f"]
	var a: Vector3 = g["a"]
	var b_rest := Basis(f, a, f.cross(a))
	var b_t := Basis(f_t, a_t, f_t.cross(a_t))
	var rh: Basis = b_t * b_rest.inverse()
	var q_hand := rh.get_rotation_quaternion()

	var w_t := pole_t - rh * ((g["pole_origin"] as Vector3) - hand_r)
	var d := w_t - S
	var dist := clampf(d.length(), absf(l1 - l2) + 1e-3, (l1 + l2) * 0.995)
	var dir := d.normalized()
	var aa := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - aa * aa, 0.0))
	var pv := elbow_hint - dir * elbow_hint.dot(dir)
	pv = pv.normalized()
	var elbow := S + dir * aa + pv * h
	var wrist := S + dir * dist

	var q_arm := Quaternion(d1r.normalized(), (elbow - S).normalized())
	var fdir := (wrist - elbow).normalized()
	var q_fore0 := Quaternion(d2r.normalized(), fdir)
	# chia nửa phần xoắn (forearm -> hand) lên cẳng tay để cổ tay không bị xoắn như kẹo
	var dq := q_hand * q_fore0.inverse()
	var v := Vector3(dq.x, dq.y, dq.z)
	var tv := fdir * v.dot(fdir)
	var tw := Quaternion(tv.x, tv.y, tv.z, dq.w)   # thành phần xoắn quanh trục cẳng tay (swing-twist)
	var q_fore := q_fore0
	if tw.length_squared() > 1e-10:
		tw = tw.normalized()
		q_fore = Quaternion.IDENTITY.slerp(tw, 0.5) * q_fore0

	var out := {"RightArm": q_arm, "RightForeArm": q_fore, "RightHand": q_hand}
	for nm in (g["finger_phi"] as Dictionary):
		var ax: Vector3 = g["thumb_axis"] if String(nm).contains("Thumb") else a
		out[nm] = q_hand * Quaternion(ax, float(g["finger_phi"][nm]))
	out["_info"] = {"wrist": wrist, "elbow": elbow, "reach": dist / (l1 + l2), "wanted": d.length(), "l1": l1, "l2": l2}
	return out
