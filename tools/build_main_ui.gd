## Dựng scene nhân vật chạy trên Main UI.
## Dùng: godot --headless --path . --script tools/build_main_ui.gd
## Đầu ra: hero_runner.tscn (SubViewport trong suốt + camera trực giao + Ngộ Không)
##         hero_runner_duongtang.tscn (cùng cách dựng, nhân vật Đường Tăng)
##         hero_runner_batgioi.tscn (cùng cách dựng, nhân vật Bát Giới)
##         hero_runner_satang.tscn (cùng cách dựng, nhân vật Sa Tăng 3D — thay bản 2D cũ 2026-12-18)
##         main_ui.tscn (MainBG + 5 Hero đội hình 2-2-1; Bạch Long Mã = hình giữ chỗ) — scene chính của project.
## Thứ tự build: build_ngokhong_run_anim.gd -> build_ngokhong_scene.gd -> build_duongtang_run_anim.gd -> build_duongtang_scene.gd -> build_batgioi_run_anim.gd -> build_batgioi_scene.gd -> build_satang_run_anim.gd -> build_satang_scene.gd -> build_main_ui.gd
extends SceneTree

const BG := "res://assets/ui/main/main_bg.tscn"
const UI_OUT := "res://assets/ui/main/main_ui.tscn"

const CANVAS := Vector2(941, 1672)
const HERO_SIZE := Vector2i(300, 340)      # khung render 1 nhân vật (đủ cho gậy + pha bay + chân đá cao)
const PX_PER_UNIT := 240.0                 # 1 đơn vị 3D = 240 px canvas (nhân vật cao ~1.0 => ~235 px): vừa 4 vị trí
const FEET_Y := 1235.0                     # y (px) của chân trên canvas; mặt đường 1040..1310
const FEET_IN_FRAME := 290.0               # chân nằm cách mép trên khung HERO_SIZE bao nhiêu px
# ĐỘI HÌNH 3 HÀNG 2-2-1 (2026-12-18), vị trí CHÂN từng hero trên canvas (x, y). Quái đến từ bên PHẢI nên "hàng đầu" = phải nhất.
# Hàng 1 (đầu):  Ngộ Không + Bát Giới      Hàng 2: Sa Tăng + Bạch Long Mã      Hàng 3 (cuối): Đường Tăng (đi sau cùng, được bảo vệ).
# Giả chiều sâu chỉ bằng toạ độ (KHÔNG co giãn hero: skill VFX đặt lại scale/pivot của caster nên scale sẽ bị nhảy):
#   - mỗi hàng 2 làn: làn gần camera (y lớn, đứng trước 1 chút về x) và làn xa (y nhỏ, lùi 55 px); các hàng sau đứng cao hơn trên mặt đường.
#   - Ngộ Không giữ NGUYÊN (540, 1235) = GROUND_Y/CONTACT_X của BattleField (quái dồn hàng trước mặt anh) nên chiến đấu không đổi.
# y lớn nhất 1235 + khung hero (chân cách mép dưới 50 px) vẫn nằm trong khung chiến đấu (đường 1040..1310, khung cắt ~1300).
# Slot_N = hero có "slot" N-1: Slot_1 Ngộ Không, Slot_2 Bát Giới, Slot_3 Sa Tăng, Slot_4 Bạch Long Mã, Slot_5 Đường Tăng.
const SLOT_POS := [
	Vector2(540.0, 1235.0),   # Slot_1 Ngộ Không  (hàng 1, làn gần)
	Vector2(465.0, 1180.0),   # Slot_2 Bát Giới   (hàng 1, làn xa)
	Vector2(360.0, 1215.0),   # Slot_3 Sa Tăng    (hàng 2, làn gần)
	Vector2(280.0, 1160.0),   # Slot_4 Bạch Long Mã (hàng 2, làn xa)
	Vector2(150.0, 1170.0),   # Slot_5 Đường Tăng (hàng 3, cuối)
]
const FACING_DEG := 70.0                   # 90 = nhìn thẳng sang phải; <90 = hơi quay về phía camera

# Mỗi nhân vật: tên node trong main_ui, slot (0 = Slot_1), và nguồn hình:
#   "char" + "out": hero 3D (dựng SubViewport từ scene nhân vật) | "scene": dùng thẳng scene hero có sẵn (hiện không hero nào dùng)
#   | "placeholder": hình giữ chỗ vẽ bằng code (hero_placeholder.gd) cho hero CHƯA có art.
# Thứ tự trong mảng = thứ tự vẽ (sau vẽ đè lên trước) = theo y tăng dần (xa camera trước, gần camera sau).
# Ngộ Không vẽ cuối để gậy vác dài ra sau đè lên người đứng sau.
const HEROES := [
	{"node": "Hero_BachLong", "slot": 3, "placeholder": "Bạch Long Mã"},
	{
		"node": "Hero_DuongTang", "slot": 4,
		"char": "res://assets/characters/duong_tang/CHAR_DuongTang_v01.tscn",
		"out": "res://assets/ui/main/hero_runner_duongtang.tscn",
	},
	{
		"node": "Hero_BatGioi", "slot": 1,
		"char": "res://assets/characters/bat_gioi/CHAR_BatGioi_v01.tscn",
		"out": "res://assets/ui/main/hero_runner_batgioi.tscn",
	},
	{
		"node": "Hero_SaTang", "slot": 2,
		"char": "res://assets/characters/sa_tang/CHAR_SaTang_v01.tscn",
		"out": "res://assets/ui/main/hero_runner_satang.tscn",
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
		if h.has("char"):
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
	for i in SLOT_POS.size():
		var m := Marker2D.new()
		m.name = "Slot_%d" % (i + 1)
		m.position = SLOT_POS[i]
		slots.add_child(m)
		m.owner = ui

	for hd in HEROES:
		var h: Control
		if hd.has("placeholder"):
			h = Control.new()
			h.set_script(load("res://assets/ui/main/hero_placeholder.gd"))
			h.set("title", hd["placeholder"])
			h.size = Vector2(HERO_SIZE)
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif hd.has("scene"):
			h = (load(hd["scene"]) as PackedScene).instantiate()
		else:
			h = (load(hd["out"]) as PackedScene).instantiate()
		h.name = hd["node"]
		h.position = SLOT_POS[hd["slot"]] - Vector2(HERO_SIZE.x * 0.5, FEET_IN_FRAME)
		ui.add_child(h)
		h.owner = ui

	var ps2 := PackedScene.new()
	assert(ps2.pack(ui) == OK)
	print("saved ", UI_OUT, " err=", ResourceSaver.save(ps2, UI_OUT))
	quit()
