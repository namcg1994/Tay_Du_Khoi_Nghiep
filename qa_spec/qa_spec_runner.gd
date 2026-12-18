extends Node
## Runner QA Spec: chạy mọi hàm test_* trong qa_spec/tests/test_*.gd, in kết quả theo từng TC, exit code 0 (đạt) hoặc 1 (có Fail).
## Lệnh:  godot --headless --path . res://qa_spec/qa_spec_runner.tscn
## Quy ước: mỗi file test `extends RefCounted`; mỗi hàm `test_xxx(r)` nhận runner làm `r` và gọi
##   r.check("TC-XXX-NN", điều_kiện, "mô tả")        r.approx("TC-XXX-NN", thực_tế, mong_đợi, sai_số, "mô tả")
##   await r.mount(node)  (add vào cây rồi chờ 1 frame)      await r.frames(n)
## Chỉ đọc code game, không sửa gì. Không đụng runner/test có sẵn của dự án.

const TESTS_DIR := "res://qa_spec/tests"

var pass_count := 0
var fail_count := 0
## tc_id -> true nếu mọi check của TC đó đều đạt
var tc_ok: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	var files := DirAccess.get_files_at(TESTS_DIR)
	var names: Array[String] = []
	for f in files:
		if f.begins_with("test_") and f.ends_with(".gd"):
			names.append(f)
	names.sort()
	print("QA_SPEC start: %d file test trong %s" % [names.size(), TESTS_DIR])
	for f in names:
		await _run_file(f)
	_print_summary()
	get_tree().quit(1 if fail_count > 0 else 0)


func _run_file(file_name: String) -> void:
	var script := load(TESTS_DIR + "/" + file_name) as GDScript
	if script == null:
		_record("TC-?", false, "%s: không nạp được script" % file_name)
		return
	var inst = script.new()
	for m in script.get_script_method_list():
		var method_name: String = m["name"]
		if method_name.begins_with("test_"):
			print("-- %s::%s" % [file_name, method_name])
			await inst.call(method_name, self)


func check(tc_id: String, cond: bool, msg: String = "") -> void:
	_record(tc_id, cond, msg)


func approx(tc_id: String, actual: float, expected: float, eps: float, msg: String = "") -> void:
	var ok := is_finite(actual) and absf(actual - expected) <= eps
	_record(tc_id, ok, "%s (thực tế=%s, mong đợi=%s, sai số cho phép=%s)" % [msg, str(actual), str(expected), str(eps)])


func mount(node: Node) -> void:
	add_child(node)
	await get_tree().process_frame


func frames(n: int = 1) -> void:
	for i in n:
		await get_tree().process_frame


func _record(tc_id: String, ok: bool, msg: String) -> void:
	if ok:
		pass_count += 1
	else:
		fail_count += 1
	tc_ok[tc_id] = bool(tc_ok.get(tc_id, true)) and ok
	print("[%s] %s %s" % ["PASS" if ok else "FAIL", tc_id, msg])


func _print_summary() -> void:
	print("---- TỔNG KẾT THEO TC ----")
	var ids := tc_ok.keys()
	ids.sort()
	for id in ids:
		print("%s %s" % ["PASS" if tc_ok[id] else "FAIL", id])
	print("QA_SPEC_SUMMARY checks_pass=%d checks_fail=%d" % [pass_count, fail_count])
