## Render xem nhanh một GLB nhân vật ở tư thế rest (trước + cạnh) và in kích thước mesh/xương.
## Cần cửa sổ thật:  DISPLAY=:0 godot --path . --script tools/render_character_preview.gd -- <res://...glb> <out_prefix>
## Đầu ra: <out_prefix>_front.png, <out_prefix>_side.png (đặt ngoài project hoặc trong exports/)
extends SceneTree

const IMG := Vector2i(700, 900)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var glb: String = args[0]
	var prefix: String = args[1]
	var vp := SubViewport.new()
	vp.size = IMG
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var model: Node3D = (load(glb) as PackedScene).instantiate()
	vp.add_child(model)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("d2d2d2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.light_energy = 0.5
	light.rotation_degrees = Vector3(-25, 20, 0)
	vp.add_child(light)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.current = true
	await process_frame
	await process_frame

	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		lo = lo.min(ab.position)
		hi = hi.max(ab.end)
	print("AABB mesh: min ", lo.snapped(Vector3.ONE * 0.001), " max ", hi.snapped(Vector3.ONE * 0.001), " cao ", snappedf(hi.y - lo.y, 0.001))
	for nm in ["Hips", "Head", "HeadTop_End", "LeftFoot", "RightFoot", "LeftHand", "RightHand", "RightArm"]:
		var i := sk.find_bone("mixamorig_" + nm)
		print("  ", nm, " ", (sk.global_transform * sk.get_bone_global_pose(i)).origin.snapped(Vector3.ONE * 0.001))

	var y0 := lo.y - 0.05
	var y1 := hi.y + 0.05
	cam.size = y1 - y0
	var cy := (y0 + y1) * 0.5
	var views := {"front": Vector3(0, cy, 4), "side": Vector3(4, cy, 0)}
	for v in views:
		cam.position = views[v]
		cam.look_at(Vector3(0, cy, 0))
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		print("saved ", prefix + "_" + v + ".png", " err=", img.save_png(prefix + "_" + v + ".png"))
	quit()
