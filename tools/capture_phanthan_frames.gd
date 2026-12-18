## Chụp các khung hình của VFX Phân Thân Chạy Deadline trên màn Main thật, ghép thành 1 ảnh kiểm tra.
## BẮT BUỘC --fixed-fps để thời gian chạy đúng 1/60s mỗi khung (khung N = N/60 giây sau lúc tung chiêu).
## Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --fixed-fps 60 --script tools/capture_phanthan_frames.gd -- <out.png> [khung1,khung2,...]
extends SceneTree

const SIZE := Vector2i(941, 1672)
const CROP := Rect2i(0, 640, 941, 500)   # khu chiến đấu quanh Hero
const COLS := 2
const SCALE := 0.62


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/phanthan_frames.png"
	var frames: Array = [12, 30, 40, 50, 60, 70, 80, 90, 105, 130]
	if args.size() > 1:
		frames = Array(args[1].split(","))
		frames = frames.map(func(s): return int(s))
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene := (load("res://assets/ui/main/main_screen.tscn") as PackedScene).instantiate()
	vp.add_child(scene)
	for i in 30:
		await process_frame
	scene.cast_phan_than()
	var last: int = frames.max()
	var shots: Array[Image] = []
	for f in range(1, last + 1):
		await process_frame
		if f in frames:
			var img := vp.get_texture().get_image().get_region(CROP)
			img.resize(int(CROP.size.x * SCALE), int(CROP.size.y * SCALE), Image.INTERPOLATE_BILINEAR)
			shots.append(img)
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var rows := int(ceil(shots.size() / float(COLS)))
	var sheet := Image.create(w * COLS, h * rows, false, Image.FORMAT_RGB8)
	sheet.fill(Color("1d1b3a"))
	for n in shots.size():
		sheet.blit_rect(shots[n].get_region(Rect2i(0, 0, w, h)) if shots[n].get_format() == Image.FORMAT_RGB8 else _rgb(shots[n]), Rect2i(0, 0, w, h), Vector2i((n % COLS) * w, (n / COLS) * h))
	print("save ", out, " err=", sheet.save_png(out), " frames=", frames)
	quit()


func _rgb(img: Image) -> Image:
	var c := img.duplicate() as Image
	c.convert(Image.FORMAT_RGB8)
	return c
