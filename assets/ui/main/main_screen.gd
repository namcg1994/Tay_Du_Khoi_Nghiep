extends Control
## Màn hình chính "Tập đoàn Thỉnh Kinh" (9:16, canvas 941x1672).
##   HUD (trên)  ->  khu chiến đấu (main_ui.tscn trong khung cắt)  ->  panel nâng cấp/kỹ năng/bánh bao  ->  thanh menu.
## Nối với GameState (core/economy): Công đức -> nâng cấp tướng -> chiến đấu thật -> qua màn. Tự lưu/nạp tiến trình.
## SAMPLE chỉ còn dùng cho thông tin người chơi (tên/cấp/exp/thể lực) và cho set_data()/set_sample_data() của tool chụp ảnh.

signal nav_pressed(id: String)
signal upgrade_pressed(hero_id: String)
signal skill_pressed(index: int)
signal side_pressed(id: String)           # nút phụ: livestream | arena | summon | quest | settings | mail
signal currency_plus_pressed(kind: String)
signal resource_collected(kind: String, amount: int)   # nhặt xong 1 vật phẩm rơi: "gold" | "merit" | "banhbao"

const UIKit := preload("res://assets/ui/main/ui_kit.gd")
const HudBar := preload("res://assets/ui/main/hud_bar.gd")
const UpgradePanel := preload("res://assets/ui/main/hero_upgrade_panel.gd")
const NavBar := preload("res://assets/ui/main/nav_bar.gd")
## Scene (.tscn) giữ dạng ĐƯỜNG DẪN và load() lúc cần, KHÔNG preload: editor tải từng script để dựng tài liệu
## ("Updating scripts documentation"), preload scene ở đây kéo theo cả 4 model 3D + texture + shader => mở dự án lần đầu
## trên Windows (D3D12) bị treo rất lâu ở bước đó. _scene() giữ scene đã tải trong cache tĩnh (như preload cũ: tải 1 lần, dùng mãi).
const MAIN_UI_PATH := "res://assets/ui/main/main_ui.tscn"
const PHAN_THAN_VFX_PATH := "res://assets/fx/ngo_khong/deadline_sprint/deadline_sprint_vfx.tscn"   # bản sprite 2D; bản cũ (cần Hero 3D): phan_than/phan_than_vfx.tscn
const CloneTargetWave := preload("res://assets/fx/ngo_khong/clone_after_hit/clone_target_wave.gd")
const ComicUltimate := preload("res://assets/fx/common/comic_ultimate/comic_ultimate.gd")
## Comic Ultimate của Ngộ Không: cutin 0.24-1.44 s rồi mới ra đòn (mốc: assets/fx/ngo_khong/comic_ultimate/Timing.txt).
## false = bỏ cutin, ra đòn ngay như trước.
const USE_COMIC_ULTIMATE := true
const NGO_CUTIN := preload("res://assets/fx/ngo_khong/comic_ultimate/FX_NgoKhong_ComicUltimate_Cutin_v01.tres")
const NGO_ULT_CUES := {"cutin_hold": 0.68, "cutin_out": 1.12, "dash": 1.44, "hit_first": 1.84, "clone_split": 2.08,
		"swing": 2.48, "hit_all": 2.72, "vanish": 2.96}
const NGO_SFX_DIR := "res://assets/sfx/ngo_khong/ultimate/SFX_NgoKhong_Ult_%s.wav"
## Mốc -> file SFX (xem assets/fx/ngo_khong/comic_ultimate/Timing.txt).
const NGO_ULT_SFX := {"ult_start": "01_BaoThuc", "cutin_in": "02_XeGio", "cutin_hold": "03_Deadline", "cutin_out": "02_XeGio",
		"dash": "04_LaoToi", "hit_first": "05_Cham", "clone_split": "06_PhanThan", "swing": "07_VungGay",
		"hit_all": "08_CanQuet", "vanish": "09_TanBien"}
const NGO_ULT_DASH_FRAME := 6        # Deadline Sprint chạy từ khung lao lên (cutin đã thay phần nạp chiêu)
const NGO_ULT_HIT_AFTER := 0.40      # 1.44 s -> 1.84 s: va chạm đầu
## Comic Ultimate của Đường Tăng "Hội Thảo Giác Ngộ": cùng nhịp Ngộ Không (40 ms/khung, khung 012 giữ 440 ms),
## 16 khung nên cutin 0.24-1.28 s, hết cutin mới tung Coaching (mốc: assets/fx/duong_tang/comic_ultimate/Timing.txt).
const DT_CUTIN := preload("res://assets/fx/duong_tang/comic_ultimate/FX_DuongTang_ComicUltimate_Cutin_v01.tres")
const DT_ULT_CUES := {"cutin_hold": 0.68, "cutin_out": 1.12, "coaching": 1.28}
const DT_SFX_DIR := "res://assets/sfx/duong_tang/ultimate/SFX_DuongTang_Ult_%s.wav"
## Mốc -> file SFX (xem assets/fx/duong_tang/comic_ultimate/Timing.txt). lotus/ripple/shield/stun tính theo khung
## của Coaching (khung 9 hoa sen, 15 gợn sóng, effect_frame áp khiên + choáng) cộng mốc "coaching".
const DT_ULT_SFX := {"ult_start": "01_Kinh", "cutin_in": "02_Cham", "cutin_hold": "03_GiacNgo", "coaching": "04_Mo",
		"lotus": "05_HoaSen", "ripple": "06_LanSong", "shield": "07_Khien", "stun": "08_Choang"}
