## Tư thế Đường Tăng HAI TAY CẦM PHÁP BẢO đưa trước mặt, vừa chạy vừa nhìn.
## Mọi tính toán trong không gian skeleton (X = trước, Y = lên, Z = phải).
##
## Pháp bảo gắn cứng vào xương Spine2 (BoneAttachment3D) nên nhún theo thân; hai tay IK tới MẶT SAU tablet, sát hai mép bên,
## lòng bàn tay áp mặt sau, ngón chỉ vào trong. Vì vai nằm cứng trên Spine2 nên bài toán IK là hằng số trong hệ Spine2.
##
## Khung bàn tay (lấy ở rest): f = hướng ngón tay, a = trục khớp đốt ngón (trỏ - út), n = pháp tuyến lòng bàn tay
## (quy ước n = s*(f x a), a = s*(n x f)); s chọn sao cho lòng bàn tay rest quay vào thân.
extends RefCounted

const Pb = preload("res://tools/phapbao.gd")
const P := "mixamorig_"

# Tư thế tablet khi nhân vật đứng rest. Lúc chạy Spine2 chúc về trước ~8° nên TILT cộng thêm LEAN_COMP để khi chạy
# màn hình nghiêng đúng như mong muốn (VIEW_TILT).
const VIEW_TILT_DEG := 24.0         # mép trên của tablet ngả ra xa người một góc này so với phương thẳng đứng (lúc chạy)
const LEAN_COMP_DEG := 8.0
const YAW_DEG := 12.0               # xoay mặt sau về phía camera (bên phải nhân vật) để nhìn thấy bề ngang
const CENTER := Vector3(0.17, 0.53, 0.0)

const PALM_X := 0.062               # tâm lòng bàn tay cách tâm tablet theo bề ngang (m)
const PALM_Y := -0.02               # và theo chiều cao (âm = nửa dưới)
const FINGER_UP_DEG := 14.0         # ngón chếch lên một chút
const PALM_FRAC := 0.55             # tâm lòng bàn tay nằm cách cổ tay 55% đoạn cổ tay -> đốt gốc ngón giữa
const PALM_OFF := 0.007             # tâm lòng bàn tay cách trục xương theo pháp tuyến (độ dày thịt bàn tay)

const FINGER_CURL := [10.0, 26.0, 40.0]       # góc cuộn TÍCH LUỸ của đốt 1,2,3 (độ), ngón nằm áp mặt sau
const THUMB_CURL := [-12.0, -20.0, -26.0]     # ngón cái vòng qua mép sang mặt trước

const FINGERS := ["Index", "Middle", "Ring", "Pinky"]


static func _p(sk: Skeleton3D, nm: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(P + nm)).origin


static func _has(sk: Skeleton3D, nm: String) -> bool:
	return sk.find_bone(P + nm) >= 0


## Tablet ở rest, không gian skeleton. Cột Basis: X = bề ngang (phải khi nhìn vào màn hình), Y = lên mặt tablet, Z = pháp tuyến màn hình.
static func tablet_rest_xf() -> Transform3D:
	var phi := deg_to_rad(VIEW_TILT_DEG + LEAN_COMP_DEG)
	var u := Vector3(sin(phi), cos(phi), 0)
	var nf := Vector3(-cos(phi), sin(phi), 0)        # màn hình hướng về mắt: lùi + lên
	var w := Vector3(0, 0, 1)
	var ry := Basis(Vector3.UP, deg_to_rad(-YAW_DEG))
	return Transform3D(Basis(ry * w, ry * u, ry * nf), CENTER)


## Transform cục bộ của node PhapBao (con BoneAttachment3D ở Spine2) để tablet nằm đúng tư thế rest.
static func attach_local(sk: Skeleton3D, sk_world: Transform3D) -> Transform3D:
	var bone_world: Transform3D = sk_world * _orth(sk.get_bone_global_rest(sk.find_bone(P + "Spine2")))
	return bone_world.affine_inverse() * (sk_world * tablet_rest_xf())


static func _orth(t: Transform3D) -> Transform3D:
	return Transform3D(t.basis.orthonormalized(), t.origin)


## Tablet theo chuyển động Spine2 tại một khung (pose = Transform3D của Spine2 trong skeleton, chưa cộng độ nâng hông).
static func tablet_at(sk: Skeleton3D, spine2_pose: Transform3D) -> Transform3D:
	var rest := _orth(sk.get_bone_global_rest(sk.find_bone(P + "Spine2")))
	return spine2_pose * rest.affine_inverse() * tablet_rest_xf()


