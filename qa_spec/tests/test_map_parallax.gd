extends RefCounted
## SPB-MAP-01: nền parallax 3 lớp (assets/ui/main/main_bg.tscn + main_bg.gd + road_scroll.gdshader).
## TC-MAP-01..07 (tốc độ kiểm bằng pha cộng dồn _phase_px + shader param scroll_offset/repeats). Chỉ nạp scene vào cây của runner, không sửa file nào.

const SCENE := "res://assets/ui/main/main_bg.tscn"
const LAYOUT := "res://assets/ui/main/layout.json"
const LAYERS := ["City", "Road", "Foreground"]
const EPS := 0.0005
const PX_EPS := 0.01     # sai số quãng đường pha (px)


func _spawn() -> Node:
	var packed := load(SCENE) as PackedScene
	if packed == null:
		return null
	return packed.instantiate()


func _layer(bg: Node, layer_name: String) -> TextureRect:
	return bg.get_node_or_null(NodePath(layer_name)) as TextureRect


func _tile_w(bg: Node, layer_name: String) -> float:
	var layer := _layer(bg, layer_name)
	if layer == null or layer.texture == null:
		return NAN
	return float(layer.texture.get_width())


func _param(bg: Node, layer_name: String, param: String) -> float:
	var layer := _layer(bg, layer_name)
	if layer == null or layer.material == null:
		return NAN
	var v = (layer.material as ShaderMaterial).get_shader_parameter(param)
	return float(v) if v != null else NAN


## Tốc độ lớp kỳ vọng (px/giây) = tốc độ đường * hệ số lớp.
func _expected_speed(bg: Node, layer_name: String) -> float:
	var f: Dictionary = bg.get("layer_factors")
	return float(bg.get("scroll_speed_px")) * float(f[layer_name])


## Chạy đồng bộ một bước _process(dt) (không await => không bị _process của cây xen vào)
## rồi trả về quãng đường pha mỗi lớp đã cộng thêm (px).
func _step(bg: Node, dt: float) -> Dictionary:
	var before: Dictionary = (bg.get("_phase_px") as Dictionary).duplicate()
	bg.call("_process", dt)
	var after: Dictionary = bg.get("_phase_px")
	var d := {}
	for n in before:
		d[n] = float(after[n]) - float(before[n])
	return d


## scroll_offset shader phải = phần lẻ của (pha / rộng tile).
func _expected_offset(bg: Node, layer_name: String) -> float:
	var phase: float = (bg.get("_phase_px") as Dictionary)[layer_name]
	var w := _tile_w(bg, layer_name)
	return fposmod(phase, w) / w


func _cleanup(r, bg: Node) -> void:
	bg.queue_free()
	await r.frames(1)


func test_layer_factors_depth(r) -> void:
	var bg := _spawn()
	r.check("TC-MAP-01", bg != null, "nạp được main_bg.tscn")
	if bg == null:
		return
	await r.mount(bg)
	var f: Dictionary = bg.get("layer_factors")
	var has_all := true
	for n in LAYERS:
		has_all = has_all and f.has(n)
	r.check("TC-MAP-01", has_all, "layer_factors có đủ City/Road/Foreground: %s" % str(f))
	if has_all:
		r.check("TC-MAP-01", float(f["City"]) < float(f["Road"]) and float(f["Road"]) < float(f["Foreground"]), "xa < giữa < gần")
	await _cleanup(r, bg)


func test_speed_matches_formula(r) -> void:
	var bg := _spawn()
	if bg == null:
		r.check("TC-MAP-02", false, "không nạp được scene")
		return
	await r.mount(bg)
	var dt := 0.5
	var d := _step(bg, dt)
	for n in LAYERS:
		r.approx("TC-MAP-02", d[n], _expected_speed(bg, n) * dt, PX_EPS, "quãng đường pha lớp %s = tốc độ * hệ số * dt" % n)
		r.approx("TC-MAP-02", _param(bg, n, "scroll_offset"), _expected_offset(bg, n), EPS, "scroll_offset lớp %s = fract(pha / rộng tile)" % n)
	await _cleanup(r, bg)


