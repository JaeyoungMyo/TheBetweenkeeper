extends GdUnitTestSuite
## 커버리지 측정용 래퍼 (TEST-RENEW-STEP01 · P03).
## gdUnit4 Coverage 는 gdUnit4 실행기 안에서만 줄 단위 기록을 남긴다. 이 스위트는 기존 자체 실행기
## (tests/run_tests.gd) 의 테스트 목록 · 준비 절차 · 실행 순서를 그대로 따라 기존 테스트를 실행한다.
## 기존 테스트 파일과 run_tests.gd 는 변경하지 않는다. 기본 실행 (verify_all.sh) 에는 포함되지 않는다.
## 실행: tools/coverage.sh (커버리지 실행기 전용)

const RUNNER_PATH := "res://tests/run_tests.gd"
## 측정 기준 테스트 개수 (2026-12-22 master f5c2961 의 run_tests.gd PBT 집계). 목록이 바뀌면 같이 갱신한다.
const EXPECTED_TEST_COUNT := 900


func test_custom_suites(_timeout := 3600000) -> void:
	var files: Array = load(RUNNER_PATH).TEST_FILES
	var tree := get_tree()
	var total := 0
	var failures: Array[String] = []
	# run_tests.gd _run() 준비 절차와 같다 (설정 파일 격리 · 저장 삭제)
	tree.root.get_node("SaveService").settings_path = "user://test_run_settings.cfg"
	tree.root.get_node("SettingsService").path = "user://test_run_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_run_settings.cfg"))
	tree.root.get_node("SaveService").delete_save()
	for path in files:
		var script = load(path)
		if script == null or not script.can_instantiate():
			failures.append("cannot load %s" % path)
			continue
		var obj = script.new()
		if "tree" in obj:
			obj.tree = tree
		for m in script.get_script_method_list():
			var method_name: String = m["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			obj.failures = []
			tree.root.get_node("SaveService").delete_save()
			tree.paused = false
			tree.root.get_node("ItemManager").reset_run()
			tree.root.get_node("EconomyManager").reset_run()
			tree.root.get_node("DungeonManager").reset_run()
			var dbg_hub := tree.root.get_node_or_null("DebugHub")
			if dbg_hub != null and dbg_hub.menu != null:
				dbg_hub.menu.panel.hide()
				dbg_hub.menu._v22_panel.hide()
				dbg_hub.menu._reset_dialog.hide()
				dbg_hub.menu._sync_pause()
			await obj.call(method_name)
			if obj.failures.size() > 0:
				failures.append("%s::%s -> %s" % [path, method_name, ", ".join(obj.failures)])
	tree.root.get_node("SaveService").delete_save()
	print("COVERAGE_WRAPPER tests=%d failed=%d expected=%d" % [total, failures.size(), EXPECTED_TEST_COUNT])
	assert_int(total).is_equal(EXPECTED_TEST_COUNT)
	assert_array(failures).is_empty()
