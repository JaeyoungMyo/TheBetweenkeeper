# TECH-001 · UX-001 전용 러너 (공용 tests/run_tests.gd 와 분리). 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends SceneTree

const TEST_FILES := [
	"res://tests/save_safety/test_save_safety_v019.gd",
	"res://tests/save_safety/test_save_safety_v019_fix.gd",
	"res://tests/save_safety/test_save_safety_v019_unsupported.gd",
	"res://tests/save_safety/test_save_safety_v019_p3.gd",
	"res://tests/save_safety/test_save_safety_v019_r4.gd",
	"res://tests/save_safety/test_save_safety_v019_r5.gd",
	"res://tests/save_safety/test_save_safety_step03.gd",
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var total := 0
	var failed := 0
	for file in TEST_FILES:
		var script = load(file)
		if script == null:
			print("LOAD FAIL %s" % file)
			failed += 1
			continue
		var obj = script.new()
		for m in script.get_script_method_list():
			var method_name: String = m["name"]
			if not method_name.begins_with("test_"):
				continue
			var only := OS.get_environment("SAVE_SAFETY_ONLY")
			if only != "" and not method_name.contains(only):
				continue
			total += 1
			obj.failures = []
			print("RUN %s" % method_name)
			var before := _snapshot()
			await obj.call(method_name)
			_restore(before)  # 다음 테스트가 앞 테스트의 전역 상태를 물려받지 않게 한다
			if obj.failures.size() > 0:
				failed += 1
				print("FAIL %s -> %s" % [method_name, ", ".join(obj.failures)])
	print("SAVE_SAFETY tests=%d failed=%d" % [total, failed])
	quit(1 if failed > 0 else 0)


## 전역 상태 스냅샷 (저장 · 메타 · 경제 · 던전 흐름 · 이어하기 플래그)
## 오토로드는 SceneTree 스크립트에서 이름으로 바로 보이지 않으므로 노드 경로로 찾는다
func _node(name: String) -> Node:
	return root.get_node(name)


func _snapshot() -> Dictionary:
	return {
		"save_path": _node("SaveService").path, "settle_path": _node("SaveService").settle_path,
		"meta_path": _node("MetaService").path, "points": _node("MetaService").points, "levels": _node("MetaService").levels.duplicate(true),
		"rebirths": _node("MetaService").rebirths, "sp_residual": _node("MetaService").sp_residual, "banked": _node("MetaService").banked_runs.duplicate(),
		"codex_items": _node("MetaService").codex_items.duplicate(), "codex_skills": _node("MetaService").codex_skills.duplicate(),
		"codex_augments": _node("MetaService").codex_augments.duplicate(), "codex_scrolls": _node("MetaService").codex_scrolls.duplicate(),
		"unreadable": _node("MetaService").unreadable, "save_error": _node("MetaService").save_error,
		"dungeon_no": _node("DungeonManager").flow.dungeon_no, "run_id": _node("EconomyManager").run_id,
		"run_sp": _node("EconomyManager").run_sp, "run_rebirth": _node("EconomyManager").run_rebirth,
		"continue": GameSession.continue_requested,
	}


func _restore(s: Dictionary) -> void:
	_node("SaveService").path = s["save_path"]
	_node("SaveService").settle_path = s["settle_path"]
	_node("MetaService").path = s["meta_path"]
	_node("MetaService").points = s["points"]
	_node("MetaService").levels = s["levels"]
	_node("MetaService").rebirths = s["rebirths"]
	_node("MetaService").sp_residual = s["sp_residual"]
	_node("MetaService").banked_runs = s["banked"]
	_node("MetaService").codex_items = s["codex_items"]
	_node("MetaService").codex_skills = s["codex_skills"]
	_node("MetaService").codex_augments = s["codex_augments"]
	_node("MetaService").codex_scrolls = s["codex_scrolls"]
	_node("MetaService").unreadable = s["unreadable"]
	_node("MetaService").save_error = s["save_error"]
	_node("DungeonManager").flow.dungeon_no = s["dungeon_no"]
	_node("EconomyManager").run_id = s["run_id"]
	_node("EconomyManager").run_sp = s["run_sp"]
	_node("EconomyManager").run_rebirth = s["run_rebirth"]
	GameSession.continue_requested = s["continue"]
