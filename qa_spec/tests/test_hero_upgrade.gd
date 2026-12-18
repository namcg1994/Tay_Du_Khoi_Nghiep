extends RefCounted
## Nâng cấp hero bằng Công đức (CORE-05): công thức khớp tools/balance_sim.py, ví, trần cấp, x1/x10/MAX,
## config thiếu/hỏng, save/load, nối UI (main_screen). Số tham chiếu lấy từ balance_sim.py (python3 -I tools/balance_sim.py).
## TC-ECO-01..12

const GameConfig := preload("res://core/game_config.gd")
const Wallet := preload("res://core/economy/wallet.gd")
const HeroProgress := preload("res://core/economy/hero_progress.gd")
const StageModel := preload("res://core/economy/stage_model.gd")
const CombatModel := preload("res://core/economy/combat_model.gd")
const GameState := preload("res://core/economy/game_state.gd")
const Bot := preload("res://core/economy/balance_bot.gd")

const SCENE := "res://assets/ui/main/main_screen.tscn"
const TMP := "user://qa_tmp_"


func _eq(a, b, path: String, out: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s/%s chỉ có ở một phía" % [path, k])
			else:
				_eq(a[k], b[k], path + "/" + str(k), out)
		for k in b:
			if not a.has(k):
				out.append("%s/%s chỉ có ở một phía" % [path, k])
	elif (a is float or a is int) and (b is float or b is int):
		if absf(float(a) - float(b)) > 1e-9:
			out.append("%s: %s != %s" % [path, str(a), str(b)])
	elif a != b:
		out.append("%s: %s != %s" % [path, str(a), str(b)])


func test_config_defaults_match_json(r) -> void:
	GameConfig.reset()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(GameConfig.PATH))
	r.check("TC-ECO-01", parsed is Dictionary, "data/game_config.json là JSON hợp lệ")
	if not (parsed is Dictionary):
		return
	var diff: Array = []
	_eq(GameConfig.DEFAULTS, parsed, "", diff)
	r.check("TC-ECO-01", diff.is_empty(), "DEFAULTS khớp JSON: %s" % str(diff))
	r.check("TC-ECO-01", GameConfig.load_file(), "nạp file thật không báo lỗi (%s)" % GameConfig.last_error)


