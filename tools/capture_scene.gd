## Chụp một scene vào PNG qua SubViewport 941x1672 (để kiểm tra bố cục không cần cửa sổ game).
## Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --script tools/capture_scene.gd -- <scene.tscn> <out.png> [số_khung=40]
extends SceneTree

const SIZE := Vector2i(941, 1672)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://assets/ui/main/main_screen.tscn"
	var out: String = args[1] if args.size() > 1 else "/tmp/capture.png"
	var frames: int = int(args[2]) if args.size() > 2 else 40
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var inst := (load(scene_path) as PackedScene).instantiate()
	vp.add_child(inst)
	for i in frames:
		await process_frame
	var img := vp.get_texture().get_image()
	print("save ", out, " err=", img.save_png(out), " size=", img.get_size())
	quit()
