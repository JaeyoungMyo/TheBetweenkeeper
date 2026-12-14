# 멀티 엔딩 5-3b: 실제 창고 씬 + DungeonUi 로 REQUEST → 배달구 직접 진입 → CONFIRMED 저장 → 영구 정산 (격리 저장 경로).
# 씬 전환은 끈다 (scene_transitions_enabled = false). 사용자 저장 · 메타는 건드리지 않는다.
extends TestBase

const DIR := "user://true_confirm_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"endings": MetaService.codex_endings.duplicate(), "banked": MetaService.banked_runs.duplicate(),
		"points": MetaService.points, "phase": EconomyManager.true_phase, "plan": EconomyManager.true_plan.duplicate(true),
		"run_id": EconomyManager.run_id, "run_sp": EconomyManager.run_sp}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	MetaService.banked_runs = []
	MetaService.points = 0
	MetaService.save_error = false
	MetaService.unreadable = false
	EconomyManager.run_id = 9401
	EconomyManager.run_sp = 12


func _restore() -> void:
	SaveService.path = _saved["save"]
	SaveService.settle_path = _saved["settle"]
	MetaService.path = _saved["meta"]
	MetaService.codex_endings = _saved["endings"]
	MetaService.banked_runs = _saved["banked"]
	MetaService.points = _saved["points"]
	EconomyManager.true_phase = _saved["phase"]
	EconomyManager.true_plan = _saved["plan"]
	EconomyManager.run_id = _saved["run_id"]
	EconomyManager.run_sp = _saved["run_sp"]


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _walk_to_pod(room) -> bool:
	var lr = room.last_request
	var target: Vector2 = lr.pod_rect().get_center()
	for i in 1500:
		if lr.is_completed():
			break
		var d: Vector2 = target - room.player.feet_position()
		Input.action_press("move_right", 1.0 if d.x > 6.0 else 0.0)
		Input.action_press("move_left", 1.0 if d.x < -6.0 else 0.0)
		Input.action_press("move_down", 1.0 if d.y > 6.0 else 0.0)
		Input.action_press("move_up", 1.0 if d.y < -6.0 else 0.0)
		await (Engine.get_main_loop() as SceneTree).process_frame
	for a in ["move_right", "move_left", "move_down", "move_up"]:
		Input.action_release(a)
	return lr.is_completed()


func _fresh_plan(run_id: int, sp: int) -> void:
	EconomyManager.true_phase = TrueEnding.REQUEST
	EconomyManager.true_plan = TrueEnding.build_plan(run_id, sp, 0, [])


func _blocker(name: String) -> String:
	var path := DIR + name
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	return path


func test_real_entry_confirms_then_settles_once() -> void:
	_snap()
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	_fresh_plan(9401, 12)
	dungeon._arm_true_request()
	await _frames(2)
	expect(await _walk_to_pod(room), "real walk into the golden pod completes")
	await (Engine.get_main_loop() as SceneTree).create_timer(LastRequestMode.FADE_IN_SEC + LastRequestMode.FADE_HOLD_SEC + 0.8).timeout
	expect(MetaService.codex_endings.count("T00") == 1, "T00 granted exactly once")
	expect(MetaService.banked_runs.size() == 1, "one settlement recorded")
	expect(EconomyManager.true_phase == TrueEnding.POST, "postgame wait after settlement (END-QA-06)")
	expect(EconomyManager.true_plan.is_empty(), "frozen plan cleared after settlement")
	expect(EconomyManager.run_sp == 0, "run SP consumed by settlement")
	expect(SaveService.peek_point() == TrueEnding.POINT_POST, "postgame save written")
	expect(SaveService.settlement_state()["state"] == "none", "settlement journal cleared")
	# 같은 완료 신호 · 재정산 호출은 중복 지급하지 않는다
	dungeon._on_pod_completed()
	expect(TrueEnding.settle_confirmed(), "settle again is a no-op success")
	expect(MetaService.codex_endings.count("T00") == 1, "still exactly one T00 after repeats")
	room.exit_last_request()
	room.queue_free()
	_restore()