func test_config_missing_or_broken_falls_back(r) -> void:
	var ok_missing := GameConfig.load_file("user://khong_ton_tai.json")
	r.check("TC-ECO-02", not ok_missing and GameConfig.last_error != "", "file thiếu: báo lỗi")
	r.approx("TC-ECO-02", float(GameConfig.hero_upgrade()["cost_base"]), 60.0, 1e-9, "file thiếu: dùng mặc định")

	var f := FileAccess.open(TMP + "broken.json", FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	r.check("TC-ECO-02", not GameConfig.load_file(TMP + "broken.json"), "JSON hỏng: báo lỗi")
	r.approx("TC-ECO-02", float(GameConfig.stage()["enemy_hp0"]), 70.0, 1e-9, "JSON hỏng: dùng mặc định")

	# thiếu khoá + sai kiểu: khoá hợp lệ vẫn được dùng, phần còn lại lấy mặc định
	f = FileAccess.open(TMP + "partial.json", FileAccess.WRITE)
	f.store_string('{"hero_upgrade": {"cost_base": 100, "level_cap": "năm mươi"}}')
	f.close()
	GameConfig.load_file(TMP + "partial.json")
	r.approx("TC-ECO-02", float(GameConfig.hero_upgrade()["cost_base"]), 100.0, 1e-9, "khoá hợp lệ được áp dụng")
	r.approx("TC-ECO-02", float(GameConfig.hero_upgrade()["level_cap"]), 50.0, 1e-9, "khoá sai kiểu rơi về mặc định")
	r.check("TC-ECO-02", GameConfig.last_error != "", "có báo khoá sai kiểu")
	GameConfig.reset()
	GameConfig.load_file()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP + "broken.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP + "partial.json"))


func test_formulas_match_balance_sim(r) -> void:
	GameConfig.reset()
	# Python: hero_stat(100, L) = 100 × 1.09^(L-1) × 1.2^(L//10)  ; hero_cost(hero, L)
	var base100 := {1: 100.0, 9: 199.2563, 10: 260.6272, 25: 1139.196, 50: 16974.7986}
	for lv in base100:
		# ngo_khong: atk gốc 28 -> khớp 0.28 × bảng 100
		r.approx("TC-ECO-03", HeroProgress.stat("ngo_khong", "atk", lv), 28.0 * base100[lv] / 100.0, 0.01 * base100[lv] / 100.0 + 0.001, "ATK Ngộ Không Lv%d" % lv)
	var cost_ngo := {1: 75.0, 9: 213.944, 10: 243.8961, 25: 1740.9155, 50: 46067.9598}
	for lv in cost_ngo:
		r.approx("TC-ECO-03", HeroProgress.cost("ngo_khong", lv), cost_ngo[lv], 0.01, "giá Ngộ Không Lv%d" % lv)
	r.approx("TC-ECO-03", HeroProgress.cost("bat_gioi", 1), 54.0, 1e-9, "giá Bát Giới Lv1 = 54")
	r.approx("TC-ECO-03", HeroProgress.cost("bat_gioi", 50), 33168.931, 0.01, "giá Bát Giới Lv50")
	# mốc x1.2 mỗi 10 cấp: Lv10 / Lv9 = 1.09 × 1.2
	r.approx("TC-ECO-03", HeroProgress.stat("duong_tang", "hp", 10) / HeroProgress.stat("duong_tang", "hp", 9), 1.09 * 1.2, 1e-9, "mốc Lv10 nhảy x1.2")


func test_enemy_and_fight_match_balance_sim(r) -> void:
	GameConfig.reset()
	var e1 := StageModel.base_enemy(1)
	r.approx("TC-ECO-04", e1["hp"], 70.0, 1e-9, "HP quái màn 1")
	r.approx("TC-ECO-04", e1["atk"], 9.0, 1e-9, "ATK quái màn 1")
	r.approx("TC-ECO-04", e1["def"], 3.15, 1e-9, "DEF quái màn 1 = 0.35 × ATK")
	r.approx("TC-ECO-04", e1["merit"], 5.0, 1e-9, "Công đức quái màn 1")
	var e10 := StageModel.base_enemy(10)
	r.approx("TC-ECO-04", e10["hp"], 227.63639648, 1e-6, "HP quái màn 10")
	r.approx("TC-ECO-04", e10["atk"], 25.97856820, 1e-6, "ATK quái màn 10")
	var e25 := StageModel.base_enemy(25)
	r.approx("TC-ECO-04", e25["hp"], 1624.85447970, 1e-5, "HP quái màn 25")
	r.check("TC-ECO-05", StageModel.is_boss(10) and StageModel.is_boss(20) and not StageModel.is_boss(9), "boss mỗi 10 màn")
	var boss := StageModel.enemy(10, "boss")
	r.approx("TC-ECO-05", boss["hp"], e10["hp"] * 16.0, 1e-6, "boss HP x16")
	r.approx("TC-ECO-05", boss["atk"], e10["atk"] * 2.0, 1e-6, "boss ATK x2")
	r.check("TC-ECO-05", StageModel.spawn_list(10).size() == 1, "màn boss chỉ có 1 boss")
	var normal := StageModel.spawn_list(3)
	r.check("TC-ECO-05", normal.size() == 10, "màn thường 10 quái (có %d)" % normal.size())
	var counts := {}
	for e in normal:
		counts[e["type"]] = int(counts.get(e["type"], 0)) + 1
	r.check("TC-ECO-05", counts.get("thuc_tap", 0) == 5 and counts.get("quan_ly", 0) == 3 and counts.get("deadline", 0) == 2, "tỉ lệ loại quái 5/3/2: %s" % str(counts))

	var lv1 := {"duong_tang": 1, "ngo_khong": 1, "bat_gioi": 1, "sa_tang": 1, "bach_long_ma": 1}
	var f1 := CombatModel.fight_stage(lv1, 1)
	r.approx("TC-ECO-06", f1["time"], 29.3238192, 0.01, "thời gian màn 1 (balance_sim)")
	r.check("TC-ECO-06", f1["alive"], "đội Lv1 qua được màn 1")
	r.approx("TC-ECO-06", f1["team_dps"], 55.2227, 0.01, "DPS đội Lv1")
	r.approx("TC-ECO-06", f1["party_hp"], 660.0, 0.01, "HP đội Lv1")
	var lv2 := {"duong_tang": 10, "ngo_khong": 12, "bat_gioi": 8, "sa_tang": 8, "bach_long_ma": 8}
	var f2 := CombatModel.fight_stage(lv2, 10)
	r.approx("TC-ECO-06", f2["time"], 27.98210, 0.05, "thời gian boss chương 1 (balance_sim)")
	r.approx("TC-ECO-06", f2["party_hp"], 1414.0563, 0.05, "HP đội ở bộ cấp mẫu")


func test_wallet_and_upgrade_rules(r) -> void:
	GameConfig.reset()
	var w := Wallet.new(20.0)
	var changes := []
	w.changed.connect(func(m: float) -> void: changes.append(m))
	w.add(-5.0)
	w.add(NAN)
	w.add(INF)
	w.add(0.0)
	r.approx("TC-ECO-07", w.merit, 20.0, 1e-9, "add âm/NaN/INF/0 bị bỏ qua")
	r.check("TC-ECO-07", changes.is_empty(), "không phát signal khi add không hợp lệ")
	r.check("TC-ECO-07", not w.spend(21.0) and w.merit == 20.0, "spend quá số dư: từ chối, không đổi ví")
	r.check("TC-ECO-07", not w.spend(-1.0) and w.merit == 20.0, "spend số âm bị từ chối")
	r.check("TC-ECO-07", w.spend(20.0) and w.merit == 0.0, "spend đúng số dư còn 0")

	# 20 Công đức đủ nâng ngay 1 hero (giá rẻ nhất Bát Giới 54? -> chưa đủ). Khởi điểm 20 chưa đủ => cần farm 1-2 quái.
	var p := HeroProgress.new()
	var wl := Wallet.new(20.0)
	var u := p.upgrade("bat_gioi", 1, wl)
	r.check("TC-ECO-08", not u["ok"] and u["reason"] == "poor" and p.level("bat_gioi") == 1 and wl.merit == 20.0, "thiếu tiền: không đổi cấp, không trừ ví")
	wl.add(34.0)   # 54 = giá Bát Giới Lv1
	u = p.upgrade("bat_gioi", 1, wl)
	r.check("TC-ECO-08", u["ok"] and p.level("bat_gioi") == 2 and absf(wl.merit) < 1e-9, "đủ tiền: lên Lv2, trừ đúng 54")
	r.check("TC-ECO-08", p.upgrade("khong_co", 1, wl)["reason"] == "unknown_hero", "hero lạ bị từ chối")

	# spam bấm: không bao giờ âm ví và tổng chi == tổng giá đã nâng
	var ps := HeroProgress.new()
	var ws := Wallet.new(1000.0)
	var spent := 0.0
	for i in 200:
		var res := ps.upgrade("ngo_khong", 1, ws)
		if res["ok"]:
			spent += res["cost"]
	r.check("TC-ECO-08", ws.merit >= 0.0, "spam bấm: ví không âm (%.4f)" % ws.merit)
	r.approx("TC-ECO-08", ws.merit + spent, 1000.0, 1e-6, "spam bấm: tiền được bảo toàn")
	var expect := 0.0
	for lv in range(1, ps.level("ngo_khong")):
		expect += HeroProgress.cost("ngo_khong", lv)
	r.approx("TC-ECO-08", spent, expect, 1e-6, "tổng chi == tổng giá các cấp đã lên")


func test_cap_and_bulk_modes(r) -> void:
	GameConfig.reset()
	var p := HeroProgress.new()
	var w := Wallet.new(1.0e9)
	var res := p.upgrade("duong_tang", HeroProgress.MODE_MAX, w)
	r.check("TC-ECO-09", res["ok"] and p.level("duong_tang") == 50 and p.is_maxed("duong_tang"), "MAX đủ tiền: lên trần Lv50")
	r.check("TC-ECO-09", p.upgrade("duong_tang", 1, w)["reason"] == "maxed", "đã trần: từ chối 'maxed'")
	var q := p.quote("duong_tang", 10, w.merit)
	r.check("TC-ECO-09", q["maxed"], "quote báo maxed")

	# x10 mua từng phần: ngân sách chỉ đủ k < 10 cấp => mua k cấp
	var p2 := HeroProgress.new()
	var budget := HeroProgress.cost("ngo_khong", 1) + HeroProgress.cost("ngo_khong", 2) + HeroProgress.cost("ngo_khong", 3) + 0.5
	var q2 := p2.quote("ngo_khong", 10, budget)
	r.check("TC-ECO-10", q2["levels"] == 3, "x10 với tiền đủ 3 cấp => mua 3 (có %d)" % q2["levels"])
	var w2 := Wallet.new(budget)
	var u2 := p2.upgrade("ngo_khong", 10, w2)
	r.check("TC-ECO-10", u2["ok"] and p2.level("ngo_khong") == 4, "x10 mua từng phần: Lv1->Lv4")
	r.approx("TC-ECO-10", w2.merit, 0.5, 1e-6, "chỉ trừ đúng 3 cấp")
	# không đủ cả 1 cấp: levels=0, cost = giá 1 cấp
	var q3 := HeroProgress.new().quote("ngo_khong", 10, 1.0)
	r.check("TC-ECO-10", q3["levels"] == 0 and absf(q3["cost"] - 75.0) < 1e-9, "không đủ: levels=0, cost=giá 1 cấp")
	# MAX gần trần: chỉ mua phần còn lại
	var p3 := HeroProgress.new()
	p3.levels["sa_tang"] = 48
	var q4 := p3.quote("sa_tang", HeroProgress.MODE_MAX, 1.0e9)
	r.check("TC-ECO-10", q4["levels"] == 2, "MAX ở Lv48 chỉ mua 2 cấp còn lại")
	# x10 gần trần
	var q5 := p3.quote("sa_tang", 10, 1.0e9)
	r.check("TC-ECO-10", q5["levels"] == 2, "x10 ở Lv48 bị kẹp theo trần")


func test_save_load_roundtrip(r) -> void:
	GameConfig.reset()
	var path := TMP + "save.json"
	var abs_path := ProjectSettings.globalize_path(path)
	for ext in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(abs_path + ext)
	var a := GameState.new()
	a.wallet.add(1234.5)
	a.progress.levels["ngo_khong"] = 17
	a.progress.levels["bat_gioi"] = 9
	a.stage = 12
	a.best_stage = 14
	a.gold = 777
	a.defeats_in_row = 2
	r.check("TC-ECO-11", a.save(path), "ghi save thành công")
	var b := GameState.new()
	r.check("TC-ECO-11", b.load_save(path), "nạp save thành công")
	r.check("TC-ECO-11", b.progress.level("ngo_khong") == 17 and b.progress.level("bat_gioi") == 9 and b.progress.level("sa_tang") == 1, "cấp hero được khôi phục")
	r.approx("TC-ECO-11", b.wallet.merit, a.wallet.merit, 1e-6, "ví Công đức được khôi phục")
	r.check("TC-ECO-11", b.stage == 12 and b.best_stage == 14 and b.gold == 777 and b.defeats_in_row == 2, "màn/vàng/thua liên tiếp được khôi phục")
	r.approx("TC-ECO-11", b.party_hp, b.party_max(), 1e-6, "nạp xong đội đầy máu")

	# lưu lần 2 => có .bak; file chính hỏng => nạp từ .bak
	a.wallet.add(10.0)
	a.save(path)
	r.check("TC-ECO-11", FileAccess.file_exists(path + ".bak"), "có bản .bak của lần lưu trước")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{hỏng")
	f.close()
	var c := GameState.new()
	r.check("TC-ECO-12", c.load_save(path), "file chính hỏng: nạp từ .bak")
	r.check("TC-ECO-12", c.progress.level("ngo_khong") == 17, "bản .bak có đủ dữ liệu")
	# cả hai hỏng => false, giữ trạng thái mới tinh
	f = FileAccess.open(path + ".bak", FileAccess.WRITE)
	f.store_string("rác")
	f.close()
	var d := GameState.new()
	r.check("TC-ECO-12", not d.load_save(path), "cả file chính và .bak hỏng: trả false")
	r.check("TC-ECO-12", d.progress.level("ngo_khong") == 1 and d.stage == 1, "hỏng hết: game mới, không crash")
	# thiếu file: false êm
	r.check("TC-ECO-12", not GameState.new().load_save(TMP + "khong_co.json"), "chưa có save: false êm")
	# dữ liệu sai miền: cấp 999 / âm bị kẹp, merit âm bị từ chối
	var e := GameState.new()
	r.check("TC-ECO-12", not e.from_dict({"version": 1, "merit": -5, "levels": {}}), "merit âm bị từ chối")
	r.check("TC-ECO-12", e.from_dict({"version": 1, "merit": 5, "levels": {"ngo_khong": 999, "bat_gioi": -3, "ma_la": 5}}), "dict hợp lệ nhưng cấp bất thường được nạp")
	r.check("TC-ECO-12", e.progress.level("ngo_khong") == 50 and e.progress.level("bat_gioi") == 1, "cấp bị kẹp [1,50]")
	r.check("TC-ECO-12", not e.progress.levels.has("ma_la"), "id hero lạ bị bỏ")
	for ext in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(abs_path + ext)


func test_ui_wiring(r) -> void:
	GameConfig.reset()
	var s: Control = (load(SCENE) as PackedScene).instantiate()
	s.persist = false
	await r.mount(s)
	await r.frames(2)
	r.check("TC-ECO-13", s.state != null, "main_screen có GameState")
	r.approx("TC-ECO-13", s.state.wallet.display(), 20.0, 0.5, "khởi điểm 20 Công đức")
	# nút giá hiển thị đúng giá Lv1 của Bát Giới (54) và nút xám khi thiếu tiền
	var card: Dictionary = s.upgrade_panel._cards["bat_gioi"]
	r.check("TC-ECO-13", card["cost"].text == "54", "giá Bát Giới hiển thị '%s'" % card["cost"].text)
	r.check("TC-ECO-13", card["btn"].modulate.r < 0.9, "thiếu tiền: nút xám")
	var before: int = s.state.progress.level("bat_gioi")
	s._on_upgrade("bat_gioi")
	r.check("TC-ECO-13", s.state.progress.level("bat_gioi") == before and s.state.wallet.display() == 20, "bấm khi thiếu tiền: không đổi cấp/ví")
	# cấp tiền -> bấm qua nút thật
	s.state.wallet.add(100.0)
	await r.frames(2)
	card = s.upgrade_panel._cards["bat_gioi"]
	r.check("TC-ECO-14", card["btn"].modulate.r > 0.95, "đủ tiền: nút sáng")
	var emitted := []
	s.upgrade_pressed.connect(func(id: String) -> void: emitted.append(id))
	card["btn"].pressed.emit()
	await r.frames(2)
	r.check("TC-ECO-14", s.state.progress.level("bat_gioi") == before + 1, "bấm nút: Bát Giới lên 1 cấp")
	r.check("TC-ECO-14", emitted == ["bat_gioi"], "vẫn phát upgrade_pressed")
	r.check("TC-ECO-14", s.upgrade_panel._cards["bat_gioi"]["level"].text.begins_with("Lv.%d" % (before + 1)), "thẻ hiển thị cấp mới")
	# viên ngọc Công đức rơi chỉ là hiệu ứng: nhặt không cộng thêm
	var m0: float = s.state.wallet.merit
	s._on_loot_collected("merit", 999)
	r.approx("TC-ECO-14", s.state.wallet.merit, m0, 1e-9, "nhặt ngọc Công đức không cộng đúp")
	# Vàng nhặt được cộng vào state.gold
	var g0: int = s.state.gold
	s._on_loot_collected("gold", 25)
	r.check("TC-ECO-14", s.state.gold == g0 + 25, "nhặt vàng cộng vào state.gold")


func test_pacing_targets_with_bot(r) -> void:
	GameConfig.reset()
	var b: Dictionary = Bot.run(60.0)
	r.check("TC-ECO-15", b["first_up_t"] >= 0.0 and b["first_up_t"] <= 60.0, "nâng cấp đầu lúc %.0fs (đích ≤ 60s)" % b["first_up_t"])
	r.check("TC-ECO-15", int(b["ups_at"][180]) >= 5, "≥5 lần nâng trong 3 phút (có %d)" % int(b["ups_at"][180]))
	var t10: float = b["stage_done"].get(10, INF)
	r.check("TC-ECO-15", t10 >= 480.0 and t10 <= 960.0, "thắng boss chương 1 lúc %.1f phút (đích 8–16)" % (t10 / 60.0))
	# khớp balance_sim.py (python3 -I tools/balance_sim.py, mục D): 29s, 6 lần nâng @3', boss ch1 @12:45
	r.approx("TC-ECO-15", b["first_up_t"], 29.3, 0.5, "khớp balance_sim.py: nâng đầu")
	r.approx("TC-ECO-15", t10, 765.0, 3.0, "khớp balance_sim.py: boss chương 1")
	r.check("TC-ECO-15", int(b["ups_at"][180]) == 6 and int(b["ups_at"][3600]) == 92, "khớp số lần nâng @3' và @60'")
