## Bộ dựng "Cặp Đeo" của Bát Giới: balo giao hàng cam-vàng (từ ảnh concept) + tay cầm + hai quai đeo vai.
## Texture do tools/build_capdeo_texture.py sinh ra (assets/characters/bat_gioi/TEX_CapDeo_*_v01.png).
##
## Mọi toạ độ ở KHÔNG GIAN SKELETON lúc rest (X = trước, Y = lên, Z = phải, mét), node trả về có gốc = gốc skeleton.
## Cặp gắn cứng vào xương Spine2 qua BoneAttachment3D: đặt node.transform = (Spine2 rest).affine_inverse() (xem attach_local()).
## Cặp nằm sau lưng, dưới mũ trùm hoodie; quai vắt qua vai, trượt xuống ngực và chui vào gấu áo khoác (y = STRAP_END_Y).
extends RefCounted

const TEX_BACK := "res://assets/characters/bat_gioi/TEX_CapDeo_Back_v01.png"
const TEX_SIDE := "res://assets/characters/bat_gioi/TEX_CapDeo_Side_v01.png"
const TEX_STRAP := "res://assets/characters/bat_gioi/TEX_CapDeo_Strap_v01.png"
const PROFILE := "res://assets/characters/bat_gioi/DATA_CapDeo_Profile_v01.json"

# Thân cặp: tâm, kích thước (X = bề dày, Y = cao, Z = ngang). Mặt trước (sát lưng) hơi lún vào áo khoác (lưng áo ~ x = -0.112).
const CENTER := Vector3(-0.145, 0.442, 0.0)
const SIZE := Vector3(0.100, 0.175, 0.175)
const CORNER_R := 0.016
const CORNER_SEGS := 6
const EPS := 0.0006                 # decal nổi lên khỏi mặt cặp

const HANDLE_HALF_W := 0.058        # nửa bề ngang tay cầm (Z)
const HANDLE_RISE := 0.040          # cao hơn nắp
const HANDLE_BAND := 0.030          # bản rộng dây (X)
const HANDLE_THICK := 0.011
const STRAP_W := 0.030
const STRAP_T := 0.007
const STRAP_LIFT := 0.005           # quai nổi lên khỏi bề mặt áo
const STRAP_SEGS := 10              # chia nhỏ mỗi đoạn giữa hai điểm điều khiển
const STRAP_PERIOD := 0.20          # chiều dài quai ứng với 1 lần lặp texture (m)

const C_YELLOW := Color("fcc701")
const C_ORANGE := Color("fd6623")

# Điểm điều khiển quai PHẢI (Z > 0), mỗi điểm = [vị trí, pháp tuyến hướng ra ngoài]. Quai trái lấy đối xứng qua Z.
const STRAP_PTS := [
	[Vector3(-0.198, 0.505, 0.066), Vector3(-1.0, 0.0, 0.0)],     # gốc quai: mép trên mặt lưng cặp
	[Vector3(-0.172, 0.575, 0.074), Vector3(-0.95, 0.30, 0.0)],   # vắt qua mũ trùm
	[Vector3(-0.125, 0.655, 0.078), Vector3(-0.45, 0.89, 0.0)],
	[Vector3(-0.030, 0.700, 0.080), Vector3(0.0, 1.0, 0.1)],      # đỉnh vai
	[Vector3(0.055, 0.680, 0.082), Vector3(0.45, 0.89, 0.1)],
	[Vector3(0.115, 0.625, 0.083), Vector3(0.9, 0.42, 0.1)],
	[Vector3(0.150, 0.550, 0.082), Vector3(1.0, 0.12, 0.1)],
	[Vector3(0.167, 0.470, 0.082), Vector3(1.0, 0.0, 0.1)],
	[Vector3(0.172, 0.405, 0.082), Vector3(1.0, 0.0, 0.1)],       # chui vào gấu áo khoác
]


