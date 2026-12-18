## Dựng scene nhân vật Sa Tăng (Sa Hòa Thượng): GLB (rig Mixamo 65 joint) + AnimationPlayer ("Run_Slow", "Pose_Front"), cùng cách với Ngộ Không / Bát Giới.
## Dùng: godot --headless --path . --script tools/build_satang_scene.gd
## Đầu ra: res://assets/characters/sa_tang/CHAR_SaTang_v01.tscn
## Thứ tự: build_satang_glb.py -> godot --headless --path . --import -> build_satang_run_anim.gd -> script này -> build_main_ui.gd (đóng gói hero_runner_satang.tscn).
## CHƯA có vũ khí (Thiền Trượng) — chưa có ảnh concept.
extends SceneTree

const MODEL := "res://assets/characters/sa_tang/CHAR_SaTang_Model_v01.glb"
const OUT := "res://assets/characters/sa_tang/CHAR_SaTang_v01.tscn"
const ANIMS := {
	"Run_Slow": "res://assets/characters/sa_tang/ANIM_SaTang_RunSlow_v01.res",
	"Pose_Front": "res://assets/characters/sa_tang/ANIM_SaTang_PoseFront_v01.res",
}


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "CHAR_SaTang"
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.name = "Model"
	root.add_child(model)
	model.owner = root

	# Animation (không autoplay: nơi dùng tự gọi play()).
	var lib := AnimationLibrary.new()
	for nm in ANIMS:
		assert(ResourceLoader.exists(ANIMS[nm]), "Chưa có %s — chạy build_satang_run_anim.gd trước" % ANIMS[nm])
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
