# 멀티 엔딩 5-4-R3 QA-02: INTRO 저장 실패 · 재시도 동안 일반 정산 · 새 게임 · 환생을 막는다 (실제 창고 · DungeonUi 인스턴스).
# 격리 경로만 쓴다. 실사용 저장 · 메타는 건드리지 않는다.
extends TestBase

const DIR := "user://true_lock_5_4r3/"


func _snap() -> Dictionary:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var keep := {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"points": MetaService.points, "banked": MetaService.banked_runs.duplicate(), "run_id": EconomyManager.run_id,
		"run_sp": EconomyManager.run_sp, "locked": EconomyManager.true_locked, "phase": EconomyManager.true_phase}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.points = 100
	MetaService.banked_runs = []
	MetaService.save_error = false
	EconomyManager.run_id = 9701
	EconomyManager.run_sp = 37
	EconomyManager.true_phase = TrueEnding.NONE
	EconomyManager.true_locked = true  # INTRO 저장 실패 · 재시도 중 상태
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


func test_locked_run_cannot_settle_or_start_new_game() -> void:
	var keep := _snap()
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var dungeon = room.get_node("DungeonUi")
	var got: Array = dungeon._bank_run()
	expect(got[2] == false, "locked run: general settlement refused")
	expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "locked run: no payment, no banked run")
	expect(EconomyManager.run_sp == 37, "locked run: run SP kept")
	dungeon._new_game()
	expect(EconomyManager.run_id == 9701, "locked run: new game does not reset the run")
	expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "locked run: new game pays nothing")
	expect(dungeon._game_over.visible or dungeon._game_over_label.text != "", "locked run: player is told why")
	room.queue_free()
	_restore(keep)