func test_confirm_save_failure_stays_request_and_grants_nothing() -> void:
	_snap()
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	_fresh_plan(9401, 12)
	dungeon._arm_true_request()
	SaveService.path = _blocker("blocker_confirm") + "/save.dat"
	dungeon._on_pod_completed()
	expect(EconomyManager.true_phase == TrueEnding.REQUEST, "phase reverted to REQUEST")
	expect(MetaService.codex_endings.count("T00") == 0, "no T00 when confirm save fails")
	expect(MetaService.banked_runs.is_empty(), "no settlement when confirm save fails")
	room.exit_last_request()
	room.queue_free()
	_restore()


func test_wrong_run_id_is_refused() -> void:
	_snap()
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	_fresh_plan(7777, 12)  # 다른 판의 계획
	dungeon._arm_true_request()
	dungeon._on_pod_completed()
	expect(EconomyManager.true_phase == TrueEnding.REQUEST, "foreign plan does not confirm")
	expect(MetaService.codex_endings.count("T00") == 0, "foreign plan grants nothing")
	room.exit_last_request()
	room.queue_free()
	_restore()


func test_resume_confirmed_settles_from_frozen_plan_once() -> void:
	_snap()
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	EconomyManager.true_phase = TrueEnding.CONFIRMED
	EconomyManager.true_plan = TrueEnding.build_plan(9401, 12, 0, [])
	dungeon.resume_true_confirmed()
	expect(MetaService.codex_endings.count("T00") == 1, "confirmed save resumes into settlement")
	expect(EconomyManager.true_phase == TrueEnding.POST, "postgame wait after resumed settlement")
	dungeon.resume_true_confirmed()
	expect(MetaService.codex_endings.count("T00") == 1, "second resume does not grant again")
	expect(MetaService.banked_runs.size() == 1, "one settlement across resumes")
	room.queue_free()
	_restore()


func test_settle_failure_keeps_confirmed_for_next_start() -> void:
	_snap()
	EconomyManager.true_phase = TrueEnding.CONFIRMED
	EconomyManager.true_plan = TrueEnding.build_plan(9401, 12, 0, [])
	MetaService.path = _blocker("blocker_meta") + "/meta.cfg"  # 메타 저장 실패
	expect(not TrueEnding.settle_confirmed(), "meta write failure is reported")
	expect(MetaService.codex_endings.count("T00") == 0, "no T00 without meta write")
	expect(EconomyManager.true_phase == TrueEnding.CONFIRMED, "confirmed record kept for the next start")
	_restore()


func test_resume_request_rearms_pod_without_replaying_intro() -> void:
	_snap()
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	_fresh_plan(9401, 12)
	dungeon.resume_true_request()
	expect(room.last_request != null and room.last_request.active, "request resume enters the last request mode")
	expect(room.last_request.completion_requested.is_connected(dungeon._on_pod_completed), "pod completion is wired once")
	dungeon.resume_true_request()
	expect(room.last_request.completion_requested.get_connections().size() == 1, "re-arming does not double-connect")
	room.exit_last_request()
	room.queue_free()
	_restore()


func test_post_cutscene_is_part_b_and_codex_replay_stays_read_only() -> void:
	var cuts := EndingPlayback.cuts_for("T00", false, false, "b")
	expect(cuts.size() == 6, "post cutscene CUT05-10 has six cuts")
	var full := EndingPlayback.cuts_for("T00", false, true, "")
	expect(full.size() > cuts.size(), "codex replay plays the full sequence")
	EndingPlayback.request_replay("T00", false, 0)
	var req := EndingPlayback.take_request()
	expect(str(req.get("source", "")) == "replay", "codex replay is a read-only playback request")
	expect(str(req.get("source", "")) != "true_clear" and str(req.get("source", "")) != "true_intro", "codex replay never starts intro or settlement")