const DT_SFX_READY := "09_HoiChieu"   # Coaching hồi xong, sẵn sàng tung lại
## Comic Ultimate của Bát Giới "Nạp Năng Lượng Giờ Trưa": 20 khung 540x960, cùng nhịp Ngộ Không (khung 012 giữ 440 ms),
## cutin 0.24-1.44 s, hết cutin mới tung Nghỉ Trưa (mốc: assets/fx/bat_gioi/comic_ultimate/Timing.txt).
const BG_CUTIN := preload("res://assets/fx/bat_gioi/comic_ultimate/FX_BatGioi_ComicUltimate_Cutin_v01.tres")
const BG_ULT_CUES := {"pop": 0.44, "cutin_hold": 0.68, "cutin_out": 1.12, "nghi_trua": 1.44}
const BG_SFX_DIR := "res://assets/sfx/bat_gioi/ultimate/SFX_BatGioi_Ult_%s.wav"
## Mốc -> file SFX (xem assets/fx/bat_gioi/comic_ultimate/Timing.txt). Mốc trong skill = "nghi_trua" + khung Nghỉ Trưa (30 fps):
## bite khung 16 (miếng cắn đầu), burp khung 35 (pose No, ợ), share effect_frame (pose Chia, áp buff), def_up/atk_up ngay sau.
const BG_ULT_SFX := {"cutin_in": "01_BongBong", "pop": "02_BatNay", "cutin_hold": "03_DoiBung", "cutin_out": "01_BongBong",
		"bite": "04_Ngoam", "burp": "05_O", "share": "06_ChiaSe", "def_up": "07_TangThu", "atk_up": "08_TangCong"}
const BG_SKILL_FRAMES := {"bite": 16.0, "burp": 35.0, "def_up": 47.0, "atk_up": 51.0}
const COACHING_VFX_PATH := "res://assets/fx/duong_tang/coaching/coaching_vfx.tscn"
const CoachingSkill := preload("res://core/skills/coaching_skill.gd")
const NghiTruaSkill := preload("res://core/skills/nghi_trua_skill.gd")
const NGHI_TRUA_VFX_PATH := "res://assets/fx/bat_gioi/nghi_trua/nghi_trua_vfx.tscn"
const SideMenu := preload("res://assets/ui/main/side_menu.gd")
const BattleField := preload("res://assets/ui/main/battle_field.gd")
const LootLayer := preload("res://assets/ui/main/loot_layer.gd")
const BounceButton := preload("res://assets/ui/main/bounce_button.gd")
const GameState := preload("res://core/economy/game_state.gd")
const StageModel := preload("res://core/economy/stage_model.gd")
const HeroProgress := preload("res://core/economy/hero_progress.gd")
const GameConfig := preload("res://core/game_config.gd")

static var _scene_cache: Dictionary = {}   # path -> PackedScene, xem chú thích ở MAIN_UI_PATH


static func _scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path]


const DEMO_PARTY_HP := 1000.0     # máu đội giả định khi chưa có GameState (chế độ demo/tool chụp ảnh)
const SAVE_INTERVAL := 5.0
const C_BAD := Color("ff6b6b")
const C_OK := Color("ffe27a")

const CANVAS := Vector2(941, 1672)
const PANEL_H := 372.0            # chiều cao panel nâng cấp
const BAR_BOTTOM_GAP := 0.0
const SIDE_MENU_GAP := 22.0       # khoảng cách từ đáy HUD tới nút phụ đầu tiên
const SIDE_NAMES := {"livestream": "Livestream Offline", "arena": "Đại Hội Bóc Phốt", "summon": "Chiêu Mộ", "quest": "Nhiệm vụ KPI", "settings": "Cài Đặt", "mail": "Hộp Thư"}
## main_ui.tscn: mặt đường y 1040..1310, chân nhân vật y 1235. Cắt phần trời phía trên cho vừa khung chiến đấu.
const BATTLE_CROP_TOP := 180.0
## 5 hero đội hình 2-2-1 trong main_ui (Hero = Ngộ Không, dẫn đầu hàng 1) — dùng làm "đồng đội" cho VFX skill đội (khiên, buff).
const TEAM_NODES := ["Hero", "Hero_BatGioi", "Hero_SaTang", "Hero_BachLong", "Hero_DuongTang"]

const SAMPLE := {
	"hud": {
		"name": "Tam Tạng CEO", "level": 12, "exp": 3400, "exp_max": 5000,
		"gold": 1250000, "merit": 3480, "stamina": 42, "stamina_max": 60,
		"stage_title": "CHƯƠNG 1-3", "stage_sub": "Phố Tây Thiên",
	},
	"panel": {
		"banhbao": 12500,
		"heroes": [
			{"id": "duong_tang", "level": 12, "cost": 1200},
			{"id": "ngo_khong", "level": 15, "cost": 3400},
			{"id": "bat_gioi", "level": 9, "cost": 860},
			{"id": "sa_tang", "level": 8, "cost": 720},
			{"id": "bach_long_ma", "level": 7, "cost": 540},
		],
	},
}

