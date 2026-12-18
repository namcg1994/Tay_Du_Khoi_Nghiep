## Dựng scene nhân vật chạy trên Main UI.
## Dùng: godot --headless --path . --script tools/build_main_ui.gd
## Đầu ra: hero_runner.tscn (SubViewport trong suốt + camera trực giao + Ngộ Không)
##         hero_runner_duongtang.tscn (cùng cách dựng, nhân vật Đường Tăng)
##         hero_runner_batgioi.tscn (cùng cách dựng, nhân vật Bát Giới)
##         main_ui.tscn (MainBG + các Hero) — scene chính của project.
## Thứ tự build: build_ngokhong_run_anim.gd -> build_ngokhong_scene.gd -> build_duongtang_run_anim.gd -> build_duongtang_scene.gd -> build_batgioi_run_anim.gd -> build_batgioi_scene.gd -> build_main_ui.gd
extends SceneTree

const BG := "res://assets/ui/main/main_bg.tscn"
const UI_OUT := "res://assets/ui/main/main_ui.tscn"

const CANVAS := Vector2(941, 1672)
const HERO_SIZE := Vector2i(300, 340)      # khung render 1 nhân vật (đủ cho gậy + pha bay + chân đá cao)
const PX_PER_UNIT := 240.0                 # 1 đơn vị 3D = 240 px canvas (nhân vật cao ~1.0 => ~235 px): vừa 4 vị trí
const FEET_Y := 1235.0                     # y (px) của chân trên canvas; mặt đường 1040..1310
const FEET_IN_FRAME := 290.0               # chân nằm cách mép trên khung HERO_SIZE bao nhiêu px
# 4 vị trí đội hình thỉnh kinh (tâm x trên canvas, chân tại FEET_Y), từ TRƯỚC (phải) ra SAU (trái). Nhân vật rộng ~155 px.
# Cả đội đứng NỬA TRÁI màn hình; nửa phải để trống cho quái chạy tới. Cách nhau 150 px (chồng nhẹ ~5 px, kiểu chibi).
# Slot_1 = Ngộ Không, Slot_2 = Đường Tăng, Slot_3 = Bát Giới. Các asset sau thêm vào Slot_4 (cùng cách dựng hero với PX_PER_UNIT này).
const SLOT_X := [540.0, 390.0, 240.0, 90.0]
const FACING_DEG := 70.0                   # 90 = nhìn thẳng sang phải; <90 = hơi quay về phía camera

# Mỗi nhân vật: tên node trong main_ui, scene nhân vật, scene hero xuất ra, slot (0 = Slot_1).
# Thứ tự trong mảng = thứ tự vẽ (sau vẽ đè lên trước): người ở slot trước (Ngộ Không, gậy vác dài ra sau) vẽ SAU để đè lên người đứng sau.
const HEROES := [
	{
		"node": "Hero_BatGioi", "slot": 2,
		"char": "res://assets/characters/bat_gioi/CHAR_BatGioi_v01.tscn",
		"out": "res://assets/ui/main/hero_runner_batgioi.tscn",
	},
	{
		"node": "Hero_DuongTang", "slot": 1,
		"char": "res://assets/characters/duong_tang/CHAR_DuongTang_v01.tscn",
		"out": "res://assets/ui/main/hero_runner_duongtang.tscn",
	},
	{
		"node": "Hero", "slot": 0,
		"char": "res://assets/characters/ngo_khong/CHAR_NgoKhong_v01.tscn",
		"out": "res://assets/ui/main/hero_runner.tscn",
	},
]


## Dựng + lưu một hero_runner (SubViewport trong suốt, camera trực giao, đèn + nhân vật).
func _build_hero(char_path: String, out_path: String) -> void:
	var hero := SubViewportContainer.new()
	hero.name = "HeroRunner"
	hero.set_script(load("res://assets/ui/main/hero_runner.gd"))
	hero.stretch = true
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE   # không chặn chạm của UI phía sau
	hero.size = Vector2(HERO_SIZE)

	var vp := SubViewport.new()
	vp.name = "Viewport"
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = HERO_SIZE
	hero.add_child(vp)
	vp.owner = hero

	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(HERO_SIZE.y) / PX_PER_UNIT
	cam.near = 0.1
	cam.far = 20.0
	var cam_y := (FEET_IN_FRAME - HERO_SIZE.y * 0.5) / PX_PER_UNIT
	cam.position = Vector3(0, cam_y, 5)
	vp.add_child(cam)
	cam.owner = hero

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 1.1
	vp.add_child(sun)
	sun.owner = hero

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c7c2d9")
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	vp.add_child(we)
	we.owner = hero

	var ch: Node3D = (load(char_path) as PackedScene).instantiate()
	ch.name = "Character"
	ch.rotation_degrees = Vector3(0, FACING_DEG, 0)
	vp.add_child(ch)
	ch.owner = hero

	var ps := PackedScene.new()
	assert(ps.pack(hero) == OK)
	print("saved ", out_path, " err=", ResourceSaver.save(ps, out_path))


func _initialize() -> void:
	for h in HEROES:
		_build_hero(h["char"], h["out"])

	# ---- main_ui.tscn ----
	var ui := Control.new()
	ui.name = "MainUI"
	ui.set_script(load("res://assets/ui/main/main_ui.gd"))
	ui.size = CANVAS

	var bg: Control = (load(BG) as PackedScene).instantiate()
	bg.name = "MainBG"
	ui.add_child(bg)
	bg.owner = ui

	var slots := Node2D.new()
	slots.name = "Slots"
	ui.add_child(slots)
	slots.owner = ui
	for i in SLOT_X.size():
		var m := Marker2D.new()
		m.name = "Slot_%d" % (i + 1)
		m.position = Vector2(SLOT_X[i], FEET_Y)
		slots.add_child(m)
		m.owner = ui

	for hd in HEROES:
		var h: Control = (load(hd["out"]) as PackedScene).instantiate()
		h.name = hd["node"]
		h.position = Vector2(SLOT_X[hd["slot"]] - HERO_SIZE.x * 0.5, FEET_Y - FEET_IN_FRAME)
		ui.add_child(h)
		h.owner = ui

	var ps2 := PackedScene.new()
	assert(ps2.pack(ui) == OK)
	print("saved ", UI_OUT, " err=", ResourceSaver.save(ps2, UI_OUT))
	quit()
