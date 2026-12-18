## Render dải khung hình của một animation nhân vật (nhìn cạnh + chếch 70° như trong game) để kiểm tra bằng mắt.
## Cần cửa sổ thật:  DISPLAY=:0 godot --path . --script tools/render_run_strip.gd -- <scene.tscn> <anim> <out.png> [số_khung=8] [yaw_deg=70]
extends SceneTree

const CELL := Vector2i(300, 380)
const PX_PER_UNIT := 340.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scene_path: String = a[0]
	var anim_name: String = a[1]
	var out: String = a[2]
	var frames: int = int(a[3]) if a.size() > 3 else 8
	var yaw: float = float(a[4]) if a.size() > 4 else 70.0

	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var ch: Node3D = (load(scene_path) as PackedScene).instantiate()
	ch.rotation_degrees = Vector3(0, yaw, 0)
	vp.add_child(ch)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c9c9d6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c7c2d9")
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 1.1
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(CELL.y) / PX_PER_UNIT
	cam.position = Vector3(0, (CELL.y * 0.5 - 40.0) / PX_PER_UNIT, 5)   # chân cách mép dưới 40 px
	cam.current = true
	vp.add_child(cam)

	var ap: AnimationPlayer = ch.get_node("AnimationPlayer")
	var len := ap.get_animation(anim_name).length
	print("anim ", anim_name, " len=", len)
	var cols := mini(frames, 6)
	var rows := int(ceil(float(frames) / float(cols)))
	var sheet := Image.create(CELL.x * cols, CELL.y * rows, false, Image.FORMAT_RGBA8)
	ap.play(anim_name)
	for i in frames:
		ap.seek(len * float(i) / float(frames), true)
		ap.pause()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i((i % cols) * CELL.x, (i / cols) * CELL.y))
	print("saved ", out, " err=", sheet.save_png(out))
	quit()