const HEROES := [
	{"id": "duong_tang", "name": "Đường Tăng", "role": "Buff", "initials": "ĐT", "color": Color("ffb02e"), "portrait": "UI_Avatar_DuongTang_v01"},
	{"id": "ngo_khong", "name": "Ngộ Không", "role": "DPS", "initials": "NK", "color": Color("ff6a2a"), "portrait": "UI_Avatar_NgoKhong_v01"},
	{"id": "bat_gioi", "name": "Bát Giới", "role": "Tank", "initials": "BG", "color": Color("f2578f")},
	{"id": "sa_tang", "name": "Sa Tăng", "role": "Hỗ trợ", "initials": "ST", "color": Color("3fa9ff")},
	{"id": "bach_long_ma", "name": "Bạch Long Mã", "role": "Speed", "initials": "BL", "color": Color("5fe0b8")},
]

## Ô 0 = Phân Thân Chạy Deadline (hồi chiêu thật, đọc combat.phan_than_cooldown); 3 ô còn lại vẫn là chỗ giữ chỗ.
## cooldown = số giây còn lại lúc dựng panel (0 = sẵn sàng).
const SKILLS := [
	{"id": "phan_than", "icon": "UI_Skill_PhanThan_v01", "cooldown": 0.0, "icon_inset": 7.0},
	{"id": "coaching", "icon": "UI_Skill_Coaching_v02", "cooldown": 0.0, "icon_inset": 7.0},
	{"id": "nghi_trua", "icon": "UI_Skill_NghiTrua_v01", "cooldown": 0.0, "icon_inset": 7.0},
	{"icon": "UI_Icon_Banhbao_v01", "cooldown": 8.0},
	{"icon": "UI_Icon_Stamina_v01", "cooldown": 14.0},
]

var hud            # HudBar (script qua preload nên khai báo không kiểu)
var upgrade_panel  # UpgradePanel
var nav            # NavBar
var side_menu      # SideMenu
var battle: Control
var main_ui: Control
var field: Node2D     # BattleField (quái + va chạm + đẩy lùi)
var loot: Node2D      # LootLayer (tài nguyên rơi)
var _phan_than_fx: Node2D
var _clone_wave: Node2D            # phân thân Target sau va chạm (clone_target_wave.gd)
var _ultimate: CanvasLayer          # Comic Ultimate (cutin) dùng chung
var _coaching_fx: Node2D
var _nghi_trua_fx: Node2D
var coaching = CoachingSkill.new()   # logic skill Buổi Coaching Thức Tỉnh (ô kỹ năng 1)
var nghi_trua = NghiTruaSkill.new()  # logic skill Nghỉ Trưa Nạp Năng Lượng của Bát Giới (ô kỹ năng 2): buff +ATK/+DEF cả đội
var _skill_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]   # giây hồi chiêu còn lại của từng ô kỹ năng (chỉ ô 0 chạy thật)
var _data := {}

var state                   # GameState (preload nên không kiểu)
## Có đọc/ghi user://save_progress.json không. Mặc định tắt khi chạy headless (QA/tool) để không đụng save thật.
var persist := true
var _dirty := false
var _refresh_queued := false
var _use_state := true      # false sau khi gọi set_data() thủ công (tool chụp ảnh) cho tới khi có sự kiện game mới
var _farm_btn: Control
var _farm_label: Label
var _save_timer: Timer


func _ready() -> void:
	# Tải sẵn mọi scene ngay khi mở màn (như preload cũ) để lần tung kỹ năng đầu tiên không bị khựng vì đọc đĩa.
	for path in [MAIN_UI_PATH, PHAN_THAN_VFX_PATH, COACHING_VFX_PATH, NGHI_TRUA_VFX_PATH]:
		_scene(path)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var insets := _safe_insets()
	_build(insets.x, insets.y)
	_init_state()


## (inset_top, inset_bottom) theo toạ độ canvas. Desktop = 0. Mobile: tai thỏ / thanh điều hướng.
func _safe_insets() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0:
		return Vector2.ZERO
	var k := CANVAS.y / win.y
	var top := maxf(0.0, float(safe.position.y)) * k
	var bottom := maxf(0.0, win.y - float(safe.end.y)) * k
	return Vector2(top, bottom)


