## Bộ dựng Cào Ba Răng 3D của Trư Bát Giới từ ảnh concept (xem build_cao_texture.py).
## Cán = mesh TIỆN (lathe) theo profile đo từ ảnh, texture quấn 360 độ quanh trụ.
## Đầu cào = chồng nhiều tấm cắt (cutout, alpha scissor) có độ dày, mặt phẳng chứa trục cán + hướng ngón tay.
##
## Hệ trục local của node: Y = trục cán (lên về phía đầu cào), Z = hướng bề ngang đầu cào (trùng hướng ngón tay khi nắm,
## xem ngokhong_grip.gd), X = pháp tuyến mặt đầu cào. Gốc local = ĐIỂM NẮM TAY, đáy cán ở y = -grip_below.
extends RefCounted

const PROFILE := "res://assets/characters/bat_gioi/DATA_CaoBaRang_Profile_v01.json"
const TEX_SHAFT := "res://assets/characters/bat_gioi/TEX_CaoBaRang_Shaft_v01.png"
const TEX_HEAD := "res://assets/characters/bat_gioi/TEX_CaoBaRang_Head_v01.png"

const IMG_TOP := 12.0          # hàng ảnh của đỉnh đầu cào
const IMG_BOTTOM := 1512.0     # hàng ảnh của đáy cán
const SHAFT_R_M := 0.0173      # bán kính cán (m) tại chỗ nắm (bàn tay model rất nhỏ nên cán mảnh hơn ảnh) — dùng cho Grip.compute
const HEAD_W_K := 0.85         # thu hẹp bề ngang đầu cào so với tỉ lệ ảnh (giữ trong khung hero 300px)
const HEAD_THICK := 0.04       # độ dày đầu cào (m)
const HEAD_LAYERS := 7
const SEGS := 32


## Ghi tam giác sao cho mặt trước (Godot: thuận kim đồng hồ) hướng ra ngoài.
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


## length: tổng chiều dài (đỉnh đầu cào -> đáy cán, m); grip_below: khoảng cách từ đáy cán tới điểm nắm.
static func build(length: float, grip_below: float) -> Node3D:
	var f := FileAccess.open(PROFILE, FileAccess.READ)
	assert(f != null, "Thiếu " + PROFILE + " — chạy tools/build_cao_texture.py")
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var rad: Array = d["radius_px"]
	var rows := int(d["shaft_rows"])
	var y0 := float(d["shaft_y0"])
	var shaft_px := float(d["shaft_r_px"])
	var hb: Array = d["head_bbox"]

	var s := length / (IMG_BOTTOM - IMG_TOP)             # m / px (dọc)
	var rk := SHAFT_R_M / (shaft_px * s)                 # hệ số thu bề ngang cán
	var top_y := length - grip_below

	# --- chọn vòng giữ lại ---
	var keep: Array = []
	var last := 0
	for j in rows:
		var k := j == 0 or j == rows - 1
		if not k:
			k = absf(float(rad[j]) - float(rad[last])) >= 1.5 or j - last >= 150
		if k:
			keep.append(j)
			last = j
	var nr := keep.size()
	var hs := PackedFloat32Array()
	var rs := PackedFloat32Array()
	for j in keep:
		hs.append(top_y - (y0 + float(j) + 0.5 - IMG_TOP) * s)
		rs.append(float(rad[j]) * s * rk)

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
	# nắp đáy (nắp trên nằm trong đầu cào)
	var ri := nr - 1
	var cp := PackedVector3Array()
	var cn := PackedVector3Array()
	var cu := PackedVector2Array()
	var v2 := (float(keep[ri]) + 0.5) / float(rows)
	cp.append(Vector3(0, hs[ri], 0))
	cn.append(Vector3(0, -1, 0))
	cu.append(Vector2(0.5, v2))
	for k in SEGS + 1:
		cp.append(P[ri * w + k])
		cn.append(Vector3(0, -1, 0))
		cu.append(Vector2(float(k) / float(SEGS), v2))
	for k in SEGS:
		_emit(st, cp, cn, cu, 0, k + 1, k + 2)

	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.albedo_texture = load(TEX_SHAFT)
	shaft_mat.roughness = 0.5
	shaft_mat.metallic = 0.1
	shaft_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mesh := st.commit()
	mesh.surface_set_material(0, shaft_mat)

	var root := Node3D.new()
	root.name = "CaoBaRang"
	var body := MeshInstance3D.new()
	body.name = "Can"
	body.mesh = mesh
	root.add_child(body)

	# --- đầu cào: chồng tấm cắt, mặt phẳng (Z, Y), pháp tuyến X ---
	var hx0 := float(hb[0])
	var hy0 := float(hb[1])
	var hx1 := float(hb[2])
	var hy1 := float(hb[3])
	var head_w := (hx1 - hx0) * s * HEAD_W_K
	var head_h := (hy1 - hy0) * s
	var head_cy := top_y - ((hy0 + hy1) * 0.5 - IMG_TOP) * s
	var head_tex: Texture2D = load(TEX_HEAD)
	var head_root := Node3D.new()
	head_root.name = "DauCao"
	head_root.position = Vector3(0, head_cy, 0)
	root.add_child(head_root)
	for li in HEAD_LAYERS:
		var t := float(li) / float(HEAD_LAYERS - 1)          # 0..1 trước -> sau
		var m := StandardMaterial3D.new()
		m.albedo_texture = head_tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.5
		m.metallic = 0.1
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var inner := li != 0 and li != HEAD_LAYERS - 1
		if inner:
			m.albedo_color = Color(0.62, 0.45, 0.4)               # lớp giữa tối hơn -> cạnh dày nhìn như thân kim loại/gỗ
		var q := QuadMesh.new()
		q.size = Vector2(head_w, head_h)
		var mi := MeshInstance3D.new()
		mi.name = "Lop_%d" % li
		mi.mesh = q
		mi.material_override = m
		mi.rotation_degrees = Vector3(0, -90, 0)                 # pháp tuyến quad +Z -> +X? (-90° quanh Y: +Z -> -X); chiều bề ngang -> +Z
		mi.position = Vector3(HEAD_THICK * (0.5 - t), 0, 0)
		head_root.add_child(mi)

	root.set_meta("length", length)
	root.set_meta("top_y", top_y)
	root.set_meta("bottom_y", top_y - length)
	root.set_meta("shaft_r", SHAFT_R_M)
	root.set_meta("head_w", head_w)
	root.set_meta("head_h", head_h)
	root.set_meta("head_cy", head_cy)
	return root


## Gán owner cho toàn bộ cây con (để pack vào PackedScene).
static func set_owner_recursive(node: Node, owner_: Node) -> void:
	for c in node.get_children():
		c.owner = owner_
		set_owner_recursive(c, owner_)