## Khung bàn tay + kích thước đoạn xương ở rest. side = "Left" | "Right".
static func hand_frame(sk: Skeleton3D, side: String) -> Dictionary:
	var sg := 1.0 if side == "Right" else -1.0
	var hand := _p(sk, side + "Hand")
	var idx1 := _p(sk, side + "HandIndex1")
	var pin1 := _p(sk, side + "HandPinky1")
	var m1 := _p(sk, side + "HandMiddle1")
	var m3 := _p(sk, side + "HandMiddle3")
	var f_raw := (m3 - hand).normalized()
	var kn := idx1 - pin1
	var a := (kn - f_raw * kn.dot(f_raw)).normalized()
	var f := (f_raw - a * f_raw.dot(a)).normalized()
	var c := f.cross(a)
	# a trỏ về phía ngón cái. Giải phẫu: tay phải, lòng bàn tay quay về người xem, ngón tay lên => ngón cái bên phải
	# => n = a x f = -(f x a) (s = -1); tay trái đối xứng (s = +1). Khớp với Ngộ Không: tay phải có n.z < 0.
	var s := -sg
	var n := c * s
	return {"f": f, "a": a, "n": n, "s": s, "sg": sg, "hand": hand, "palm_len": (m1 - hand).length()}


## IK một tay tới tablet T (transform tablet tại khung này), vai tại S.
## Trả {tên xương (không tiền tố): Quaternion tuyệt đối} cho Arm, ForeArm, Hand + ngón; "_info": {wrist, elbow, reach}.
static func solve_arm(sk: Skeleton3D, side: String, hf: Dictionary, S: Vector3, T: Transform3D) -> Dictionary:
	var sg: float = hf["sg"]
	var s: float = hf["s"]
	var f: Vector3 = hf["f"]
	var a: Vector3 = hf["a"]
	var n: Vector3 = hf["n"]
	var hand_r: Vector3 = hf["hand"]
	var arm_r := _p(sk, side + "Arm")
	var fore_r := _p(sk, side + "ForeArm")
	var d1r := fore_r - arm_r
	var d2r := hand_r - fore_r
	var l1 := d1r.length()
	var l2 := d2r.length()

	var w := T.basis.x.normalized()
	var u := T.basis.y.normalized()
	var nf := T.basis.z.normalized()
	var pc := T.origin + w * (sg * PALM_X) + u * PALM_Y - nf * (Pb.T * 0.5 + 0.001)
	var up := deg_to_rad(FINGER_UP_DEG)
	var f_t := (-sg * w * cos(up) + u * sin(up)).normalized()
	var n_t := nf
	var a_t := (s * n_t.cross(f_t)).normalized()
	f_t = (s * a_t.cross(n_t)).normalized()          # trực chuẩn hoá (a x n cùng chiều f)
	var b_rest := Basis(f, a, f.cross(a))
	var b_t := Basis(f_t, a_t, f_t.cross(a_t))
	var rh: Basis = b_t * b_rest.inverse()
	var q_hand := rh.get_rotation_quaternion()

	var palm_rest := f * (float(hf["palm_len"]) * PALM_FRAC) + n * PALM_OFF
	var wrist_t := pc - rh * palm_rest
	var d := wrist_t - S
	var dist := clampf(d.length(), absf(l1 - l2) + 1e-3, (l1 + l2) * 0.995)
	var dir := d.normalized()
	var aa := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - aa * aa, 0.0))
	var hint := Vector3(-0.25, -1.0, sg * 0.75)
	var pv := (hint - dir * hint.dot(dir)).normalized()
	var elbow := S + dir * aa + pv * h
	var wrist := S + dir * dist

	var q_arm := Quaternion(d1r.normalized(), (elbow - S).normalized())
	var fdir := (wrist - elbow).normalized()
	var q_fore0 := Quaternion(d2r.normalized(), fdir)
	# chia nửa phần xoắn (cẳng tay -> bàn tay) lên cẳng tay để cổ tay không xoắn như kẹo
	var dq := q_hand * q_fore0.inverse()
	var v := Vector3(dq.x, dq.y, dq.z)
	var tv := fdir * v.dot(fdir)
	var tw := Quaternion(tv.x, tv.y, tv.z, dq.w)
	var q_fore := q_fore0
	if tw.length_squared() > 1e-10:
		q_fore = Quaternion.IDENTITY.slerp(tw.normalized(), 0.5) * q_fore0

	var out := {side + "Arm": q_arm, side + "ForeArm": q_fore, side + "Hand": q_hand}
	for fg in FINGERS:
		for j in 3:
			var nm := "%sHand%s%d" % [side, fg, j + 1]
			if not _has(sk, nm):
				continue
			out[nm] = q_hand * Quaternion(a, -s * deg_to_rad(float(FINGER_CURL[j])))
	var t1 := _p(sk, side + "HandThumb1")
	var t3 := _p(sk, side + "HandThumb3")
	var k := n.cross((t3 - t1).normalized()).normalized()
	for j in 3:
		var nm2 := "%sHandThumb%d" % [side, j + 1]
		if _has(sk, nm2):
			out[nm2] = q_hand * Quaternion(k, deg_to_rad(float(THUMB_CURL[j])))
	out["_info"] = {"wrist": wrist, "elbow": elbow, "reach": dist / (l1 + l2), "wanted": d.length(), "l1": l1, "l2": l2, "pc": pc}
	return out