static func _tex_mat(path: String, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.roughness = rough
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	for tri in [[a, ua, b, ub, c, uc], [a, ua, c, uc, d, ud]]:
		for k in 3:
			st.set_normal(n)
			st.set_uv(tri[k * 2 + 1])
			st.add_vertex(tri[k * 2])


## Thân cặp: hộp bo góc (tiết diện XY bo tròn, đùn theo Z). Hai mặt hông (±Z) dùng texture hông; chu vi (trên/dưới/lưng/trước) tô cam,
## decal mặt lưng đè lên sau.
static func _body_mesh() -> ArrayMesh:
	var h := SIZE * 0.5
	var xb := CENTER.x - h.x       # mặt lưng (xa người nhất)
	var yt := CENTER.y + h.y
	var zl := CENTER.z - h.z
	var zr := CENTER.z + h.z
	var poly := PackedVector2Array()          # tâm (CENTER.x, CENTER.y), ngược chiều kim đồng hồ khi nhìn từ +Z
	var centers := [Vector2(h.x - CORNER_R, h.y - CORNER_R), Vector2(-h.x + CORNER_R, h.y - CORNER_R),
		Vector2(-h.x + CORNER_R, -h.y + CORNER_R), Vector2(h.x - CORNER_R, -h.y + CORNER_R)]
	for ci in 4:
		for k in CORNER_SEGS + 1:
			var a := PI * 0.5 * (float(ci) + float(k) / float(CORNER_SEGS))
			poly.append((centers[ci] as Vector2) + Vector2(cos(a), sin(a)) * CORNER_R)
	var n := poly.size()
	var P := func(q: Vector2, z: float) -> Vector3: return Vector3(CENTER.x + q.x, CENTER.y + q.y, z)

	var caps := SurfaceTool.new()
	caps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(poly)
	for sd in 2:
		var z := zr if sd == 1 else zl
		var nz := Vector3(0, 0, 1.0 if sd == 1 else -1.0)
		for i in tri:
			var q: Vector2 = poly[i]
			var pv: Vector3 = P.call(q, z)
			caps.set_normal(nz)
			# u: lưng (xb) -> trước (xf); v: trên (0) -> dưới (1). Hông trái lật u để chữ/hoạ tiết không bị đảo
			var u := (pv.x - xb) / SIZE.x
			caps.set_uv(Vector2(u if sd == 1 else 1.0 - u, (yt - pv.y) / SIZE.y))
			caps.add_vertex(pv)
	var mesh := caps.commit()
	mesh.surface_set_material(0, _tex_mat(TEX_SIDE))

	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var e := (b - a).normalized()
		var nr := Vector3(e.y, -e.x, 0)
		var va: Vector3 = P.call(a, zr)
		var vb: Vector3 = P.call(b, zr)
		var vc: Vector3 = P.call(b, zl)
		var vd: Vector3 = P.call(a, zl)
		for v in [va, vb, vc, va, vc, vd]:
			rim.set_normal(nr)
			rim.add_vertex(v)
	rim.commit(mesh)
	mesh.surface_set_material(1, _flat_mat(C_ORANGE))
	return mesh


## Decal mặt lưng: ảnh nhìn từ phía sau (u tăng theo +Z), nền trong suốt.
static func _back_decal() -> ArrayMesh:
	var h := SIZE * 0.5
	var x := CENTER.x - h.x - EPS
	var yt := CENTER.y + h.y
	var yb := CENTER.y - h.y
	var zl := CENTER.z - h.z
	var zr := CENTER.z + h.z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, Vector3(x, yt, zl), Vector3(x, yt, zr), Vector3(x, yb, zr), Vector3(x, yb, zl), Vector3(-1, 0, 0),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var mesh := st.commit()
	var m := _tex_mat(TEX_BACK, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mesh.surface_set_material(0, m)
	return mesh


## Quét một tiết diện chữ nhật (rộng w theo hướng "ngang", dày t theo pháp tuyến) dọc đường cong; trả về ArrayMesh.
## pts/nrm cùng độ dài; nrm = hướng ra ngoài của mặt quai.
static func _ribbon(pts: PackedVector3Array, nrm: PackedVector3Array, w: float, t: float, mat: Material, uv_period: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var L := PackedVector3Array()    # cạnh trái/phải của mặt ngoài
	var R := PackedVector3Array()
	var Li := PackedVector3Array()   # mặt trong (sát áo)
	var Ri := PackedVector3Array()
	var N := PackedVector3Array()
	var vs := PackedFloat32Array()
	var dist := 0.0
	for i in n:
		var tan: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nn := (nrm[i] - tan * nrm[i].dot(tan)).normalized()
		var side := tan.cross(nn).normalized()
		L.append(pts[i] - side * w * 0.5 + nn * t * 0.5)
		R.append(pts[i] + side * w * 0.5 + nn * t * 0.5)
		Li.append(pts[i] - side * w * 0.5 - nn * t * 0.5)
		Ri.append(pts[i] + side * w * 0.5 - nn * t * 0.5)
		N.append(nn)
		if i > 0:
			dist += pts[i].distance_to(pts[i - 1])
		vs.append(dist / uv_period)
	for i in n - 1:
		var j := i + 1
		# mặt ngoài
		_quad(st, L[i], R[i], R[j], L[j], (N[i] + N[j]).normalized(),
			Vector2(0, vs[i]), Vector2(1, vs[i]), Vector2(1, vs[j]), Vector2(0, vs[j]))
		# hai cạnh (dùng chung texture, cạnh hẹp nên không đáng kể)
		_quad(st, Li[i], L[i], L[j], Li[j], -(R[i] - L[i]).normalized(),
			Vector2(0, vs[i]), Vector2(0.1, vs[i]), Vector2(0.1, vs[j]), Vector2(0, vs[j]))
		_quad(st, R[i], Ri[i], Ri[j], R[j], (R[i] - L[i]).normalized(),
			Vector2(0.9, vs[i]), Vector2(1, vs[i]), Vector2(1, vs[j]), Vector2(0.9, vs[j]))
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## Đường cong mịn qua các điểm điều khiển (có mirror theo Z nếu left).
static func _strap_curve(left: bool) -> Array:
	var cp: Array = []
	var cn: Array = []
	for e in STRAP_PTS:
		var p: Vector3 = e[0]
		var nrm: Vector3 = (e[1] as Vector3).normalized()
		p += nrm * STRAP_LIFT
		if left:
			p.z = -p.z
			nrm.z = -nrm.z
		cp.append(p)
		cn.append(nrm)
	var pts := PackedVector3Array()
	var nrm_out := PackedVector3Array()
	var n: int = cp.size()
	for i in n - 1:
		var p0: Vector3 = cp[maxi(i - 1, 0)]
		var p3: Vector3 = cp[mini(i + 2, n - 1)]
		var n0: Vector3 = cn[maxi(i - 1, 0)]
		var n3: Vector3 = cn[mini(i + 2, n - 1)]
		for k in STRAP_SEGS:
			var t := float(k) / float(STRAP_SEGS)
			pts.append(_catmull(p0, cp[i], cp[i + 1], p3, t))
			nrm_out.append(_catmull(n0, cn[i], cn[i + 1], n3, t).normalized())
	pts.append(cp[n - 1])
	nrm_out.append(cn[n - 1])
	return [pts, nrm_out]


static func _handle_mesh() -> ArrayMesh:
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var top := CENTER.y + SIZE.y * 0.5
	var N := 14
	for i in N + 1:
		var t := PI * float(i) / float(N)
		var z := -HANDLE_HALF_W * cos(t)
		var y := top - 0.004 + (HANDLE_RISE + 0.004) * sin(t)
		pts.append(Vector3(CENTER.x, y, z))
		# pháp tuyến hướng ra ngoài vòng cung (lên trên ở đỉnh)
		nrm.append(Vector3(0, sin(t), -cos(t)).normalized())
	# tiết diện: rộng HANDLE_BAND theo X; dùng "nrm" ngoài vòng cung, nên cạnh rộng là trục X (tan x nrm)
	return _ribbon(pts, nrm, HANDLE_BAND, HANDLE_THICK, _flat_mat(C_YELLOW), 0.2)


## Dựng node "CapDeo" (Node3D). Gốc = gốc skeleton lúc rest. Gắn vào BoneAttachment3D(Spine2) với transform = attach_local().
static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "CapDeo"

	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _body_mesh()
	root.add_child(body)

	var back := MeshInstance3D.new()
	back.name = "BackDecal"
	back.mesh = _back_decal()
	root.add_child(back)

	var handle := MeshInstance3D.new()
	handle.name = "Handle"
	handle.mesh = _handle_mesh()
	root.add_child(handle)

	var strap_mat := _tex_mat(TEX_STRAP, 0.65)
	for side in 2:
		var left := side == 0
		var cur := _strap_curve(left)
		var mi := MeshInstance3D.new()
		mi.name = "Strap_L" if left else "Strap_R"
		mi.mesh = _ribbon(cur[0], cur[1], STRAP_W, STRAP_T, strap_mat, STRAP_PERIOD)
		root.add_child(mi)
	return root


## Transform cục bộ của node CapDeo (con BoneAttachment3D ở Spine2): xương Spine2 lúc rest (trong không gian skeleton) nghịch đảo.
static func attach_local(sk: Skeleton3D, sk_world: Transform3D) -> Transform3D:
	var r := sk.get_bone_global_rest(sk.find_bone("mixamorig_Spine2"))
	var bone_world := sk_world * Transform3D(r.basis.orthonormalized(), r.origin)
	return bone_world.affine_inverse() * sk_world


static func set_owner_recursive(n: Node, owner: Node) -> void:
	for c in n.get_children():
		c.owner = owner
		set_owner_recursive(c, owner)
