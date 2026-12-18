## Bộ dựng "Pháp Bảo" của Đường Tăng: tablet vàng màn hình hoa sen + vương miện sen + tua rua đỏ (từ ảnh concept).
## Texture/profile do tools/build_phapbao_texture.py sinh ra.
##
## Hệ trục local: gốc = TÂM KHUNG tablet, +X = bên phải khi nhìn vào màn hình, +Y = lên, +Z = pháp tuyến mặt MÀN HÌNH (mặt trước).
## Cấu tạo: tấm vàng dày T (viền bo góc) + 2 tấm decal (mặt trước / mặt sau) cắt theo alpha (vương miện sen và tua rua
## là phần của decal phẳng nên chỉ cần 2 quad). Mặt sau là ảnh đã lật gương, ruột màn hình thay bằng vàng tấm.
extends RefCounted

const PROFILE := "res://assets/characters/duong_tang/DATA_PhapBao_Profile_v01.json"
const TEX_FRONT := "res://assets/characters/duong_tang/TEX_PhapBao_Front_v01.png"
const TEX_BACK := "res://assets/characters/duong_tang/TEX_PhapBao_Back_v01.png"

const W := 0.17            # bề ngang khung (m). Tay Đường Tăng rất ngắn (với tối đa ~0.175 m) nên tablet phải nhỏ
const T := 0.012           # độ dày (m)
const INSET := 0.004       # thu nhỏ thân tấm so với khung để mép tấm không lòi ra ngoài decal ở 4 góc bo
const EPS := 0.0004        # decal nổi lên khỏi mặt tấm
const CORNER_SEGS := 8
const C_RIM := Color("d99a14")   # vàng đậm, không dùng đen thuần theo art direction


## Chiều cao khung (m) theo tỉ lệ ảnh concept.
static func frame_height() -> float:
	var d := _profile()
	var fp: Array = d["frame_px"]
	return W * (float(fp[3]) - float(fp[1])) / (float(fp[2]) - float(fp[0]))


static func _profile() -> Dictionary:
	var f := FileAccess.open(PROFILE, FileAccess.READ)
	assert(f != null, "Thiếu " + PROFILE + " — chạy tools/build_phapbao_texture.py")
	return JSON.parse_string(f.get_as_text())


static func _decal_mat(tex_path: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load(tex_path)
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.45
	m.metallic = 0.0
	# pháp bảo hơi tự phát sáng để nổi giữa nền tím/vàng của màn hình chính
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.3
	return m


static func _quad(st: SurfaceTool, tw: float, th: float, cx: float, cy: float, mpp: float, z: float, back: bool) -> void:
	var nrm := Vector3(0, 0, -1.0 if back else 1.0)
	var xs := [0.0, tw, tw, 0.0]
	var ys := [0.0, 0.0, th, th]
	var P := PackedVector3Array()
	var U := PackedVector2Array()
	for i in 4:
		var x := (float(xs[i]) - cx) * mpp
		if back:
			x = -x      # nhìn từ phía sau, bên trái người xem là +X của tablet
		P.append(Vector3(x, -(float(ys[i]) - cy) * mpp, z))
		U.append(Vector2(float(xs[i]) / tw, float(ys[i]) / th))
	for tri in [[0, 1, 2], [0, 2, 3]]:
		for i in tri:
			st.set_normal(nrm)
			st.set_uv(U[i])
			st.add_vertex(P[i])


static func _rounded_rect(hw: float, hh: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var centers := [Vector2(hw - r, hh - r), Vector2(-hw + r, hh - r), Vector2(-hw + r, -hh + r), Vector2(hw - r, -hh + r)]
	for c in 4:
		for k in CORNER_SEGS + 1:
			var a := PI * 0.5 * (float(c) + float(k) / float(CORNER_SEGS))
			pts.append((centers[c] as Vector2) + Vector2(cos(a), sin(a)) * r)
	return pts


static func _body_mesh(hw: float, hh: float, r: float) -> ArrayMesh:
	var poly := _rounded_rect(hw, hh, r)           # ngược chiều kim đồng hồ khi nhìn từ +Z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zf := T * 0.5
	var zb := -T * 0.5
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var e := (b - a).normalized()
		var nr := Vector3(e.y, -e.x, 0)             # pháp tuyến hướng ra ngoài
		var va := Vector3(a.x, a.y, zf)
		var vb := Vector3(b.x, b.y, zf)
		var vc := Vector3(b.x, b.y, zb)
		var vd := Vector3(a.x, a.y, zb)
		for v in [va, vb, vc, va, vc, vd]:
			st.set_normal(nr)
			st.add_vertex(v)
	var tri := Geometry2D.triangulate_polygon(poly)
	for side in 2:
		var z := zf if side == 0 else zb
		var nz := Vector3(0, 0, 1.0 if side == 0 else -1.0)
		for i in tri:
			st.set_normal(nz)
			st.add_vertex(Vector3(poly[i].x, poly[i].y, z))
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = C_RIM
	m.metallic = 0.15
	m.roughness = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, m)
	return mesh


## Dựng node "PhapBao" (Node3D, gốc ở tâm khung, +Z = mặt màn hình).
static func build() -> Node3D:
	var d := _profile()
	var fp: Array = d["frame_px"]
	var tw := float(d["tex_w"])
	var th := float(d["tex_h"])
	var mpp := W / (float(fp[2]) - float(fp[0]))
	var cx := (float(fp[0]) + float(fp[2])) * 0.5
	var cy := (float(fp[1]) + float(fp[3])) * 0.5
	var hh := frame_height() * 0.5
	var root := Node3D.new()
	root.name = "PhapBao"

	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _body_mesh(W * 0.5 - INSET, hh - INSET, float(d["corner_r_px"]) * mpp)
	root.add_child(body)

	for side in 2:
		var back := side == 1
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad(st, tw, th, cx, cy, mpp, (T * 0.5 + EPS) * (-1.0 if back else 1.0), back)
		var mesh := st.commit()
		mesh.surface_set_material(0, _decal_mat(TEX_BACK if back else TEX_FRONT))
		var mi := MeshInstance3D.new()
		mi.name = "Back" if back else "Front"
		mi.mesh = mesh
		root.add_child(mi)
	return root


static func set_owner_recursive(n: Node, owner: Node) -> void:
	for c in n.get_children():
		c.owner = owner
		set_owner_recursive(c, owner)
