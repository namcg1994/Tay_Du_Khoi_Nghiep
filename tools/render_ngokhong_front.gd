## Render ảnh tham chiếu mặt trước: Ngộ Không cầm Gậy Như Ý thẳng đứng, đáy gậy chạm đất, nền xám trơn.
## Gậy ở đây dài ~1.5x chiều cao nhân vật (1.47 m) nên điểm nắm nằm thấp (~30% từ đáy), khác bản chạy (0.95 m).
## Cần cửa sổ thật (không headless):  DISPLAY=:0 godot --path . --script tools/render_ngokhong_front.gd
## Đầu ra: res://exports/REF_NgoKhong_FrontStaff_v01.png (folder exports/ có .gdignore)
extends SceneTree

const Staff = preload("res://tools/ngokhong_staff.gd")
const SCENE := "res://assets/characters/ngo_khong/CHAR_NgoKhong_v01.tscn"
const OUT := "res://exports/REF_NgoKhong_FrontStaff_v01.png"
const BG := Color("d2d2d2")
const IMG := Vector2i(800, 1200)
const STAFF_LEN := 1.47
const GRIP_BELOW := 0.44    # đáy gậy chạm đất khi tay ở độ cao nắm của Pose_Front


func _initialize() -> void:
	_run()


func _run() -> void:
	var vp := SubViewport.new()      # kích thước ảnh cố định, độc lập cửa sổ
	vp.size = IMG
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var ch: Node3D = (load(SCENE) as PackedScene).instantiate()
	vp.add_child(ch)
	var sk: Skeleton3D = ch.find_child("Skeleton3D", true, false)

	# thay gậy ngắn bằng gậy dài, giữ nguyên transform nắm
	var old: Node3D = ch.find_child("GayNhuY", true, false)
	var parent := old.get_parent()
	var local := old.transform
	parent.remove_child(old)
	old.free()
	var staff := Staff.build(STAFF_LEN, GRIP_BELOW)
	staff.transform = local
	parent.add_child(staff)

	var ap: AnimationPlayer = ch.get_node("AnimationPlayer")
	ap.play("Pose_Front")
	ap.advance(0.05)
	ap.pause()

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.light_energy = 0.45
	light.rotation_degrees = Vector3(-20, 0, 0)    # từ trước, hơi trên cao -> ánh sáng phẳng
	vp.add_child(light)

	await process_frame
	await process_frame

	# số liệu hình học (thế giới)
	var low_foot := INF
	for nm in ["mixamorig_LeftFoot", "mixamorig_LeftToeBase", "mixamorig_RightFoot", "mixamorig_RightToeBase"]:
		var i := sk.find_bone(nm)
		low_foot = minf(low_foot, (sk.global_transform * sk.get_bone_global_pose(i)).origin.y)
	var sole := INF       # điểm thấp nhất của mesh nhân vật (tư thế rest, chân không đổi trong Pose_Front)
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		sole = minf(sole, ab.position.y)
	print("đáy mesh nhân vật y=%.3f" % sole)
	var s_bottom: float = (staff.global_transform * Vector3(0, -GRIP_BELOW, 0)).y
	var s_top: float = (staff.global_transform * Vector3(0, STAFF_LEN - GRIP_BELOW, 0)).y
	var s_axis := staff.global_transform.basis.y.normalized()
	var s_front := staff.global_transform.basis.z.normalized()
	print("chân thấp nhất y=%.3f | đáy gậy y=%.3f (lệch %.1f mm) | đỉnh gậy y=%.3f" % [low_foot, s_bottom, (s_bottom - low_foot) * 1000.0, s_top])
	print("trục gậy ", s_axis.snapped(Vector3.ONE * 0.001), " | mặt điện thoại hướng ", s_front.snapped(Vector3.ONE * 0.001), " (nhân vật nhìn +Z)")
	var phone: Node3D = staff.get_node("DT_Than")
	var pc := phone.global_transform.origin
	var spine := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_Spine1"))).origin
	print("tâm điện thoại ", pc.snapped(Vector3.ONE * 0.001), " | cột sống(Spine1) ", spine.snapped(Vector3.ONE * 0.001))

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var y0 := minf(low_foot, s_bottom) - 0.05
	var y1 := s_top + 0.12
	cam.size = y1 - y0
	cam.position = Vector3(0.0, (y0 + y1) * 0.5, 4.0)
	cam.current = true
	vp.add_child(cam)

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://exports"))
	var err := img.save_png(OUT)

	# bbox của vật thể (khác màu nền)
	var x0 := img.get_width()
	var x1 := -1
	var yy0 := img.get_height()
	var yy1 := -1
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if absf(c.r - BG.r) + absf(c.g - BG.g) + absf(c.b - BG.b) > 0.04:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				yy0 = mini(yy0, y)
				yy1 = maxi(yy1, y)
	var corner := img.get_pixel(3, 3)
	print("saved ", OUT, " err=", err, " size=", img.get_size(), " bbox x ", x0, "..", x1, " y ", yy0, "..", yy1, " | góc ảnh ", corner.to_html(false), " (nền ", BG.to_html(false), ")")
	quit()
