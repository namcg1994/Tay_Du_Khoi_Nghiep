## Dựng scene nhân vật Đường Tăng: GLB (rig Mixamo) + AnimationPlayer ("Run_Slow", "Pose_Front").
## Dùng: godot --headless --path . --script tools/build_duongtang_scene.gd
## Đầu ra: res://assets/characters/duong_tang/CHAR_DuongTang_v01.tscn
## Chạy SAU build_duongtang_run_anim.gd (nhúng animation vào AnimationPlayer).
extends SceneTree

const Pb = preload("res://tools/phapbao.gd")
const Hold = preload("res://tools/duongtang_hold.gd")

const MODEL := "res://assets/characters/duong_tang/CHAR_DuongTang_Model_v01.glb"
const OUT := "res://assets/characters/duong_tang/CHAR_DuongTang_v01.tscn"
const ANIMS := {
	"Run_Slow": "res://assets/characters/duong_tang/ANIM_DuongTang_RunSlow_v01.res",
	"Pose_Front": "res://assets/characters/duong_tang/ANIM_DuongTang_PoseFront_v01.res",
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
	root.name = "CHAR_DuongTang"
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.name = "Model"
	root.add_child(model)
	model.owner = root

	# Pháp Bảo gắn cứng vào Spine2 (nhún theo thân); hai tay IK tới nó trong animation (duongtang_hold.gd).
	get_root().add_child(root)
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var att := BoneAttachment3D.new()
	att.name = "Attach_Spine2"
	root.add_child(att)
	att.owner = root
	att.use_external_skeleton = true
	att.external_skeleton = att.get_path_to(sk)
	att.bone_name = "mixamorig_Spine2"
	var tablet := Pb.build()
	tablet.transform = Hold.attach_local(sk, _xf_to_root(root, sk))
	att.add_child(tablet)
	tablet.owner = root
	Pb.set_owner_recursive(tablet, root)

	# Animation (không autoplay: nơi dùng tự gọi play()).
	var lib := AnimationLibrary.new()
	for nm in ANIMS:
		assert(ResourceLoader.exists(ANIMS[nm]), "Chưa có %s — chạy build_duongtang_run_anim.gd trước" % ANIMS[nm])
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
