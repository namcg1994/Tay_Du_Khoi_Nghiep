## Cận cảnh thân trên nhân vật (hai tay + vật cầm) từ nhiều góc, tại một thời điểm của animation.
## Cần cửa sổ thật:  DISPLAY=:0 godot --path . --script tools/render_hold_closeup.gd -- <scene.tscn> <anim> <out.png> [t=0..1 trong chu kỳ] [yaws="70,90,0,180"] [cy=0.55] [size=0.9]
## yaw 70 = góc trong game, 90 = nhìn ngang hẳn, 0 = nhìn chính diện (nhân vật quay mặt về camera), 180 = nhìn từ sau.
extends SceneTree

const CELL := 420


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scene_path: String = a[0]
	var anim_name: String = a[1]
	var out: String = a[2]
	var tt: float = float(a[3]) if a.size() > 3 else 0.0
	var yaws: PackedStringArray = (a[4] if a.size() > 4 else "70,90,0,180").split(",")
	var cy: float = float(a[5]) if a.size() > 5 else 0.55
	var size: float = float(a[6]) if a.size() > 6 else 0.9

	var sheet := Image.create(CELL * yaws.size(), CELL, false, Image.FORMAT_RGBA8)
	for vi in yaws.size():
		var vp := SubViewport.new()
		vp.size = Vector2i(CELL, CELL)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		get_root().add_child(vp)
		var ch: Node3D = (load(scene_path) as PackedScene).instantiate()
		ch.rotation_degrees = Vector3(0, float(yaws[vi]), 0)
		vp.add_child(ch)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("8f8fa8")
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
		cam.size = size
		cam.position = Vector3(0, cy, 5)
		cam.current = true
		vp.add_child(cam)
		var ap: AnimationPlayer = ch.get_node("AnimationPlayer")
		var len := ap.get_animation(anim_name).length
		ap.play(anim_name)
		ap.seek(len * tt, true)
		ap.pause()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(vi * CELL, 0))
		vp.queue_free()
	print("saved ", out, " err=", sheet.save_png(out))
	quit()
