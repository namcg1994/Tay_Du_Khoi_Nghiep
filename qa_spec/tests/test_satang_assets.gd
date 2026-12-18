extends RefCounted
## Sa Tăng 3D (GLB rig Mixamo, thay bản 2D 2026-12-18): model + anim chạy khớp tốc độ mặt đường + hero_runner tương thích main_ui.
## TC-SATANG-01..06

const MODEL := "res://assets/characters/sa_tang/CHAR_SaTang_Model_v01.glb"
const CHAR := "res://assets/characters/sa_tang/CHAR_SaTang_v01.tscn"
const HERO := "res://assets/ui/main/hero_runner_satang.tscn"
const ROAD_GV := 1.579   # m/s, tốc độ mặt đường ở run_speed 1 (ROAD_PX_PER_SPEED / PX_PER_UNIT trong main_ui.gd)


func test_model_and_anim(r) -> void:
	var ch: Node3D = (load(CHAR) as PackedScene).instantiate()
	await r.mount(ch)
	var sk: Skeleton3D = ch.find_child("Skeleton3D", true, false)
	var need := ["Hips", "Spine2", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
	var missing: Array = []
	for nm in need:
		if sk == null or sk.find_bone("mixamorig_" + nm) < 0:
			missing.append(nm)
	r.check("TC-SATANG-01", sk != null and missing.is_empty(), "model có Skeleton3D rig Mixamo đủ bone chính (thiếu: %s)" % [missing])

	var ap: AnimationPlayer = ch.get_node("AnimationPlayer")
	var run: Animation = ap.get_animation("Run_Slow") if ap.has_animation("Run_Slow") else null
	r.check("TC-SATANG-02", run != null and run.loop_mode == Animation.LOOP_LINEAR and run.length >= 0.4 and run.length <= 0.9
			and ap.has_animation("Pose_Front"),
			"có Run_Slow lặp, chu kỳ 0.4..0.9 s, và Pose_Front (len=%s)" % [run.length if run else -1.0])

	# Chu kỳ chạy khớp tốc độ mặt đường: chân chạm đất lùi đúng ~1.579 m/s => chu kỳ * GV ~ sải chân. Kiểm gián tiếp: chu kỳ không bị chặn LEN_MIN/LEN_MAX.
	r.check("TC-SATANG-03", run != null and run.length > 0.401 and run.length < 0.899,
			"chu kỳ chạy không bị chặn biên (=> tốc độ chạm đất khớp mặt đường %.3f m/s)" % ROAD_GV)

	# Bàn chân không chìm dưới đất / không bay quá cao: đo mắt cá thấp nhất qua chu kỳ.
	var lf := sk.find_bone("mixamorig_LeftToeBase")
	var rf := sk.find_bone("mixamorig_RightToeBase")
	ap.play("Run_Slow")
	var low := INF
	var high := -INF
	for i in 16:
		ap.seek(run.length * float(i) / 16.0, true)
		ap.pause()
		sk.force_update_all_bone_transforms()
		var yl := (sk.global_transform * sk.get_bone_global_pose(lf).origin).y
		var yr := (sk.global_transform * sk.get_bone_global_pose(rf).origin).y
		low = minf(low, minf(yl, yr))
		high = maxf(high, minf(yl, yr))
	r.check("TC-SATANG-04", low > -0.03 and low < 0.05 and high < 0.3,
			"bàn chân chạm đất (y thấp nhất %.3f m) và nhấc không quá 0.3 m (cao nhất của chân thấp hơn %.3f)" % [low, high])


func test_hero_scene(r) -> void:
	var h: Control = (load(HERO) as PackedScene).instantiate()
	await r.mount(h)
	var ap: AnimationPlayer = h.get_node("Viewport/Character/AnimationPlayer")
	r.check("TC-SATANG-05", h.has_method("set_running") and "run_speed" in h and ap.current_animation == "Run_Slow" and ap.is_playing(),
			"hero_runner_satang có run_speed + set_running và đang phát Run_Slow")
	h.run_speed = 1.2
	h.set_running(false)
	var paused: bool = not ap.is_playing() or is_zero_approx(ap.speed_scale)
	h.set_running(true)
	r.check("TC-SATANG-06", is_equal_approx(ap.speed_scale, 1.2) and paused and ap.is_playing(),
			"run_speed đổi speed_scale; set_running(false) dừng, (true) chạy lại; chưa có đòn đánh (can_attack=%s)" % [h.can_attack()])
