## Chụp các khung hình của VFX "Nghỉ Trưa Nạp Năng Lượng" trên màn Main thật, ghép thành 1 ảnh kiểm tra.
## Số khung tính theo KHUNG HOẠT CẢNH 30 fps của GD (0..60); khung k chụp ở k/30 giây sau lúc tung (cần --fixed-fps 60).
## Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --fixed-fps 60 --script tools/capture_nghitrua_frames.gd -- <out.png> [k1,k2,...]
extends SceneTree

const SIZE := Vector2i(941, 1672)
const CROP := Rect2i(0, 560, 941, 620)   # khu chiến đấu quanh đội hình
const COLS := 2
const SCALE := 0.55
const WARMUP := 200                      # chờ quái chạy vào hàng trước khi tung


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/nghitrua_frames.png"
	var frames: Array = [3, 10, 18, 24, 30, 40, 46, 52]
	if args.size() > 1:
		frames = Array(args[1].split(","))
		frames = frames.map(func(s): return int(s))
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene := (load("res://assets/ui/main/main_screen.tscn") as PackedScene).instantiate()
	scene.persist = false
	vp.add_child(scene)
	for i in WARMUP:
		await process_frame
	print("cast=", scene.cast_nghi_trua())
	var last: int = frames.max() * 2
	var shots: Array[Image] = []
	for f in range(1, last + 1):
		await process_frame
		if f % 2 == 0 and (f / 2) in frames:
			var img := vp.get_texture().get_image().get_region(CROP)
			img.resize(int(CROP.size.x * SCALE), int(CROP.size.y * SCALE), Image.INTERPOLATE_BILINEAR)
			img.convert(Image.FORMAT_RGB8)
			shots.append(img)
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var rows := int(ceil(shots.size() / float(COLS)))
	var sheet := Image.create(w * COLS, h * rows, false, Image.FORMAT_RGB8)
	sheet.fill(Color("1d1b3a"))
	for n in shots.size():
		sheet.blit_rect(shots[n], Rect2i(0, 0, w, h), Vector2i((n % COLS) * w, (n / COLS) * h))
	print("save ", out, " err=", sheet.save_png(out), " frames=", frames, " buff=", scene.nghi_trua.buff_active())
	quit()
