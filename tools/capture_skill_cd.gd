## Chụp hàng nút kỹ năng của màn Main ở các mốc hồi chiêu Phân Thân (sẵn sàng -> vừa bấm -> giữa chừng -> sắp xong -> vừa hồi xong).
## Ghép các lần chụp thành 1 ảnh. BẮT BUỘC --fixed-fps để mốc thời gian đúng (khung N = N/60 giây).
## Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --fixed-fps 60 --script tools/capture_skill_cd.gd -- <out.png>
extends SceneTree

const SIZE := Vector2i(941, 1672)
const CROP := Rect2i(0, 1380, 941, 292)   # hàng kỹ năng trong panel
const SCALE := 0.7


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/skill_cd.png"
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene := (load("res://assets/ui/main/main_screen.tscn") as PackedScene).instantiate()
	scene.persist = false
	vp.add_child(scene)
	for i in 20:
		await process_frame
	var shots: Array[Image] = [_shot(vp)]                      # sẵn sàng
	print("press1=", scene._on_skill_pressed(0))
	print("press2(đang hồi)=", scene._on_skill_pressed(0), " left=", scene.skill_cooldown_left(0))
	var marks := [6, 300, 1080, 1200]                           # 0.1s, 5s, 18s, 20s sau khi bấm
	var f := 0
	for m in marks:
		while f < m:
			await process_frame
			f += 1
		shots.append(_shot(vp))
		print("frame ", f, " left=", scene.skill_cooldown_left(0))
	for i in 12:                                                # đang nhún lúc vừa hồi xong
		await process_frame
	shots.append(_shot(vp))
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var sheet := Image.create(w, h * shots.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color("1d1b3a"))
	for n in shots.size():
		sheet.blit_rect(shots[n], Rect2i(0, 0, w, h), Vector2i(0, n * h))
	print("save ", out, " err=", sheet.save_png(out))
	quit()


func _shot(vp: SubViewport) -> Image:
	var img := vp.get_texture().get_image().get_region(CROP)
	img.convert(Image.FORMAT_RGB8)
	img.resize(int(CROP.size.x * SCALE), int(CROP.size.y * SCALE), Image.INTERPOLATE_BILINEAR)
	return img