func _build(inset_top: float, inset_bottom: float) -> void:
	for c in get_children():
		c.queue_free()

	var back := ColorRect.new()
	back.color = UIKit.C_NAVY
	back.size = CANVAS
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	# --- thanh menu (tính trước để biết chỗ của panel) ---
	nav = NavBar.new()
	nav.build(inset_bottom, {"nhan_su": 3, "cua_hang": 1})
	var nav_y: float = CANVAS.y - float(nav.total_height)
	nav.position = Vector2(0, nav_y)
	var panel_bottom: float = nav_y + NavBar.BAR_TOP     # panel kết thúc ở mép trên thanh menu
	var panel_y: float = panel_bottom - PANEL_H

	# --- khu chiến đấu ---
	battle = Control.new()
	battle.name = "BattleFrame"
	battle.position = Vector2.ZERO
	battle.size = Vector2(CANVAS.x, panel_y)
	battle.clip_contents = true
	battle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(battle)
	main_ui = _scene(MAIN_UI_PATH).instantiate()
	main_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_ui.position = Vector2(0, -(BATTLE_CROP_TOP + inset_bottom))
	battle.add_child(main_ui)

	# --- sân chiến đấu: quái chạy vào, va chạm, bị đẩy lùi, chết rơi tài nguyên (thêm sau Hero => vẽ đè lên) ---
	field = BattleField.new()
	field.name = "BattleField"
	main_ui.add_child(field)
	field.setup(main_ui.get_node("Hero"), main_ui.get_node("Hero_BatGioi"))
	field.coaching = coaching
	field.nghi_trua = nghi_trua
	if not nghi_trua.buff_applied.is_connected(_on_nghi_trua_buff):
		nghi_trua.buff_applied.connect(_on_nghi_trua_buff)
	_coaching_fx = null
	_nghi_trua_fx = null
	if not coaching.effect_applied.is_connected(_on_coaching_effect):
		coaching.effect_applied.connect(_on_coaching_effect)

	# --- HUD ---
	hud = HudBar.new()
	hud.build(inset_top)
	hud.plus_pressed.connect(func(k): currency_plus_pressed.emit(k))
	add_child(hud)

	# --- 2 cột nút phụ (Livestream / Bóc Phốt / Chiêu Mộ | KPI / Cài Đặt / Thư) dọc mép khu chiến đấu ---
	side_menu = SideMenu.new()
	side_menu.build({"livestream": 1, "mail": 3})
	side_menu.position = Vector2(0, hud.content_height + SIDE_MENU_GAP)
	side_menu.pressed.connect(_on_side_pressed)
	add_child(side_menu)

	# --- panel nâng cấp / kỹ năng / bánh bao ---
	upgrade_panel = UpgradePanel.new()
	upgrade_panel.position = Vector2(0, panel_y)
	upgrade_panel.build(HEROES, SKILLS)
	upgrade_panel.upgrade_pressed.connect(func(id):
		_on_upgrade(id)
		upgrade_pressed.emit(id))
	upgrade_panel.skill_pressed.connect(func(i):
		_on_skill_pressed(i)
		skill_pressed.emit(i))
	upgrade_panel.auto_toggled.connect(_on_auto_toggled)
	add_child(upgrade_panel)

	# --- tài nguyên rơi: vẽ trên HUD + panel để bay được vào chip/bánh bao ---
	loot = LootLayer.new()
	loot.name = "LootLayer"
	loot.ground_speed = main_ui.ROAD_PX_PER_SPEED * main_ui.run_speed
	loot.targets = {
		"gold": func() -> Vector2: return hud.position + hud.chip_icon_center("gold"),
		"merit": func() -> Vector2: return hud.position + hud.chip_icon_center("merit"),
		"banhbao": func() -> Vector2: return upgrade_panel.position + upgrade_panel.banhbao_icon_center(),
	}
	add_child(loot)
	loot.loot_collected.connect(_on_loot_collected)
	field.loot_dropped.connect(func(global_pos: Vector2, drops: Array) -> void: loot.spawn(loot.to_local(global_pos), drops))

	add_child(nav)
	nav.nav_pressed.connect(func(id): nav_pressed.emit(id))


func _init_state() -> void:
	if DisplayServer.get_name() == "headless":
		persist = false
	state = GameState.new()
	if persist:
		state.load_save()
	# bind SAU khi nạp: from_dict() thay ví mới nên signal phải nối vào ví hiện tại
	field.bind_state(state)
	upgrade_panel.set_auto(state.auto_skill)
	state.wallet.changed.connect(func(_m: float) -> void: _queue_refresh())
	state.stage_changed.connect(func(_s: int) -> void: _queue_refresh())
	state.party_wiped.connect(_on_party_wiped)
	field.stage_started.connect(func(_s: int, _b: bool) -> void: _queue_refresh())
	field.merit_gained.connect(func(_a: float) -> void: _queue_refresh())
	upgrade_panel.multiplier_changed.connect(func(_m: String) -> void: _queue_refresh())

	_farm_btn = BounceButton.new()
	_farm_btn.size = Vector2(250, 64)
	_farm_btn.position = Vector2(CANVAS.x - 250 - 24, battle.size.y - 64 - 18)
	_farm_btn.add_child(UIKit.framed(Rect2(0, 0, 250, 64), "BtnPurple", 22))
	_farm_label = UIKit.label("FARM TIẾP", 28, UIKit.C_CREAM, 6, HORIZONTAL_ALIGNMENT_CENTER)
	_farm_label.size = Vector2(250, 58)
	_farm_btn.add_child(_farm_label)
	_farm_btn.pressed.connect(_on_farm_pressed)
	_farm_btn.visible = false
	add_child(_farm_btn)
	move_child(_farm_btn, hud.get_index())      # dưới HUD/panel, trên khung chiến đấu

	if persist:
		_save_timer = Timer.new()
		_save_timer.wait_time = SAVE_INTERVAL
		_save_timer.timeout.connect(save_now)
		add_child(_save_timer)
		_save_timer.start()
	_refresh()


func _queue_refresh() -> void:
	_dirty = true
	_use_state = true
	if _refresh_queued:
		return
	_refresh_queued = true
	_refresh.call_deferred()      # gộp nhiều sự kiện cùng frame, chạy sau khi kills++ đã cập nhật


