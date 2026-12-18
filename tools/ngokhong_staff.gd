## Bộ dựng Gậy Như Ý 3D từ ảnh concept (dùng chung cho build scene + render).
## Thân gậy = mesh TIỆN (lathe) theo profile đo từ ảnh, texture là ảnh concept quấn quanh trụ
## (xem build_staff_texture.py). Kẹp + điện thoại + đèn ring light dựng bằng khối cơ bản.
##
## Hệ trục local của node gậy: Y = trục gậy (lên), +Z = hướng mặt trước (điện thoại quay về phía này),
## +X = phía cánh tay kẹp điện thoại. Gốc local = ĐIỂM NẮM TAY, đáy gậy ở y = -grip_below.
extends RefCounted

const PROFILE := "res://assets/characters/ngo_khong/DATA_GayNhuY_Profile_v01.json"
const TEX := "res://assets/characters/ngo_khong/TEX_GayNhuY_BaseColor_v01.png"

const BASE_LEN := 0.95        # chiều dài gậy (m) khi không kéo giãn = đúng tỉ lệ ảnh concept
const RADIAL_K := 0.55        # thu nhỏ bề ngang (bàn tay model rất nhỏ nên gậy phải mảnh hơn ảnh)
const PHONE_K := 0.8          # tỉ lệ cụm kẹp/điện thoại so với tỉ lệ dọc của gậy
const SHAFT_R_M := 0.01726    # bán kính thân gậy (m) = 53.5 px * BASE_LEN/1620 * RADIAL_K; dùng để tính độ nắm
const SEGS := 32
const STRETCH_FROM := 150     # chỉ kéo giãn đoạn thân trơn nằm dưới seam >= số hàng này

# Không dùng đen thuần theo art direction.
const C_GOLD := Color("f2b01e")
const C_BROWN := Color("7a4524")
const C_SCREEN := Color("1d1a2e")


