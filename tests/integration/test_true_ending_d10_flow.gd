# 멀티 엔딩 5-3d: 실제 D10 클리어 호출 (DungeonUi._on_run_cleared) → INTRO → REQUEST → 배달구 → 영구 정산 → 후반부.
# 활성화 스위치 (TrueEnding.ENTRY_ENABLED) 는 이 파일의 테스트 동안만 true 로 바꾸고 끝에 원래 값으로 되돌린다.
# 씬 전환 · 자동 메뉴 복귀는 끈다. 저장 · 메타는 격리 경로만 쓴다.
extends TestBase

const DIR := "user://true_d10_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"endings": MetaService.codex_endings.duplicate(), "banked": MetaService.banked_runs.duplicate(),
		"points": MetaService.points, "phase": EconomyManager.true_phase, "plan": EconomyManager.true_plan.duplicate(true),
		"run_id": EconomyManager.run_id, "run_sp": EconomyManager.run_sp, "entry": TrueEnding.ENTRY_ENABLED}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.save_error = false
	MetaService.unreadable = false
	MetaService.points = 0
	MetaService.banked_runs = []
	EconomyManager.true_phase = TrueEnding.NONE
	EconomyManager.true_plan = {}
	EconomyManager.run_id = 9501
	EconomyManager.run_sp = 30
	TrueEnding.ENTRY_ENABLED = true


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
	TrueEnding.ENTRY_ENABLED = _saved["entry"]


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


func _blocker(name: String) -> String:
	var path := DIR + name
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	return path


func test_real_d10_clear_runs_full_true_chain_once() -> void:
	_snap()
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	EconomyManager.true_eligible = TrueEnding.pin_at_run_start(MetaService.codex_endings, false)  # 런 시작 자격 고정 (END-QA-07)
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	# 1) 실제 D10 클리어 호출
	dungeon._on_run_cleared()
	expect(EconomyManager.true_phase == TrueEnding.INTRO, "clear with full hidden set enters INTRO")
	expect(SaveService.peek_point() == TrueEnding.POINT_INTRO, "intro point saved")
	expect(MetaService.banked_runs.is_empty(), "no settlement at INTRO")
	expect(MetaService.codex_endings.count("T00") == 0, "no T00 at INTRO")
	expect(int(EconomyManager.true_plan.get("run_id", -1)) == 9501 and int(EconomyManager.true_plan.get("sp", -1)) == 30, "plan frozen at INTRO")
	expect(EconomyManager.true_plan.get("endings", []) == ["T00"], "frozen plan grants only T00")
	# 2) 전반부 종료 → REQUEST
	expect(TrueEnding.advance_to_request_save(), "intro finished -> request saved")
	expect(SaveService.peek_point() == TrueEnding.POINT_REQUEST, "request point saved")
	# 3) 이어하기 → 마지막 요청 → 실제 배달구 진입
	dungeon.resume_true_request()
	await _frames(2)
	expect(await _walk_to_pod(room), "real walk into the pod")
	await (Engine.get_main_loop() as SceneTree).create_timer(LastRequestMode.FADE_IN_SEC + LastRequestMode.FADE_HOLD_SEC + 0.8).timeout
	expect(MetaService.codex_endings.count("T00") == 1, "T00 granted exactly once in the real chain")
	expect(MetaService.banked_runs.size() == 1, "exactly one settlement")
	expect(EconomyManager.true_phase == TrueEnding.POST and SaveService.peek_point() == TrueEnding.POINT_POST, "chain waits at postgame save (done after part b)")
	expect(str(EndingPlayback.request.get("part", "")) == "b", "post cutscene part b queued")
	expect(str(EndingPlayback.request.get("settle", [])).contains("+30"), "true ending credits carry the settled SP: %s" % str(EndingPlayback.request.get("settle", [])))
	EconomyManager.run_stats = {}
	dungeon.resume_true_post()
	expect((EndingPlayback.request["settle"] as Array).is_empty(), "older post save without the SP record announces nothing")
	room.exit_last_request()
	room.queue_free()
	_restore()


func test_not_eligible_clear_takes_normal_path() -> void:
	_snap()
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04"]  # H05 없음
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	dungeon._on_run_cleared()
	expect(EconomyManager.true_phase == TrueEnding.NONE, "not eligible: no true phase")
	expect(SaveService.peek_point() != TrueEnding.POINT_INTRO, "not eligible: no intro save")
	expect(MetaService.codex_endings.count("T00") == 0, "not eligible: no T00")
	room.queue_free()
	_restore()


func test_intro_save_failure_offers_retry_and_then_succeeds() -> void:
	_snap()
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	EconomyManager.true_eligible = TrueEnding.pin_at_run_start(MetaService.codex_endings, false)  # 런 시작 자격 고정 (END-QA-07)
	var room = _room()
	await _frames(3)
	var dungeon = room.get_node("DungeonUi")
	dungeon.scene_transitions_enabled = false
	SaveService.path = _blocker("blocker_intro") + "/save.dat"
	dungeon._on_run_cleared()
	expect(EconomyManager.true_phase == TrueEnding.NONE, "failed intro leaves phase NONE")
	expect(EconomyManager.true_plan.is_empty(), "failed intro drops the plan")
	expect(dungeon._true_retry_btn.visible, "retry button offered")
	expect(MetaService.banked_runs.is_empty(), "failed intro never settles")
	SaveService.path = DIR + "save.dat"
	dungeon._true_retry_btn.pressed.emit()
	expect(EconomyManager.true_phase == TrueEnding.INTRO, "retry saves INTRO")
	expect(SaveService.peek_point() == TrueEnding.POINT_INTRO, "retry point saved")
	room.queue_free()
	_restore()
