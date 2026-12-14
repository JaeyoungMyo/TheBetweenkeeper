# v0.19.0 저장 안전 5차 최소 보완 (SAVE-R05-A): 작업 슬롯 충돌이 정산 완료를 막지 않는다.
# 작업 슬롯 (.writing · .copying 과 번호 슬롯) 은 복구 후보가 아니다. 실제 저장 · 복구 후보 · 보존본 보호는 그대로 유지한다.
# 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다. 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends TestBase

var _dir := ""


func _setup_paths(tag: String) -> void:
	_dir = "user://save_safety_r5_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	SaveService.path = _dir + "save.dat"
	SaveService.settle_path = _dir + "settlement.cfg"
	MetaService.path = _dir + "meta.cfg"
	MetaService.levels = {}
	MetaService.points = 100
	MetaService.rebirths = 0
	MetaService.sp_residual = 0
	MetaService.banked_runs = []
	MetaService.codex_items = []
	MetaService.codex_skills = []
	MetaService.unreadable = false
	MetaService.save_error = false


func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


func _run_dict(marker: String, version: int) -> Dictionary:
	return {"version": version, "run_id": int(marker.substr(3)) if marker.begins_with("run") and marker.length() > 3 else 0, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


func _commit_run(p: String, marker: String) -> bool:
	var data := _run_dict(marker, SaveData.VERSION)
	var text := SaveCodec.encode(data)
	var expect_text := JSON.stringify(data)
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, text),
		func(q: String) -> int: return SaveService._run_check(q, expect_text if SafeStore.is_work_slot(q, SafeStore.writing_of(p)) else ""))


