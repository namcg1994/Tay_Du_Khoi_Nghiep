## Dựng scene nhân vật Bát Giới (Trư Bát Giới): GLB (rig Mixamo) + AnimationPlayer ("Run_Slow", "Pose_Front").
## + Cào Ba Răng 3D (tools/cao_ba_rang.gd, dựng từ ảnh concept) gắn vào bàn tay phải (bone attachment, giống gậy Ngộ Không).
## Dùng: godot --headless --path . --script tools/build_batgioi_scene.gd
## Đầu ra: res://assets/characters/bat_gioi/CHAR_BatGioi_v01.tscn
## Thứ tự: build_capdeo_texture.py + build_cao_texture.py -> godot --headless --path . --import -> build_batgioi_run_anim.gd -> script này.
## Cào dài/điểm nắm PHẢI KHỚP hằng CAO_LEN / CAO_GRIP_BELOW trong build_batgioi_run_anim.gd.
extends SceneTree

const Cap = preload("res://tools/capdeo.gd")
const Cao = preload("res://tools/cao_ba_rang.gd")
const Grip = preload("res://tools/ngokhong_grip.gd")

const HAND_BONE := "mixamorig_RightHand"
const CAO_LEN := 0.86
const CAO_GRIP_BELOW := 0.33

const MODEL := "res://assets/characters/bat_gioi/CHAR_BatGioi_Model_v01.glb"
const OUT := "res://assets/characters/bat_gioi/CHAR_BatGioi_v01.tscn"
const ANIMS := {
	"Run_Slow": "res://assets/characters/bat_gioi/ANIM_BatGioi_RunSlow_v01.res",
	"Pose_Front": "res://assets/characters/bat_gioi/ANIM_BatGioi_PoseFront_v01.res",
}


## Transform của `node` trong không gian `root` (không cần node nằm trong cây).
func _xf_to_root(root: Node, node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != root and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "CHAR_BatGioi"
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.name = "Model"
	root.add_child(model)
	model.owner = root

	# Cặp Đeo (balo giao hàng) sau lưng: gắn cứng vào Spine2 (nhún/chúi theo thân), quai vắt qua vai (tools/capdeo.gd).
	get_root().add_child(root)
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var att := BoneAttachment3D.new()
	att.name = "Attach_Spine2"
	root.add_child(att)
	att.owner = root
	att.use_external_skeleton = true
	att.external_skeleton = att.get_path_to(sk)
	att.bone_name = "mixamorig_Spine2"
	var bag := Cap.build()
	bag.transform = Cap.attach_local(sk, _xf_to_root(root, sk))
	att.add_child(bag)
	bag.owner = root
	Cap.set_owner_recursive(bag, root)

	# Cào Ba Răng ở tay phải.
	assert(sk.find_bone(HAND_BONE) >= 0, "Không thấy bone tay phải")
	var hatt := BoneAttachment3D.new()
	hatt.name = "Attach_RightHand"
	root.add_child(hatt)
	hatt.owner = root
	hatt.use_external_skeleton = true
	hatt.external_skeleton = hatt.get_path_to(sk)
	hatt.bone_name = HAND_BONE
	var g := Grip.compute(sk, Cao.SHAFT_R_M)
	var rake := Cao.build(CAO_LEN, CAO_GRIP_BELOW)
	rake.transform = Grip.staff_local(sk, _xf_to_root(root, sk), g)
	hatt.add_child(rake)
	rake.owner = root
	Cao.set_owner_recursive(rake, root)

	# Animation (không autoplay: nơi dùng tự gọi play()).
	var lib := AnimationLibrary.new()
	for nm in ANIMS:
		assert(ResourceLoader.exists(ANIMS[nm]), "Chưa có %s — chạy build_batgioi_run_anim.gd trước" % ANIMS[nm])
		lib.add_animation(nm, load(ANIMS[nm]))
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.owner = root
	ap.add_animation_library("", lib)

	var ps := PackedScene.new()
	var err := ps.pack(root)
	assert(err == OK, "pack lỗi %d" % err)
	err = ResourceSaver.save(ps, OUT)
	print("saved ", OUT, " err=", err, " anims=", lib.get_animation_list())
	quit()
