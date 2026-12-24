# 멀티 엔딩 5-4-R5 단계 3 QA-02: INTRO 잠금 · REQUEST · CONFIRMED · POST 동안 일반 정산 · 새 게임 · 환생 · 바닥 초과를 막는다.
# 실제 창고 · DungeonUi 인스턴스 사용. 격리 경로만 쓴다. 실사용 저장 · 메타는 건드리지 않는다.
extends TestBase

const DIR := "user://true_block_5_4r5/"


func _snap() -> Dictionary:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var keep := {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"points": MetaService.points, "banked": MetaService.banked_runs.duplicate(), "run_id": EconomyManager.run_id,
		"run_sp": EconomyManager.run_sp, "locked": EconomyManager.true_locked, "phase": EconomyManager.true_phase,
		"plan": EconomyManager.true_plan.duplicate()}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.points = 100
	MetaService.banked_runs = []
	MetaService.save_error = false
	EconomyManager.run_id = 9801
	EconomyManager.run_sp = 37
	EconomyManager.true_locked = false
	EconomyManager.true_phase = TrueEnding.NONE
	return keep


func _restore(keep: Dictionary) -> void:
	SaveService.path = keep["save"]
	SaveService.settle_path = keep["settle"]
	MetaService.path = keep["meta"]
	MetaService.points = keep["points"]
	MetaService.banked_runs = keep["banked"]
	EconomyManager.run_id = keep["run_id"]
	EconomyManager.run_sp = keep["run_sp"]
	EconomyManager.true_locked = keep["locked"]
	EconomyManager.true_phase = keep["phase"]
	EconomyManager.true_plan = keep["plan"]


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	return room


func test_plan_bearing_general_settlement_refused_in_every_true_phase() -> void:
	var keep := _snap()
	var room := _room()
	await (Engine.get_main_loop() as SceneTree).process_frame
	var dungeon = room.get_node("DungeonUi")
	# 실제 _settle_clear 가 넘기는 형태 (비어 있지 않은 지급 계획) 로 각 단계에서 일반 정산을 시도한다
	var plan := {"ok": true, "endings": ["T01"], "fragments": []}
	for ph in [TrueEnding.INTRO, TrueEnding.REQUEST, TrueEnding.CONFIRMED, TrueEnding.POST]:
		EconomyManager.true_phase = ph
		var got: Array = dungeon._bank_run(plan)
		expect(got[2] == false, "phase %s: plan-bearing general settlement refused" % str(ph))
		expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "phase %s: no payment, no banked run" % str(ph))
		expect(EconomyManager.run_sp == 37, "phase %s: run SP kept" % str(ph))
	EconomyManager.true_phase = TrueEnding.NONE
	room.queue_free()
	_restore(keep)


func test_locked_run_refuses_plan_settlement_new_game_and_overflow() -> void:
	var keep := _snap()
	var room := _room()
	await (Engine.get_main_loop() as SceneTree).process_frame
	var dungeon = room.get_node("DungeonUi")
	EconomyManager.true_locked = true  # INTRO 저장 실패 · 재시도 중
	var got: Array = dungeon._bank_run({"ok": true, "endings": ["T01"], "fragments": []})
	expect(got[2] == false, "locked run: plan-bearing settlement refused")
	expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "locked run: plan settlement pays nothing")
	dungeon._new_game()
	expect(EconomyManager.run_id == 9801, "locked run: new game does not reset the run")
	dungeon._on_floor_overflow(3)
	expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "locked run: overflow pays nothing")
	expect(EconomyManager.true_locked == true, "locked run: overflow does not clear the lock")
	room.queue_free()
	_restore(keep)


func test_post_phase_survives_overflow_signal() -> void:
	var keep := _snap()
	var room := _room()
	await (Engine.get_main_loop() as SceneTree).process_frame
	var dungeon = room.get_node("DungeonUi")
	EconomyManager.true_phase = TrueEnding.POST
	dungeon._on_floor_overflow(4)
	expect(EconomyManager.true_phase == TrueEnding.POST, "POST phase kept when overflow signal arrives")
	expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "POST overflow pays nothing")
	room.queue_free()
	_restore(keep)


# IMPROVE-22: 진엔딩 절차 중에는 일시 정지 메뉴의 환생 정산도 시작되지 않는다 (END-QA-02)
func test_imp22_rebirth_is_refused_in_every_true_phase_and_in_a_locked_run() -> void:
	var keep := _snap()
	var room := _room()
	await (Engine.get_main_loop() as SceneTree).process_frame
	var pause = room.get_node("PauseMenu")
	var dungeon_no: int = DungeonManager.flow.dungeon_no
	DungeonManager.flow.dungeon_no = 2
	EconomyManager.true_phase = TrueEnding.NONE
	EconomyManager.true_locked = false
	expect(pause.rebirth_allowed(), "control: from dungeon 2 a normal run may rebirth")
	var cases := [[TrueEnding.INTRO, false], [TrueEnding.REQUEST, false], [TrueEnding.CONFIRMED, false], [TrueEnding.POST, false], [TrueEnding.NONE, true]]
	for c in cases:
		EconomyManager.true_phase = c[0]
		EconomyManager.true_locked = c[1]
		pause._on_rebirth_pressed()
		pause._on_rebirth_pressed()
		expect(not pause.rebirth_allowed() and not pause._rebirth_armed, "phase %s locked %s: not armed" % [str(c[0]), c[1]])
		expect(MetaService.points == 100 and MetaService.rebirths == 0 and EconomyManager.run_sp == 37, "phase %s locked %s: nothing is settled" % [str(c[0]), c[1]])
	EconomyManager.true_phase = TrueEnding.NONE
	EconomyManager.true_locked = false
	DungeonManager.flow.dungeon_no = dungeon_no
	room.queue_free()
	_restore(keep)