## Dựng lại HUD + panel từ GameState.
func _refresh() -> void:
	_refresh_queued = false
	if state == null or not _use_state:
		return
	var hd: Dictionary = SAMPLE["hud"].duplicate()
	hd["gold"] = state.gold
	hd["merit"] = state.wallet.display()
	hd["stage_title"] = "CHƯƠNG " + StageModel.label(state.stage)
	if StageModel.is_boss(state.stage):
		hd["stage_sub"] = "BOSS: " + str(GameConfig.stage()["boss"]["name"])
	else:
		hd["stage_sub"] = "Diệt %d/%d" % [mini(state.kills, StageModel.kills_needed(state.stage)), StageModel.kills_needed(state.stage)]
	var mode: int = upgrade_panel.mode()
	var rows: Array = []
	for h in HEROES:
		var q: Dictionary = state.progress.quote(h["id"], mode, state.wallet.merit)
		var st := "maxed" if q["maxed"] else ("ok" if int(q["levels"]) > 0 else "poor")
		rows.append({"id": h["id"], "level": state.progress.level(h["id"]), "cost": q["cost"], "state": st, "levels": maxi(1, int(q["levels"]))})
	_data = {"hud": hd, "panel": {"banhbao": SAMPLE["panel"]["banhbao"] if not _data.has("panel") else _data["panel"].get("banhbao", 0), "heroes": rows}}
	hud.set_data(hd)
	upgrade_panel.set_data(_data["panel"])
	var show_farm: bool = state.can_show_farm_button() or state.farm_hold
	_farm_btn.visible = show_farm
	if show_farm:
		if not state.farm_hold:
			_farm_label.text = "FARM TIẾP"
		else:
			_farm_label.text = "ĐÁNH BOSS" if StageModel.is_boss(state.stage + 1) else "ĐÁNH TIẾP"


## Nút phụ: chưa có tính năng thật, chỉ nhắc vui + phát side_pressed để nối sau.
func _on_side_pressed(id: String) -> void:
	upgrade_panel.toast("%s đang được thực tập sinh code, sếp chờ tí!" % SIDE_NAMES.get(id, id), C_OK)
	side_pressed.emit(id)


func _on_farm_pressed() -> void:
	state.set_farm_hold(not state.farm_hold)
	_queue_refresh()
	upgrade_panel.toast("Cày thêm cho đỡ nhục!" if state.farm_hold else "Chiến thôi sếp ơi!", C_OK)


func _on_party_wiped(n: int) -> void:
	upgrade_panel.toast("ĐỘI GỤC! Lùi 1 màn, đi cày thêm!" if n < 3 else "Gục %d lần liền! Bấm FARM TIẾP nhé" % n, C_BAD)
	_queue_refresh()


## Bấm nút giá của 1 tướng: nâng theo chế độ x1/x10/MAX; thiếu tiền thì rung thẻ + nhắc vui.
func _on_upgrade(hero_id: String) -> void:
	if state == null:
		return
	var before: int = state.progress.level(hero_id)
	var r: Dictionary = state.upgrade_hero(hero_id, upgrade_panel.mode())
	if r["ok"]:
		var atk0: float = HeroProgress.stat(hero_id, "atk", before)
		var atk1: float = HeroProgress.stat(hero_id, "atk", state.progress.level(hero_id))
		var pct: int = int(round((atk1 / maxf(atk0, 0.001) - 1.0) * 100.0))
		var nm: String = _hero_name(hero_id)
		upgrade_panel.toast("SẾP DUYỆT! %s +%d%% sức mạnh" % [nm, pct], C_OK)
		upgrade_panel.pop_card(hero_id)
		hud.pulse("merit")
	elif r["reason"] == "maxed":
		upgrade_panel.toast("%s đã tối đa, hết đường thăng chức!" % _hero_name(hero_id), UIKit.C_CREAM)
	else:
		upgrade_panel.shake_card(hero_id)
		upgrade_panel.toast("Thiếu Công đức! Đi cày KPI thêm đi!", C_BAD)
	_queue_refresh()


func _hero_name(hero_id: String) -> String:
	for h in HEROES:
		if h["id"] == hero_id:
			return h["name"]
	return hero_id


## Lưu tiến trình ngay (nếu bật persist và có thay đổi).
func save_now() -> void:
	if state == null or not persist or not _dirty:
		return
	if state.save():
		_dirty = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_now()


func _exit_tree() -> void:
	save_now()


func set_data(d: Dictionary) -> void:
	_use_state = false      # số liệu thủ công (tool chụp ảnh/test) thắng cho tới khi game phát sinh sự kiện mới
	_data = d.duplicate(true)
	hud.set_data(_data.get("hud", {}))
	upgrade_panel.set_data(_data.get("panel", {}))


## Nhặt xong 1 vật phẩm rơi: cộng vào số liệu hiển thị + nhún chip tương ứng.
## (Số liệu mẫu, chưa nối save/server.)
func _on_loot_collected(kind: String, amount: int) -> void:
	match kind:
		"gold":
			if state != null:
				state.gold += amount
				_queue_refresh()
			else:
				_data["hud"][kind] += amount
				hud.set_data(_data["hud"])
			hud.pulse(kind)
		"merit":
			# Công đức đã được cộng vào ví lúc quái chết (chính xác); viên ngọc rơi chỉ là hiệu ứng => chỉ nhún chip
			hud.pulse(kind)
		"banhbao":
			_data["panel"]["banhbao"] += amount
			upgrade_panel.set_data(_data["panel"])
			upgrade_panel.pulse_banhbao()
	resource_collected.emit(kind, amount)


