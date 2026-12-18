## Kiểm tra Phân Thân gây sát thương lên quái: tắt auto-attack giả, chờ quái xếp hàng, tung chiêu, so máu trước/sau.
## Dùng: DISPLAY=:0 godot --path . --rendering-driver opengl3 --fixed-fps 60 --script tools/test_phanthan_damage.gd [-- out.png]
extends SceneTree

const SIZE := Vector2i(941, 1672)
const CROP := Rect2i(0, 700, 941, 440)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/phanthan_damage.png"
	seed(11)
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scr := (load("res://assets/ui/main/main_screen.tscn") as PackedScene).instantiate()
	vp.add_child(scr)
	for i in 10:
		await process_frame
	var f: Node2D = scr.field
	f._atk_cd = 1.0e9                       # tắt auto-attack giả: chỉ Phân Thân gây sát thương
	for i in 240:                           # ~4s: quái chạy vào và xếp hàng
		await process_frame
	print("TRUOC: ", _hp(f))
	var hits := [0]
	var fx_connected := false
	scr.cast_phan_than()
	scr._phan_than_fx.clone_hit.connect(func(_i: int, _p: Vector2) -> void: hits[0] += 1)
	fx_connected = true
	var shot: Image
	for i in 200:
		await process_frame
		if i == 95:
			shot = vp.get_texture().get_image().get_region(CROP)
	print("clone_hit=", hits[0], " connected=", fx_connected, " kills=", f.kills)
	print("SAU:   ", _hp(f))
	if shot != null:
		shot.convert(Image.FORMAT_RGB8)
		print("save ", shot.save_png(out))
	quit()


func _hp(f: Node2D) -> String:
	var parts: PackedStringArray = []
	for e in f.get_children():
		if e.has_method("take_damage") and e.visible:
			parts.append("%s@%d hp=%d" % [["RUN", "FIGHT", "HIT", "DIE"][e.state], int(e.position.x), int(e.hp)])
	return " | ".join(parts)
