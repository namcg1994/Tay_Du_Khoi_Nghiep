extends SceneTree
## Smoke test: dựng main_screen thật, chạy ~20s mô phỏng, bấm nâng cấp, in trạng thái.
##   godot --headless --path . -s res://tools/smoke_main_screen.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: PackedScene = load("res://assets/ui/main/main_screen.tscn")
	var ms: Control = scene.instantiate()
	ms.persist = false
	root.add_child(ms)
	await process_frame
	print("state ok: ", ms.state != null, " merit=", ms.state.wallet.display(), " stage=", ms.state.stage)
	# thiếu tiền
	ms.state.wallet = ms.state.wallet.get_script().new(0.0)
	ms._on_upgrade("ngo_khong")
	print("poor ->level ", ms.state.progress.level("ngo_khong"))
	ms.state.wallet.add(500.0)
	ms._on_upgrade("ngo_khong")
	print("rich ->level ", ms.state.progress.level("ngo_khong"), " merit=", ms.state.wallet.display())
	var t0 := Time.get_ticks_msec()
	for i in 3600:
		await process_frame
		if i % 600 == 599:
			print("t=", (i + 1) / 60, "s kills=", ms.state.kills, " stage=", ms.state.stage, " merit=", ms.state.wallet.display(), " hp=", int(ms.state.party_hp), "/", int(ms.state.party_max()), " alive=", ms.field._alive.size())
	print("wall ms: ", Time.get_ticks_msec() - t0)
	quit()
