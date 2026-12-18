## Dựng scene nhân vật Tôn Ngộ Không: GLB (rig Mixamo) + Gậy Như Ý 3D (từ ảnh concept) gắn vào bàn tay phải.
## Dùng: godot --headless --path . --script tools/build_ngokhong_scene.gd
## Đầu ra: res://assets/characters/ngo_khong/CHAR_NgoKhong_v01.tscn
## Chạy SAU build_ngokhong_run_anim.gd (nhúng "Run_Slow" và "Pose_Front" vào AnimationPlayer).
## Gậy dài 0.95 m, nắm cách đáy 0.27 m (đủ thấp để mũi gậy không quệt đất khi chạy).
extends SceneTree

const Staff = preload("res://tools/ngokhong_staff.gd")
const Grip = preload("res://tools/ngokhong_grip.gd")

const MODEL := "res://assets/characters/ngo_khong/CHAR_NgoKhong_Model_v01.glb"
const OUT := "res://assets/characters/ngo_khong/CHAR_NgoKhong_v01.tscn"
const ANIMS := {
	"Run_Slow": "res://assets/characters/ngo_khong/ANIM_NgoKhong_RunSlow_v01.res",
	"Pose_Front": "res://assets/characters/ngo_khong/ANIM_NgoKhong_PoseFront_v01.res",
	"Attack_Swing": "res://assets/characters/ngo_khong/ANIM_NgoKhong_AttackSwing_v01.res",
	"Attack_Swing_B": "res://assets/characters/ngo_khong/ANIM_NgoKhong_AttackSwingB_v01.res",
}
const HAND_BONE := "mixamorig_RightHand"

const STAFF_LEN := 0.95
const GRIP_BELOW := 0.27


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
	root.name = "CHAR_NgoKhong"

	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.name = "Model"
	root.add_child(model)
	model.owner = root
	get_root().add_child(root)

	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	assert(sk.find_bone(HAND_BONE) >= 0, "Không thấy bone tay phải")

	# Bone attachment ở gốc scene, trỏ tới skeleton ngoài (không phải sửa node con của GLB).
	var att := BoneAttachment3D.new()
	att.name = "Attach_RightHand"
	root.add_child(att)
	att.owner = root
	att.use_external_skeleton = true
	att.external_skeleton = att.get_path_to(sk)
	att.bone_name = HAND_BONE

	var g := Grip.compute(sk, Staff.SHAFT_R_M)
	var staff := Staff.build(STAFF_LEN, GRIP_BELOW)
	staff.transform = Grip.staff_local(sk, _xf_to_root(root, sk), g)
	att.add_child(staff)
	staff.owner = root
	Staff.set_owner_recursive(staff, root)

	# Animation (không autoplay: nơi dùng tự gọi play()).
	var lib := AnimationLibrary.new()
	for nm in ANIMS:
		if ResourceLoader.exists(ANIMS[nm]):
			lib.add_animation(nm, load(ANIMS[nm]))
		else:
			push_warning("Chưa có %s — chạy build_ngokhong_run_anim.gd trước" % ANIMS[nm])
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
