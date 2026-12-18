## Chụp montage các frame đòn đánh thường của Ngộ Không (vụt gậy) để kiểm tra bằng mắt.
## Dùng (cần cửa sổ thật, --fixed-fps 60 để frame đều):
##   (WIDE=1 ... : đo độ tràn ngang của gậy, in toạ độ x so với tâm khung)
##   DISPLAY=:0 godot --path . --rendering-driver opengl3 --fixed-fps 60 --script tools/capture_attack_frames.gd -- exports/REF_NgoKhong_AttackSwing_Frames_v01.png
extends SceneTree

const SCENE := "res://assets/ui/main/hero_runner.tscn"
const TIMES := [-0.1, 0.0, 0.05, 0.1, 0.13, 0.17, 0.21, 0.25, 0.29, 0.33, 0.4, 0.5]   # giây so với lúc bắt đầu đòn
const COLS := 6

var _out := "exports/REF_NgoKhong_AttackSwing_Frames_v01.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	_run()


func _run() -> void:
	var hero := (load(SCENE) as PackedScene).instantiate()
	hero.run_speed = 1.0
	var wide := OS.get_environment("WIDE") != ""   # WIDE=1: khung rộng 700px để ĐO phần gậy tràn ra ngoài khung 300px của hero
	if wide:
		hero.size = Vector2(700, 340)
	get_root().add_child(hero)
	var vp: SubViewport = hero.get_node("Viewport")
	for i in 20:
		await process_frame
	# đợi tới khi pha chạy ~0 để biết biến thể nào được chọn
	var imgs: Array[Image] = []
	var frame_of := {}
	for t in TIMES:
		frame_of[int(round((float(t) + 0.1) * 60.0))] = t
	var started := false
	var f := 0
	var total := int(round((float(TIMES[-1]) + 0.1) * 60.0)) + 1
	var hits := [0]
	hero.attack_hit.connect(func() -> void: hits[0] += 1)
	while f <= total:
		if f == int(round(0.1 * 60.0)) and not started:
			started = true
			print("play_attack -> ", hero.play_attack())
		await process_frame
		if frame_of.has(f):
			imgs.append(vp.get_texture().get_image())
		f += 1
	if wide:
		for i in imgs.size():
			var used := imgs[i].get_used_rect()
			print("frame %d t=%s: x %d .. %d (khung hero thật chỉ chứa -150 .. 150)" % [i, TIMES[i], used.position.x - 350, used.end.x - 350])
	print("frames=", imgs.size(), " attack_hit signal count=", hits)
	var w := imgs[0].get_width()
	var h := imgs[0].get_height()
	var rows := int(ceil(float(imgs.size()) / COLS))
	var sheet := Image.create(w * COLS, h * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.92, 0.84, 0.66))
	for i in imgs.size():
		var im := imgs[i]
		im.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(im, Rect2i(0, 0, w, h), Vector2i((i % COLS) * w, (i / COLS) * h))
	sheet.save_png(_out)
	print("saved ", _out, " ", sheet.get_size())
	quit()
