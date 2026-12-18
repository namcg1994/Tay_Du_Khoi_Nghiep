## Chụp chuỗi khung của sân chiến đấu (quái chạy vào -> va chạm -> bị đẩy lùi -> chết rơi tài nguyên) thành 1 contact sheet.
## Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --script tools/capture_battle_frames.gd -- [giây_mỗi_khung=0.4] [số_khung=24]
## Đầu ra: exports/REF_Battle_Frames_v01.png (lưới 3 cột, mỗi ô = vùng chiến đấu + HUD thu nhỏ), exports/REF_Battle_Full_v01.png (toàn màn hình khung cuối)
## Kèm log: số quái sống, vị trí x từng quái, tổng vàng/ngọc/bánh bao trên HUD.
extends SceneTree

const SIZE := Vector2i(941, 1672)
const CROP := Rect2i(0, 770, 941, 360)        # vùng đường chạy
const HUD_CROP := Rect2i(0, 130, 941, 90)    # 3 chip tài nguyên
const COLS := 3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var step: float = float(args[0]) if args.size() > 0 else 0.4
	var count: int = int(args[1]) if args.size() > 1 else 24
	seed(11)
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scr := (load("res://assets/ui/main/main_screen.tscn") as PackedScene).instantiate()
	vp.add_child(scr)
	for i in 10:
		await process_frame

	var cw := CROP.size.x / 2
	var ch := CROP.size.y / 2 + HUD_CROP.size.y / 2
	var rows := ceili(count / float(COLS))
	var sheet := Image.create(cw * COLS, ch * rows, false, Image.FORMAT_RGB8)
	var last: Image
	for k in count:
		var t0 := Time.get_ticks_msec()
		while (Time.get_ticks_msec() - t0) / 1000.0 < step:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		last = img
		var a := img.get_region(CROP)
		var b := img.get_region(HUD_CROP)
		a.resize(cw, CROP.size.y / 2, Image.INTERPOLATE_LANCZOS)
		b.resize(cw, HUD_CROP.size.y / 2, Image.INTERPOLATE_LANCZOS)
		var ox := (k % COLS) * cw
		var oy := (k / COLS) * ch
		sheet.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(ox, oy))
		sheet.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i(ox, oy + b.get_height()))
		print(_log(scr, k))

	DirAccess.make_dir_recursive_absolute("res://exports")
	print("save ", sheet.save_png(ProjectSettings.globalize_path("res://exports/REF_Battle_Frames_v01.png")))
	print("save ", last.save_png(ProjectSettings.globalize_path("res://exports/REF_Battle_Full_v01.png")))
	quit()


func _log(scr: Node, k: int) -> String:
	var f: Node2D = scr.field
	var parts: PackedStringArray = []
	for e in f.get_children():
		if e.has_method("take_damage") and e.visible:
			parts.append("%s@%d(hp%d)" % [["RUN", "FIGHT", "HIT", "DIE"][e.state], int(e.position.x), int(e.hp)])
	var hud: Dictionary = scr._data["hud"]
	return "#%02d kills=%d loot_bay=%d gold=%d merit=%d bb=%d | %s" % [k, f.kills, scr.loot.active_count(), hud.gold, hud.merit, scr._data["panel"].banhbao, " ".join(parts)]