func test_repeats_match_layout(r) -> void:
	var bg := _spawn()
	if bg == null:
		r.check("TC-MAP-03", false, "không nạp được scene")
		return
	await r.mount(bg)
	for n in LAYERS:
		var layer := _layer(bg, n)
		var expected := layer.size.x / _tile_w(bg, n)
		r.approx("TC-MAP-03", _param(bg, n, "repeats"), expected, EPS, "repeats lớp %s = rộng node / rộng tile" % n)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	r.check("TC-MAP-03", parsed is Dictionary, "layout.json parse được")
	if parsed is Dictionary:
		var tile_w := float(parsed["road"]["tile_width"])
		var width := float(parsed["width"])
		r.approx("TC-MAP-03", _tile_w(bg, "Road"), tile_w, 0.5, "rộng texture Road khớp layout.json")
		r.approx("TC-MAP-03", _param(bg, "Road", "repeats"), width / tile_w, EPS, "repeats Road = layout width / tile_width")
	await _cleanup(r, bg)


func test_set_scrolling(r) -> void:
	var bg := _spawn()
	if bg == null:
		r.check("TC-MAP-04", false, "không nạp được scene")
		return
	await r.mount(bg)
	bg.call("set_scrolling", false)
	var stopped := _step(bg, 0.5)
	for n in LAYERS:
		r.approx("TC-MAP-04", stopped[n], 0.0, PX_EPS, "set_scrolling(false) dừng lớp %s" % n)
	bg.call("set_scrolling", true)
	var resumed := _step(bg, 0.5)
	for n in LAYERS:
		r.approx("TC-MAP-04", resumed[n], _expected_speed(bg, n) * 0.5, PX_EPS, "set_scrolling(true) khôi phục lớp %s" % n)
	await _cleanup(r, bg)


func test_speed_boundaries(r) -> void:
	var bg := _spawn()
	if bg == null:
		r.check("TC-MAP-05", false, "không nạp được scene")
		return
	await r.mount(bg)
	for v in [0.0, -400.0, 1000000.0]:
		bg.set("scroll_speed_px", v)
		var d := _step(bg, 0.5)
		for n in LAYERS:
			r.approx("TC-MAP-05", d[n], _expected_speed(bg, n) * 0.5, PX_EPS, "scroll_speed_px=%s lớp %s" % [str(v), n])
			var off := _param(bg, n, "scroll_offset")
			r.check("TC-MAP-05", off >= 0.0 and off < 1.0, "scroll_offset trong [0,1) khi scroll_speed_px=%s lớp %s (=%.4f)" % [str(v), n, off])
	await _cleanup(r, bg)
	# Đặt tốc độ trước khi vào cây (trước _ready): không lỗi, sau _ready phải dùng giá trị đã đặt
	var early := _spawn()
	if early == null:
		r.check("TC-MAP-05", false, "không nạp được scene (case đặt trước _ready)")
		return
	early.set("scroll_speed_px", 123.0)
	await r.mount(early)
	r.approx("TC-MAP-05", float(early.get("scroll_speed_px")), 123.0, EPS, "scroll_speed_px giữ 123 sau _ready")
	var de := _step(early, 0.5)
	for n in LAYERS:
		r.approx("TC-MAP-05", de[n], _expected_speed(early, n) * 0.5, PX_EPS, "đặt trước _ready, lớp %s" % n)
	await _cleanup(r, early)


func test_texture_repeat_enabled(r) -> void:
	var bg := _spawn()
	if bg == null:
		r.check("TC-MAP-06", false, "không nạp được scene")
		return
	await r.mount(bg)
	for n in LAYERS:
		var layer := _layer(bg, n)
		r.check("TC-MAP-06", layer != null and layer.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED, "texture_repeat bật ở lớp %s" % n)
	await _cleanup(r, bg)


func test_missing_material_tolerated(r) -> void:
	var bg := _spawn()
	if bg == null:
		r.check("TC-MAP-07", false, "không nạp được scene")
		return
	await r.mount(bg)
	var city := _layer(bg, "City")
	r.check("TC-MAP-07", city != null, "có lớp City")
	if city == null:
		await _cleanup(r, bg)
		return
	city.material = null
	bg.set("scroll_speed_px", 200.0)  # không được crash dù City thiếu material
	r.check("TC-MAP-07", is_instance_valid(bg), "không crash khi một lớp thiếu material")
	var d := _step(bg, 0.5)       # _process vẫn chạy được khi City không có material
	for n in ["Road", "Foreground"]:
		r.approx("TC-MAP-07", d[n], _expected_speed(bg, n) * 0.5, PX_EPS, "lớp %s vẫn cập nhật pha" % n)
		r.approx("TC-MAP-07", _param(bg, n, "scroll_offset"), _expected_offset(bg, n), EPS, "lớp %s vẫn cập nhật scroll_offset" % n)
	await _cleanup(r, bg)
