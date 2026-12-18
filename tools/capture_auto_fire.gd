## Chụp nút AUTO (hàng kỹ năng màn Main) lúc BẬT ở 4 mốc thời gian (lửa quay) + 1 ảnh lúc TẮT, ghép ngang, phóng to.
## BẮT BUỘC --fixed-fps. Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --fixed-fps 60 --script tools/capture_auto_fire.gd -- <out.png>
extends SceneTree

const SIZE := Vector2i(941, 1672)
const CROP := Rect2i(4, 1378, 160, 90)     # quanh nút AUTO: x=24, y = panel_y 1094 + SKILL_Y 280 + 10 = 1384, 120x52
const ZOOM := 3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/auto_fire.png"
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene := (load("res://assets/ui/main/main_screen.tscn") as PackedScene).instantiate()
	scene.persist = false
	vp.add_child(scene)
	for i in 30:
		await process_frame
	var shots: Array[Image] = []
	for i in 4:
		shots.append(_shot(vp))
		for j in 12:
			await process_frame
	scene.upgrade_panel.set_auto(false, true)
	for j in 6:
		await process_frame
	shots.append(_shot(vp))
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var sheet := Image.create(w * shots.size(), h, false, Image.FORMAT_RGB8)
	sheet.fill(Color("1d1b3a"))
	for n in shots.size():
		sheet.blit_rect(shots[n], Rect2i(0, 0, w, h), Vector2i(n * w, 0))
	print("save ", out, " err=", sheet.save_png(out))
	quit()


func _shot(vp: SubViewport) -> Image:
	var img := vp.get_texture().get_image().get_region(CROP)
	img.convert(Image.FORMAT_RGB8)
	img.resize(CROP.size.x * ZOOM, CROP.size.y * ZOOM, Image.INTERPOLATE_BILINEAR)
	return img
