extends SceneTree
## In kết quả bot cân bằng GDScript để so với `python3 -I tools/balance_sim.py` (mục D).
##   godot --headless --path . -s res://tools/run_balance_bot.gd

const Bot := preload("res://core/economy/balance_bot.gd")


func _initialize() -> void:
	var r: Dictionary = Bot.run(60.0)
	print("first_up_t=%.1fs" % r["first_up_t"])
	for m in [60, 180, 300, 600, 900, 1200, 1800, 3600]:
		print("mốc %ds: màn=%s ups=%s" % [m, r["stage_at"].get(m), r["ups_at"].get(m)])
	for s in [2, 5, 9, 10, 11, 20]:
		if r["stage_done"].has(s):
			print("xong màn %d lúc %ds (%d:%02d)" % [s, int(r["stage_done"][s]), int(r["stage_done"][s]) / 60, int(r["stage_done"][s]) % 60])
	print("deaths=", r["deaths"], " levels=", r["levels"])
	quit()
