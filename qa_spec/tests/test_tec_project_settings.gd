extends RefCounted
## SPB-TEC-01: cấu hình dự án dọc 9:16 cho mobile. Chỉ đọc ProjectSettings và nạp scene chính.
## TC-TEC-01 (tỉ lệ), TC-TEC-02 (orientation), TC-TEC-03 (stretch), TC-TEC-08 (scene chính chạy được)

## 1 = portrait, 3 = reverse portrait, 5 = sensor portrait
const PORTRAIT_ORIENTATIONS := [1, 3, 5]
const RATIO_TOLERANCE := 0.01  # 1% so với 9:16 (giả định Q-S1a)


func test_viewport_ratio(r) -> void:
	var w := float(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var h := float(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	r.check("TC-TEC-01", w > 0.0 and h > 0.0, "viewport %dx%d" % [int(w), int(h)])
	if w <= 0.0 or h <= 0.0:
		return
	var target := 9.0 / 16.0
	var diff := absf(w / h - target) / target
	r.check("TC-TEC-01", diff <= RATIO_TOLERANCE, "tỉ lệ %.4f lệch %.2f%% so với 9:16 (ngưỡng 1%%)" % [w / h, diff * 100.0])


func test_orientation_portrait(r) -> void:
	var o := int(ProjectSettings.get_setting("display/window/handheld/orientation", 0))
	r.check("TC-TEC-02", o in PORTRAIT_ORIENTATIONS, "orientation = %d (dọc: 1, 3 hoặc 5)" % o)


func test_stretch_mode(r) -> void:
	var mode := str(ProjectSettings.get_setting("display/window/stretch/mode", "disabled"))
	var aspect := str(ProjectSettings.get_setting("display/window/stretch/aspect", "keep"))
	r.check("TC-TEC-03", mode in ["canvas_items", "viewport"], "stretch mode = %s" % mode)
	r.check("TC-TEC-03", aspect in ["keep", "expand", "keep_width", "keep_height"], "stretch aspect = %s" % aspect)


func test_main_scene_loads(r) -> void:
	var path := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	r.check("TC-TEC-08", path != "", "main_scene = '%s'" % path)
	if path == "":
		return
	r.check("TC-TEC-08", ResourceLoader.exists(path), "scene chính tồn tại")
	var packed := load(path) as PackedScene
	r.check("TC-TEC-08", packed != null, "nạp được PackedScene")
	if packed == null:
		return
	var node := packed.instantiate()
	r.check("TC-TEC-08", node != null, "instantiate được")
	if node == null:
		return
	await r.mount(node)
	await r.frames(5)
	r.check("TC-TEC-08", is_instance_valid(node) and node.is_inside_tree(), "scene vẫn hợp lệ sau 5 frame")
	node.queue_free()
	await r.frames(1)
