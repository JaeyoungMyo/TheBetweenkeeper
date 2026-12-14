# TECH-001 · UX-001 전용 러너 (공용 tests/run_tests.gd 와 분리). 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends SceneTree

const TEST_FILES := [
	"res://tests/save_safety/test_save_safety_v019.gd",
	"res://tests/save_safety/test_save_safety_v019_fix.gd",
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var total := 0
	var failed := 0
	for file in TEST_FILES:
		var script = load(file)
		var obj = script.new()
		for m in script.get_script_method_list():
			var method_name: String = m["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			obj.failures = []
			await obj.call(method_name)
			if obj.failures.size() > 0:
				failed += 1
				print("FAIL %s -> %s" % [method_name, ", ".join(obj.failures)])
	print("SAVE_SAFETY tests=%d failed=%d" % [total, failed])
	quit(1 if failed > 0 else 0)