static func _mat(c: Color, metal := 0.0, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


static func _add(parent: Node3D, nm: String, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, nm: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _add(parent, nm, b, mat, pos)


static func _cyl(parent: Node3D, nm: String, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	return _add(parent, nm, c, mat, pos)


## Ghi tam giác sao cho mặt trước (theo quy ước Godot: thuận kim đồng hồ) hướng ra ngoài.
static func _emit(st: SurfaceTool, P: PackedVector3Array, N: PackedVector3Array, U: PackedVector2Array, a: int, b: int, c: int) -> void:
	var cr := (P[b] - P[a]).cross(P[c] - P[a])
	if cr.length_squared() < 1e-16:
		return
	if cr.dot(N[a] + N[b] + N[c]) > 0.0:
		var t := b
		b = c
		c = t
	for i in [a, b, c]:
		st.set_normal(N[i])
		st.set_uv(U[i])
		st.add_vertex(P[i])


## Dựng gậy. length: chiều dài (m); grip_below: khoảng cách từ đáy gậy tới điểm nắm.
static func build(length: float, grip_below: float) -> Node3D:
	var f := FileAccess.open(PROFILE, FileAccess.READ)
	assert(f != null, "Thiếu " + PROFILE + " — chạy tools/build_staff_texture.py")
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var rad: Array = d["radius_px"]
	var rows := int(d["rows"])
	var seam := int(d["seam_row"])
	var shaft := float(d["shaft_r_px"])
	var s_px := BASE_LEN / float(rows - 1)

	# --- chiều cao từng hàng (kéo giãn chỉ thân trơn phía dưới seam) ---
	var stretchable: Array = []
	var n_str := 0
	for j in rows:
		var ok: bool = j >= seam + STRETCH_FROM and absf(float(rad[j]) - shaft) <= 1.5
		stretchable.append(ok)
		if ok:
			n_str += 1
	var extra := (length - s_px * float(rows)) / float(maxi(n_str, 1))
	var T: Array = []       # khoảng cách từ đỉnh tới tâm hàng j
	var acc := 0.0
	for j in rows:
		var p := s_px + (extra if stretchable[j] else 0.0)
		T.append(acc + p * 0.5)
		acc += p
	var total := acc
	var top_y := length - grip_below   # y local của đỉnh gậy
	var seam_t := 0.0
	for j in seam:
		seam_t += s_px + (extra if stretchable[j] else 0.0)
	var seam_h := top_y - seam_t       # y local của mối nối (tâm kẹp)

	# --- chọn vòng (ring) giữ lại ---
	var keep: Array = []
	var last := 0
	for j in rows:
		var k := j == 0 or j == rows - 1 or j == seam - 1 or j == seam
		if not k:
			k = absf(float(rad[j]) - float(rad[last])) >= 1.5 or j - last >= 150 \
				or stretchable[j] != stretchable[j - 1] or stretchable[j] != stretchable[j + 1]
		if k:
			keep.append(j)
			last = j
	var nr := keep.size()

	var hs := PackedFloat32Array()
	var rs := PackedFloat32Array()
	for j in keep:
		hs.append(top_y - float(T[j]))
		rs.append(float(rad[j]) * s_px * RADIAL_K)

	# --- đỉnh ---
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	for i in nr:
		var iu := maxi(i - 1, 0)
		var idn := mini(i + 1, nr - 1)
		var dh := hs[iu] - hs[idn]
		var slope := 0.0
		if dh > 1e-6:
			slope = -(rs[iu] - rs[idn]) / dh
		var v := (float(keep[i]) + 0.5) / float(rows)
		for k in SEGS + 1:
			var th := -PI + TAU * float(k) / float(SEGS)
			P.append(Vector3(rs[i] * sin(th), hs[i], rs[i] * cos(th)))
			N.append(Vector3(sin(th), slope, cos(th)).normalized())
			U.append(Vector2(float(k) / float(SEGS), v))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := SEGS + 1
	for i in nr - 1:
		for k in SEGS:
			var a := i * w + k
			var b := a + 1
			var c := (i + 1) * w + k
			var dd := c + 1
			_emit(st, P, N, U, a, b, c)
			_emit(st, P, N, U, b, dd, c)

	# --- nắp trên/dưới ---
	for cap in 2:
		var ri := 0 if cap == 0 else nr - 1
		var ny := 1.0 if cap == 0 else -1.0
		var cp := PackedVector3Array()
		var cn := PackedVector3Array()
		var cu := PackedVector2Array()
		var v2 := (float(keep[ri]) + 0.5) / float(rows)
		cp.append(Vector3(0, hs[ri], 0))
		cn.append(Vector3(0, ny, 0))
		cu.append(Vector2(0.5, v2))
		for k in SEGS + 1:
			cp.append(P[ri * w + k])
			cn.append(Vector3(0, ny, 0))
			cu.append(Vector2(float(k) / float(SEGS), v2))
		for k in SEGS:
			_emit(st, cp, cn, cu, 0, k + 1, k + 2)

	var tex_mat := StandardMaterial3D.new()
	tex_mat.albedo_texture = load(TEX)
	tex_mat.roughness = 0.5
	tex_mat.metallic = 0.1
	tex_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mesh := st.commit()
	mesh.surface_set_material(0, tex_mat)

	var root := Node3D.new()
	root.name = "GayNhuY"
	var body := MeshInstance3D.new()
	body.name = "Than"
	body.mesh = mesh
	root.add_child(body)

	# --- cụm kẹp + điện thoại + ring light (đơn vị ảnh concept: px; dy dương = LÊN trên mối nối) ---
	var u := s_px * PHONE_K
	var brown := _mat(C_BROWN, 0.1, 0.55)
	var gold := _mat(C_GOLD, 0.45, 0.35)
	var shaft_m := shaft * s_px * RADIAL_K
	var clamp_r := shaft_m * 1.5
	var pt := func(x: float, dy: float, z: float = 0.0) -> Vector3:
		return Vector3(x * u, seam_h + dy * u, z * u)

	_cyl(root, "Kep_Vong", clamp_r, 80.0 * u, Vector3(0, seam_h, 0), brown)
	var knob := SphereMesh.new()
	knob.radius = 20.0 * u
	knob.height = 40.0 * u
	knob.radial_segments = 16
	knob.rings = 8
	var kx := 25.0 * u
	_add(root, "Kep_Nut", knob, gold, Vector3(kx, seam_h + 7.0 * u, sqrt(maxf(clamp_r * clamp_r - kx * kx, 0.0)) + 8.0 * u))
	_box(root, "Kep_Can", Vector3(168.0 * u, 28.0 * u, 28.0 * u), pt.call(84.0, -23.0), brown)
	_box(root, "DT_Than", Vector3(145.0, 205.0, 34.0) * u, pt.call(165.0, 100.0), gold)
	var screen := _mat(C_SCREEN, 0.3, 0.12)
	_box(root, "DT_ManHinh", Vector3(121.0, 181.0, 1.4) * u, pt.call(165.0, 100.0, 17.6), screen)
	_box(root, "DT_Kep_Trai", Vector3(16.0, 80.0, 38.0) * u, pt.call(89.0, 77.0), brown)
	_box(root, "DT_Kep_Phai", Vector3(16.0, 80.0, 38.0) * u, pt.call(236.0, 77.0), brown)
	_cyl(root, "Den_Tru", 8.0 * u, 36.0 * u, pt.call(174.0, 212.0), gold)

	var torus := TorusMesh.new()
	torus.inner_radius = 22.0 * u
	torus.outer_radius = 63.0 * u
	torus.rings = 32
	torus.ring_segments = 12
	var glow := _mat(Color("fffaf0"), 0.0, 0.3)
	glow.emission_enabled = true
	glow.emission = Color("fff6e0")
	glow.emission_energy_multiplier = 1.6
	var ring := _add(root, "Den_Ring", torus, glow, pt.call(174.0, 287.0))
	ring.rotation_degrees = Vector3(90, 0, 0)   # trục vòng song song +Z => mặt đèn quay ra trước

	root.set_meta("length", total)
	root.set_meta("top_y", top_y)
	root.set_meta("bottom_y", top_y - total)
	root.set_meta("seam_y", seam_h)
	root.set_meta("shaft_r", shaft_m)
	root.set_meta("rings", nr)
	return root


## Gán owner cho toàn bộ cây con (để pack vào PackedScene).
static func set_owner_recursive(node: Node, owner_: Node) -> void:
	for c in node.get_children():
		c.owner = owner_
		set_owner_recursive(c, owner_)