func set_sample_data() -> void:
	set_data(SAMPLE)


## Tổng thời gian hồi (giây) của Phân Thân Chạy Deadline.
func phan_than_cooldown() -> float:
	return float(GameConfig.combat()["phan_than_cooldown"])


## Giây hồi chiêu còn lại của ô kỹ năng i (0 = sẵn sàng).
func skill_cooldown_left(i: int) -> float:
	return _skill_cd[i] if i >= 0 and i < _skill_cd.size() else 0.0


## Bấm ô kỹ năng. Ô 0 = Phân Thân, ô 1 = Buổi Coaching Thức Tỉnh: đang hồi thì nhắc, sẵn sàng thì tung rồi hồi. Trả true nếu đã tung.
func _on_skill_pressed(i: int) -> bool:
	if i == 1:
		return cast_coaching()
	if i == 2:
		return cast_nghi_trua()
	if i != 0:
		return false
	if _skill_cd[0] > 0.0:
		upgrade_panel.toast("Phân Thân còn %ds nữa mới nộp được deadline!" % ceili(_skill_cd[0]), C_BAD)
		return false
	cast_phan_than()
	_skill_cd[0] = phan_than_cooldown()
	upgrade_panel.set_skill_cooldown(0, _skill_cd[0], phan_than_cooldown())
	return true


func _process(delta: float) -> void:
	if _skill_cd[0] > 0.0 and upgrade_panel != null:
		_skill_cd[0] = maxf(_skill_cd[0] - delta, 0.0)
		upgrade_panel.set_skill_cooldown(0, _skill_cd[0], phan_than_cooldown())
	_tick_coaching(delta)
	_tick_nghi_trua(delta)
	_auto_cast_skills()


## Công tắc AUTO (nút AUTO ở hàng kỹ năng): lưu vào GameState, nhắc vui. Tắt = hero ngừng tự tung kỹ năng (chiêu đang tung dở vẫn chạy hết).
func _on_auto_toggled(on: bool) -> void:
	if state != null:
		state.auto_skill = on
		_dirty = true
	upgrade_panel.toast("AUTO BẬT: sếp cứ ngồi chơi!" if on else "AUTO TẮT: tự bấm kỹ năng nhé sếp!", C_OK if on else UIKit.C_CREAM)


func is_auto_skill() -> bool:
	return upgrade_panel != null and upgrade_panel.is_auto_on()


## AUTO bật: kỹ năng hero nào hồi xong thì tự tung, nhưng chỉ khi đang giao tranh (có quái trong tầm, không nghỉ giữa màn)
## để khỏi phí chiêu. Chỉ 3 ô kỹ năng hero (0 Phân Thân, 1 Coaching, 2 Nghỉ Trưa); ô 3-4 là chỗ giữ chỗ.
func _auto_cast_skills() -> void:
	if not is_auto_skill() or field == null or not field.in_combat():
		return
	if _skill_cd[0] <= 0.0:
		_on_skill_pressed(0)
	if coaching.is_ready():
		cast_coaching()
	if nghi_trua.is_ready():
		cast_nghi_trua()


## Nghỉ Trưa Nạp Năng Lượng (Bát Giới): buff +15% tấn công, +10% phòng thủ cả đội. Logic ở core/skills/nghi_trua_skill.gd, hình (4 key pose) ở nghi_trua_vfx.gd.
func _tick_nghi_trua(delta: float) -> void:
	var was_cd: float = nghi_trua.cooldown_left
	nghi_trua.tick(delta)
	if upgrade_panel != null and (was_cd > 0.0 or nghi_trua.cooldown_left > 0.0):
		_skill_cd[2] = nghi_trua.cooldown_left
		upgrade_panel.set_skill_cooldown(2, nghi_trua.cooldown_left, nghi_trua.cfg("cooldown"), false)


## Tung Nghỉ Trưa. Trả false (kèm toast) nếu đang hồi / đang tung dở.
func cast_nghi_trua() -> bool:
	if not nghi_trua.is_ready():
		if upgrade_panel != null and nghi_trua.cooldown_left > 0.0:
			upgrade_panel.toast("Bát Giới còn %ds nữa mới được nghỉ trưa tiếp!" % ceili(nghi_trua.cooldown_left), C_BAD)
		return false
	if USE_COMIC_ULTIMATE:
		if _ultimate == null:
			_ultimate = ComicUltimate.new()
			add_child(_ultimate)
		if _ultimate.is_playing():
			return false                      # đang chiếu cutin (của Bát Giới hoặc hero khác)
		_ultimate.play(BG_CUTIN, _bg_ult_cues(), _bg_ult_sounds())
		_start_nghi_trua_after_cutin()
		return true
	_start_nghi_trua()
	return true


func _start_nghi_trua_after_cutin() -> void:
	await _ultimate.cutin_finished
	if nghi_trua.is_ready():
		_start_nghi_trua()