func _bytes(p: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(p)


func _write_text_file(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## 작업 슬롯 자리에 비어 있지 않은 디렉터리를 만든다 (외부 충돌 재현)
func _dir_blocker(slot: String) -> void:
	DirAccess.make_dir_recursive_absolute(_abs(slot))
	_write_text_file(slot + "/keep.txt", "external")


func _remove_dir_blocker(slot: String) -> void:
	DirAccess.remove_absolute(_abs(slot + "/keep.txt"))
	DirAccess.remove_absolute(_abs(slot))


## 정산 완료 한 번: 판 파일이 있어야 한다. 성공하면 true
func _pending_run(run_id: int) -> void:
	MetaService.points = 100
	MetaService.rebirths = 0
	expect(_commit_run(SaveService.path, "run%d" % run_id), "run file prepared")


# 1. 비어 있지 않은 save.dat.writing.1 디렉터리 → 정산 완료
func test_r5_01_nonempty_writing_slot_dir_does_not_block_settlement() -> void:
	_setup_paths("writing_dir")
	var p: String = SaveService.path
	_pending_run(9701)
	_dir_blocker(SafeStore.writing_of(p) + ".1")
	expect(SaveService.settle_complete(31, 9701, 0, false), "settlement completes despite the occupied work slot")
	expect(MetaService.points == 131, "payout applied once (got %d)" % MetaService.points)
	expect(SaveService.settlement_state()["state"] == "none", "no pending settlement left")
	expect(not FileAccess.file_exists(p), "run file removed after settlement")
	_remove_dir_blocker(SafeStore.writing_of(p) + ".1")


# 2. 비어 있지 않은 save.dat.copying.1 디렉터리 → 정산 완료
func test_r5_02_nonempty_copying_slot_dir_does_not_block_settlement() -> void:
	_setup_paths("copying_dir")
	var p: String = SaveService.path
	_pending_run(9702)
	_dir_blocker(SafeStore.copying_of(p) + ".1")
	expect(SaveService.settle_complete(31, 9702, 0, false), "settlement completes despite the occupied copy slot")
	expect(MetaService.points == 131, "payout applied once (got %d)" % MetaService.points)
	expect(SaveService.settlement_state()["state"] == "none", "no pending settlement left")
	_remove_dir_blocker(SafeStore.copying_of(p) + ".1")


# 3. 기본 슬롯과 마지막 번호 슬롯 충돌
func test_r5_03_default_and_last_slot_conflicts_do_not_block() -> void:
	_setup_paths("edge_slots")
	var p: String = SaveService.path
	_pending_run(9703)
	var base := SafeStore.writing_of(p)
	var last := "%s.%d" % [base, SafeStore.WORK_SLOTS - 1]
	_dir_blocker(base)
	_dir_blocker(last)
	expect(SaveService.settle_complete(31, 9703, 0, false), "settlement completes with default and last slot occupied")
	expect(MetaService.points == 131, "payout applied once (got %d)" % MetaService.points)
	_remove_dir_blocker(base)
	_remove_dir_blocker(last)


# 4. 외부 작업 슬롯 형태 (정상 파일 · 미지원 형식 파일 · 디렉터리) 가 있어도 정산 완료
# 5. 외부 작업 슬롯의 바이트 보존
func test_r5_04_external_slots_of_every_shape_are_kept_byte_identical() -> void:
	_setup_paths("external_shapes")
	var p: String = SaveService.path
	_pending_run(9704)
	var valid_slot := SafeStore.writing_of(p) + ".1"
	var odd_slot := SafeStore.copying_of(p) + ".2"
	var dir_slot := SafeStore.copying_of(p) + ".3"
	_commit_run(valid_slot, "external-valid")  # 정상 암호 파일
	_write_text_file(odd_slot, "not a save file at all")  # 형식이 다른 파일
	_dir_blocker(dir_slot)
	var valid_before := _bytes(valid_slot)
	var odd_before := _bytes(odd_slot)
	expect(SaveService.settle_complete(31, 9704, 0, false), "settlement completes with external slots of every shape")
	expect(MetaService.points == 131, "payout applied once (got %d)" % MetaService.points)
	expect(_bytes(valid_slot) == valid_before, "external valid slot kept byte-identical")
	expect(_bytes(odd_slot) == odd_before, "external odd slot kept byte-identical")
	expect(DirAccess.dir_exists_absolute(_abs(dir_slot)), "external directory kept")


# 6. 정상 정산 뒤 pending 해제, 이전 판이 되살아나지 않음
func test_r5_06_after_settlement_nothing_is_restored() -> void:
	_setup_paths("no_restore")
	var p: String = SaveService.path
	_pending_run(9706)
	_dir_blocker(SafeStore.writing_of(p) + ".1")
	expect(SaveService.settle_complete(31, 9706, 0, false), "settlement completes")
	expect(SaveService.settlement_state()["state"] == "none", "pending released")
	expect(not SaveService.has_save(), "no run is restored after settlement")
	expect(SaveService.recover_settlement(), "recovery reports nothing to do")
	expect(MetaService.points == 131, "no extra payout on recovery (got %d)" % MetaService.points)
	_remove_dir_blocker(SafeStore.writing_of(p) + ".1")


# 7. 정산 뒤 같은 판을 다시 정산해도 지급 없음 (재시도 중복 지급 방지)
func test_r5_07_repeat_of_completed_run_never_pays_again() -> void:
	_setup_paths("repeat")
	var p: String = SaveService.path
	_pending_run(9707)
	expect(SaveService.settle_complete(31, 9707, 0, false), "first settlement completes")
	var after_first := MetaService.points
	SaveService.settle_complete(31, 9707, 0, false)
	expect(MetaService.points == after_first and after_first == 131, "second call never pays again (got %d)" % MetaService.points)


# 8. 실제 저장 파일 정리 실패 시 기존 정산 보호 유지: 지급은 한 번, 기록 유지, 차단 유지
func test_r5_08_failed_run_cleanup_keeps_settlement_protected() -> void:
	_setup_paths("cleanup_fail")
	var p: String = SaveService.path
	_pending_run(9708)
	DirAccess.remove_absolute(_abs(p))  # 실제 판 파일 자리를 비어 있지 않은 디렉터리로 바꿔 정리를 실패시킨다
	_dir_blocker(p)
	expect(not SaveService.settle_complete(31, 9708, 0, false), "settlement is not reported complete while cleanup fails")
	expect(MetaService.points == 131, "paid once even though cleanup failed (got %d)" % MetaService.points)
	expect(SaveService.settlement_state()["state"] == "pending", "settlement record kept while cleanup fails")
	expect(not SaveService.recover_settlement(), "resume stays blocked while cleanup fails")
	_remove_dir_blocker(p)
	expect(SaveService.recover_settlement(), "retry cleanup after the blocker is removed")
	expect(MetaService.points == 131, "retry never pays again (got %d)" % MetaService.points)


# 9. 실제 복구 후보 (.bak) 가 읽을 수 없으면 기존 차단 유지 (작업 슬롯 정책과 무관)
func test_r5_09_unreadable_real_backup_still_blocks_settlement_cleanup() -> void:
	_setup_paths("unreadable_bak")
	var p: String = SaveService.path
	_pending_run(9709)
	_dir_blocker(SafeStore.bak_of(p))
	expect(not SaveService.settle_complete(31, 9709, 0, false), "cleanup blocked by an unreadable real backup")
	expect(MetaService.points == 131, "paid once (got %d)" % MetaService.points)
	expect(SaveService.settlement_state()["state"] == "pending", "settlement record kept")
	_remove_dir_blocker(SafeStore.bak_of(p))
	expect(SaveService.recover_settlement(), "retry after the backup blocker is removed")


# 10. 작업 슬롯이 모두 소진되면 실제 쓰기가 필요한 저장은 안전 실패, 본 파일 유지
func test_r5_10_exhausted_work_slots_fail_save_safely() -> void:
	_setup_paths("exhausted")
	var p: String = SaveService.path
	expect(_commit_run(p, "m1"), "first save succeeds")
	var main_before := _bytes(p)
	var slots := []
	for i in range(0, SafeStore.WORK_SLOTS):
		var s: String = SafeStore.writing_of(p) if i == 0 else "%s.%d" % [SafeStore.writing_of(p), i]
		_dir_blocker(s)
		slots.append(s)
	expect(not _commit_run(p, "m2"), "save fails when every work slot is taken")
	expect(_bytes(p) == main_before, "main kept byte-identical")
	for s in slots:
		_remove_dir_blocker(s)


# 11. 명시적 포기 (새 게임) 는 외부 작업 슬롯을 건드리지 않고 판 파일을 정리한다
func test_r5_11_explicit_abandon_cleans_run_and_keeps_external_slots() -> void:
	_setup_paths("abandon")
	var p: String = SaveService.path
	_commit_run(p, "run")
	var slot := SafeStore.writing_of(p) + ".1"
	_dir_blocker(slot)
	expect(SaveService.abandon_run(), "explicit abandon succeeds with an external slot present")
	expect(not FileAccess.file_exists(p), "run file removed by abandon")
	expect(DirAccess.dir_exists_absolute(_abs(slot)), "external work slot kept by abandon")
	_remove_dir_blocker(slot)


# 12. 정상 새 게임 (판 없음 + 외부 슬롯) 은 진행 가능
func test_r5_12_new_game_with_no_run_and_external_slots_is_allowed() -> void:
	_setup_paths("newgame")
	var p: String = SaveService.path
	var slot := SafeStore.copying_of(p) + ".1"
	_dir_blocker(slot)
	expect(SaveService.abandon_run(), "new game with no run proceeds")
	expect(not SaveService.has_save(), "no run file after new game")
	_remove_dir_blocker(slot)