## Phần tung Nghỉ Trưa thật (sau cutin): hồi chiêu, logic buff và VFX.
func _start_nghi_trua() -> void:
	if _nghi_trua_fx == null:
		_nghi_trua_fx = _scene(NGHI_TRUA_VFX_PATH).instantiate()
		main_ui.add_child(_nghi_trua_fx)          # thêm sau Hero => vẽ đè lên Hero
		_nghi_trua_fx.z_index = BattleField.Z_SKILL_FX
	nghi_trua.cast()
	_skill_cd[2] = nghi_trua.cooldown_left
	if upgrade_panel != null:
		upgrade_panel.set_skill_cooldown(2, nghi_trua.cooldown_left, nghi_trua.cfg("cooldown"))
	var allies: Array = []
	for n in TEAM_NODES:
		var h := main_ui.get_node_or_null(n)
		if h != null:
			allies.append(h)
	_nghi_trua_fx.play(main_ui.get_node("Hero_BatGioi"), allies)


func _on_nghi_trua_buff(atk_m: float, def_m: float) -> void:
	if upgrade_panel != null:
		upgrade_panel.toast("Nạp năng lượng xong! +%d%% công, +%d%% thủ" % [roundi((atk_m - 1.0) * 100.0), roundi((def_m - 1.0) * 100.0)])


## Buổi Coaching Thức Tỉnh (Đường Tăng): khiên cho đội + choáng quái. Logic ở core/skills/coaching_skill.gd, hình ở coaching_vfx.gd.
func _tick_coaching(delta: float) -> void:
	var was_cd: float = coaching.cooldown_left
	coaching.tick(delta, state.party_max() if state != null else DEMO_PARTY_HP)
	if was_cd > 0.0 and coaching.cooldown_left <= 0.0:
		_play_sfx(DT_SFX_DIR % DT_SFX_READY)
	if upgrade_panel != null and (was_cd > 0.0 or coaching.cooldown_left > 0.0):
		_skill_cd[1] = coaching.cooldown_left
		upgrade_panel.set_skill_cooldown(1, coaching.cooldown_left, coaching.cfg("cooldown"), false)
	if _coaching_fx != null:
		_coaching_fx.set_shield(coaching.shield_left, coaching.cfg("shield_duration"), coaching.shield / maxf(coaching.shield_total, 0.001))


## Tung Coaching. Trả false (kèm toast) nếu đang hồi / đang tung dở.
func cast_coaching() -> bool:
	if not coaching.is_ready():
		if upgrade_panel != null and coaching.cooldown_left > 0.0:
			upgrade_panel.toast("Coaching còn %ds nữa mới họp lại được!" % ceili(coaching.cooldown_left), C_BAD)
		return false
	if USE_COMIC_ULTIMATE:
		if _ultimate == null:
			_ultimate = ComicUltimate.new()
			add_child(_ultimate)
		if _ultimate.is_playing():
			return false                      # đang chiếu cutin (của Đường Tăng hoặc hero khác)
		_ultimate.play(DT_CUTIN, _dt_ult_cues(), _dt_ult_sounds())
		_start_coaching_after_cutin()
		return true
	_start_coaching()
	return true


func _start_coaching_after_cutin() -> void:
	await _ultimate.cutin_finished
	if coaching.is_ready():
		_start_coaching()


## Phần tung Coaching thật (sau cutin): hồi chiêu, logic khiên/choáng và VFX.
func _start_coaching() -> void:
	if _coaching_fx == null:
		_coaching_fx = _scene(COACHING_VFX_PATH).instantiate()
		main_ui.add_child(_coaching_fx)           # thêm sau Hero => vẽ đè lên Hero
		_coaching_fx.z_index = BattleField.Z_SKILL_FX
	coaching.cast()
	_skill_cd[1] = coaching.cooldown_left
	if upgrade_panel != null:
		upgrade_panel.set_skill_cooldown(1, coaching.cooldown_left, coaching.cfg("cooldown"))
	var allies: Array = []
	for n in TEAM_NODES:
		var h := main_ui.get_node_or_null(n)
		if h != null:
			allies.append(h)
	_coaching_fx.play(main_ui.get_node("Hero_DuongTang"), allies, func() -> Array:
		var out: Array = []
		for p in field.enemy_feet():
			out.append(field.to_global(p))
		return out)


func _on_coaching_effect(_shield: float, stun_s: float) -> void:
	field.stun_all(stun_s, coaching.cfg("boss_stun_mult"))


## Tung VFX "Phân Thân Chạy Deadline" của Ngộ Không.
## Nhát trúng đầu gây sát thương quái gần nhất, rồi mỗi quái còn sống bị 1 phân thân đánh 1 lần (clone_target_wave.gd).
## target = điểm đích theo toạ độ main_ui (mặc định: lao tới quái gần đội nhất, chưa có quái thì bên phải Hero).
func cast_phan_than(target: Vector2 = Vector2.INF) -> void:
	if _phan_than_fx == null:
		_phan_than_fx = _scene(PHAN_THAN_VFX_PATH).instantiate()
		main_ui.add_child(_phan_than_fx)     # thêm sau Hero => vẽ đè lên Hero
		_phan_than_fx.z_index = BattleField.Z_SKILL_FX
		_phan_than_fx.clone_hit.connect(_on_phan_than_hit)
		# "Phân thân sau va chạm": sau nhát trúng đầu 0.24 s, mỗi quái còn sống có 1 phân thân đánh tại chỗ (mỗi quái 1 lần sát thương)
		_clone_wave = CloneTargetWave.new()
		main_ui.add_child(_clone_wave)
		_clone_wave.z_index = BattleField.Z_SKILL_FX
	if target == Vector2.INF:
		var e: Node2D = field.front_enemy()
		if e != null:
			# đích = vị trí NGỰC phân thân khi tới nơi (chân quái - 124px); trừ ~40px để nhát chém rơi đúng vào quái
			target = Vector2(e.position.x - 40.0, e.position.y - 124.0)
	if USE_COMIC_ULTIMATE:
		_play_ngo_ultimate()
		return
	_clone_wave.begin(field)
	_phan_than_fx.play(main_ui.get_node("Hero"), target)


var _ngo_sfx_cache := {}


var _dt_sfx_cache := {}
var _bg_sfx_cache := {}


func _bg_ult_sounds() -> Dictionary:
	if _bg_sfx_cache.is_empty():
		for id in BG_ULT_SFX:
			var st := load(BG_SFX_DIR % BG_ULT_SFX[id]) as AudioStream
			if st != null:
				_bg_sfx_cache[id] = st
	return _bg_sfx_cache


## Mốc Ultimate Bát Giới: cutin + các khung chính của Nghỉ Trưa (tính từ lúc hết cutin).
func _bg_ult_cues() -> Dictionary:
	var c: float = BG_ULT_CUES["nghi_trua"]
	var cues := BG_ULT_CUES.duplicate()
	for id in BG_SKILL_FRAMES:
		cues[id] = c + nghi_trua.frame_time(BG_SKILL_FRAMES[id])
	cues["share"] = c + nghi_trua.effect_time()
	return cues
var _sfx_player: AudioStreamPlayer


func _dt_ult_sounds() -> Dictionary:
	if _dt_sfx_cache.is_empty():
		for id in DT_ULT_SFX:
			var st := load(DT_SFX_DIR % DT_ULT_SFX[id]) as AudioStream
			if st != null:
				_dt_sfx_cache[id] = st
	return _dt_sfx_cache


## Mốc Ultimate Đường Tăng: cutin + các khung chính của Coaching (tính từ lúc hết cutin).
func _dt_ult_cues() -> Dictionary:
	var c: float = DT_ULT_CUES["coaching"]
	var cues := DT_ULT_CUES.duplicate()
	cues["lotus"] = c + coaching.frame_time(CoachingSkill.FRAME_CAST)
	cues["ripple"] = c + coaching.frame_time(CoachingSkill.FRAME_PEAK)
	cues["shield"] = c + coaching.effect_time()
	cues["stun"] = c + coaching.effect_time()
	return cues


## Phát 1 tiếng lẻ (ngoài Ultimate), vd. báo hồi chiêu xong.
func _play_sfx(path: String) -> void:
	var st := load(path) as AudioStream
	if st == null:
		return
	if _sfx_player == null:
		_sfx_player = AudioStreamPlayer.new()
		_sfx_player.bus = &"Master"
		_sfx_player.volume_db = -3.0
		add_child(_sfx_player)
	_sfx_player.stream = st
	_sfx_player.play()


func _ngo_ult_sounds() -> Dictionary:
	if _ngo_sfx_cache.is_empty():
		for id in NGO_ULT_SFX:
			var st := load(NGO_SFX_DIR % NGO_ULT_SFX[id]) as AudioStream
			if st != null:
				_ngo_sfx_cache[id] = st
	return _ngo_sfx_cache


## Comic Ultimate: cutin trước, hết cutin (1.44 s) Ngộ Không lao lên, va chạm đầu đúng 1.84 s,
## phân thân Target ra 2.08 s, đánh toàn bộ mục tiêu 2.72 s. Mục tiêu chọn lúc hết cutin (quái có thể đã di chuyển).
func _play_ngo_ultimate() -> void:
	if _ultimate == null:
		_ultimate = ComicUltimate.new()
		add_child(_ultimate)
	if _ultimate.is_playing() or _phan_than_fx.is_playing():
		return
	_ultimate.play(NGO_CUTIN, NGO_ULT_CUES, _ngo_ult_sounds())
	await _ultimate.cutin_finished
	if not is_instance_valid(_phan_than_fx) or not is_instance_valid(main_ui):
		return
	var target := Vector2.INF
	var e: Node2D = field.front_enemy()
	if e != null:
		target = Vector2(e.position.x - 40.0, e.position.y - 124.0)
	_clone_wave.begin(field)
	_phan_than_fx.play(main_ui.get_node("Hero"), target, NGO_ULT_DASH_FRAME, NGO_ULT_HIT_AFTER)


## Nhát chém của Deadline Sprint: nhát đầu (index 0) là "va chạm đầu" -> đánh quái gần nhất + gọi đợt phân thân Target;
## các nhát sau chỉ là hình (sát thương đã do phân thân Target chia đều, mỗi quái 1 lần).
func _on_phan_than_hit(index: int, pos: Vector2) -> void:
	if index == 0:
		_clone_wave.first_impact(pos)
