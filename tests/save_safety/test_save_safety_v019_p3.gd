# v0.19.0 저장 안전 3차 보완: 구버전 임시본 (.tmp) 단독 보호 · 미지원 임시본 보존 · 정산 기록 차단 · 재시도.
# 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다. 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends TestBase

var _dir := ""
const UNSUP := ".unsupported"


func _setup_paths(tag: String) -> void:
	_dir = "user://save_safety_p3_%s_%d/" % [tag, randi()]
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
	return {"version": version, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


func _encoded(marker: String, version: int) -> String:
	return SaveCodec.encode(_run_dict(marker, version))


func _marker_of(p: String) -> String:
	var f := FileAccess.open_encrypted_with_pass(p, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		return "<unreadable>"
	var d := SaveCodec.decode(f.get_as_text())
	f.close()
	return str(d.get("marker", "<none>"))


func _bytes(p: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(p)


func _check(q: String) -> int:
	return SaveService._run_check(q)


func _unsupported_files(p: String) -> Array:
	var out := []
	for i in range(1, 101):
		var q := "%s%s.%03d" % [p, UNSUP, i]
		if FileAccess.file_exists(q):
			out.append(q)
	return out


func _commit_run(p: String, marker: String) -> bool:
	var data := _run_dict(marker, SaveData.VERSION)
	var text := SaveCodec.encode(data)
	var expect_text := JSON.stringify(data)
	var work := SafeStore.writing_of(p)
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, text),
		func(q: String) -> int: return SaveService._run_check(q, expect_text if q == work else ""))


func _commit_failing(p: String) -> bool:
	return SafeStore.commit(p, func(q: String) -> bool: return false, func(q: String) -> int: return _check(q))


## 작업 슬롯 전부를 디렉터리로 막는다 (재할당으로 빠져나갈 수 없게). 해제는 _unblock_slots
func _block_slots(base: String) -> void:
	for si in range(0, SafeStore.WORK_SLOTS):
		var slot: String = base if si == 0 else "%s.%d" % [base, si]
		DirAccess.make_dir_recursive_absolute(_abs(slot))
		_write_raw_text(slot + "/blocker", "x")


func _unblock_slots(base: String) -> void:
	for si in range(0, SafeStore.WORK_SLOTS):
		var slot: String = base if si == 0 else "%s.%d" % [base, si]
		DirAccess.remove_absolute(_abs(slot + "/blocker"))
		DirAccess.remove_absolute(_abs(slot))


func _write_raw_text(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


# ---- 구버전 임시본 단독 (P0) ----

func test_p3_sole_tmp_write_failure_keeps_tmp_and_no_main() -> void:
	_setup_paths("tmp_wfail")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("legacy", 5))
	var before := _bytes(SafeStore.tmp_of(p))
	expect(not _commit_failing(p), "failed write reports failure")
	expect(_bytes(SafeStore.tmp_of(p)) == before, "sole valid tmp kept byte-identical after write failure")
	expect(not FileAccess.file_exists(p), "no main file appears from a failed save")
	expect(SafeStore.resolve(p, _check) == SafeStore.Status.OK and _marker_of(p) == "legacy", "tmp still recovers after failure")


func test_p3_sole_tmp_write_success_installs_and_retires_tmp() -> void:
	_setup_paths("tmp_wok")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("legacy", 5))
	expect(_commit_run(p, "fresh"), "save succeeds with a sole valid tmp present")
	expect(_marker_of(p) == "fresh", "new save is installed")
	expect(not FileAccess.file_exists(SafeStore.tmp_of(p)), "valid legacy tmp retired only after install")
	expect(_unsupported_files(p).is_empty(), "valid legacy tmp is not preserved as unsupported")


func test_p3_sole_tmp_install_stage_failure_keeps_tmp() -> void:
	_setup_paths("tmp_install")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("legacy", 5))
	var before := _bytes(SafeStore.tmp_of(p))
	# 설치 단계 실패 주입: 교체용 .old 자리를 비어 있지 않은 폴더로 막는다 (교체 전에 실패)
	var blocked := SafeStore.old_of(p)
	DirAccess.make_dir_recursive_absolute(_abs(blocked))
	var f := FileAccess.open(blocked + "/blocker", FileAccess.WRITE)
	f.store_string("x")
	f.close()
	expect(not _commit_run(p, "fresh"), "save fails when the install stage cannot proceed")
	expect(_bytes(SafeStore.tmp_of(p)) == before, "legacy tmp unchanged after install failure")
	DirAccess.remove_absolute(_abs(blocked + "/blocker"))
	DirAccess.remove_absolute(_abs(blocked))
	expect(SafeStore.resolve(p, _check) == SafeStore.Status.OK and _marker_of(p) == "legacy", "legacy tmp still recovers")


func test_p3_valid_tmp_with_leftover_work_file_keeps_both_candidates() -> void:
	_setup_paths("tmp_leftover")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("legacy", 5))
	_write_raw_text(SafeStore.writing_of(p), "broken leftover")
	expect(not _commit_failing(p), "failed write with leftover work file reports failure")
	expect(FileAccess.file_exists(SafeStore.tmp_of(p)) and _marker_of(p) != "<unreadable>" or SafeStore.resolve(p, _check) == SafeStore.Status.OK, "valid tmp survives a leftover work file")
	expect(SafeStore.resolve(p, _check) == SafeStore.Status.OK and _marker_of(p) == "legacy", "tmp recovers after leftover cleanup")


# ---- 미지원 임시본 (P1) ----

func test_p3_future_tmp_with_valid_bak_continues_and_keeps_tmp() -> void:
	_setup_paths("future_tmp_bak")
	var p: String = SaveService.path
	_commit_run(p, "b1")
	_commit_run(p, "b2")  # bak b1, main b2
	DirAccess.remove_absolute(_abs(p))
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("future", 6))
	var future_bytes := _bytes(SafeStore.tmp_of(p))
	expect(SafeStore.resolve(p, _check) == SafeStore.Status.OK, "continues from the valid backup")
	expect(_marker_of(p) == "b1", "main restored from the valid backup")
	expect(_bytes(SafeStore.tmp_of(p)) == future_bytes, "future tmp not destroyed during restore")
	expect(_commit_run(p, "b3"), "next save succeeds")
	var kept := _unsupported_files(SafeStore.tmp_of(p))
	expect(kept.size() == 1 and _bytes(kept[0]) == future_bytes, "future tmp preserved byte-identical before retirement")


func test_p3_schema_2_to_4_tmp_with_valid_bak_is_preserved() -> void:
	for v in [2, 3, 4]:
		_setup_paths("old_tmp_%d" % v)
		var p: String = SaveService.path
		_commit_run(p, "b1")
		_commit_run(p, "b2")
		DirAccess.remove_absolute(_abs(p))
		SaveService._write_text(SafeStore.tmp_of(p), _encoded("old", v))
		var old_bytes := _bytes(SafeStore.tmp_of(p))
		expect(SafeStore.resolve(p, _check) == SafeStore.Status.OK and _marker_of(p) == "b1", "schema %d tmp: continues from backup" % v)
		expect(_commit_run(p, "b3"), "schema %d tmp: next save succeeds" % v)
		var kept := _unsupported_files(SafeStore.tmp_of(p))
		expect(kept.size() == 1 and _bytes(kept[0]) == old_bytes, "schema %d tmp preserved byte-identical" % v)


func test_p3_unsupported_tmp_is_preserved_on_confirmed_new_game() -> void:
	_setup_paths("tmp_newgame")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("future", 6))
	var future_bytes := _bytes(SafeStore.tmp_of(p))
	expect(SaveService.abandon_run(), "confirmed new game succeeds after preservation")
	var kept := _unsupported_files(SafeStore.tmp_of(p))
	expect(kept.size() == 1 and _bytes(kept[0]) == future_bytes, "unsupported tmp preserved byte-identical")
	expect(not FileAccess.file_exists(SafeStore.tmp_of(p)), "tmp removed only after preservation")


func test_p3_unsupported_tmp_preservation_failure_keeps_tmp() -> void:
	_setup_paths("tmp_pfail")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("future", 6))
	var future_bytes := _bytes(SafeStore.tmp_of(p))
	var blocked := SafeStore.copying_of(SafeStore.tmp_of(p) + UNSUP + ".001")
	_block_slots(blocked)
	expect(not SaveService.abandon_run(), "new game fails when the unsupported tmp cannot be preserved")
	expect(_bytes(SafeStore.tmp_of(p)) == future_bytes, "unsupported tmp kept byte-identical")
	expect(_unsupported_files(p).is_empty(), "no partial preserved copy")
	_unblock_slots(blocked)


func test_p3_valid_main_and_unsupported_tmp_autosave_preserves_tmp() -> void:
	_setup_paths("main_and_future_tmp")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	SaveService._write_text(SafeStore.tmp_of(p), _encoded("future", 6))
	var future_bytes := _bytes(SafeStore.tmp_of(p))
	expect(_commit_run(p, "m2"), "autosave succeeds with a valid main")
	expect(_marker_of(p) == "m2", "main holds the new save")
	var kept := _unsupported_files(SafeStore.tmp_of(p))
	expect(kept.size() == 1 and _bytes(kept[0]) == future_bytes, "unsupported tmp preserved byte-identical")
	expect(_marker_of(SafeStore.bak_of(p)) == "m1", "normal backup keeps the previous valid save")


# ---- 정산 기록 차단 · 재시도 (P0 정산) ----

func test_p3_pause_settlement_record_corrupt_blocks_resume_and_is_kept() -> void:
	_setup_paths("settle_corrupt")
	var sp: String = SaveService.settle_path
	_write_raw_text(sp, "[settle\nrun_id = ")  # 깨진 기록
	var before := _bytes(sp)
	expect(SaveService.settlement_state()["state"] == "broken", "corrupt record blocks resume")
	expect(not SaveService.recover_settlement(), "recovery refuses to enter with a corrupt record")
	expect(not SaveService.settle_complete(31, 9401, 0, false) and _bytes(sp) == before, "new settlement refused while record is broken, record kept")
	expect(_bytes(sp) == before, "corrupt record is not auto-deleted")


func test_p3_pause_settlement_record_unreadable_blocks_resume_and_is_kept() -> void:
	_setup_paths("settle_unreadable")
	var sp: String = SaveService.settle_path
	DirAccess.make_dir_recursive_absolute(_abs(sp))  # 읽을 수 없는 자리
	expect(SaveService.settlement_state()["state"] == "broken", "unreadable record blocks resume")
	expect(DirAccess.dir_exists_absolute(_abs(sp)), "unreadable record is not deleted")
	DirAccess.remove_absolute(_abs(sp))


func test_p3_settlement_fault_cleared_then_retry_pays_once() -> void:
	_setup_paths("settle_retry")
	var sp: String = SaveService.settle_path
	_write_raw_text(sp, "[settle\nbroken")
	expect(SaveService.settlement_state()["state"] == "broken", "fault blocks entry first")
	# 사용자 조치 가정: 깨진 기록을 치운 뒤 다시 시도
	DirAccess.remove_absolute(_abs(sp))
	expect(SaveService.settlement_state()["state"] == "none", "no record means resume is allowed")
	expect(SaveService.settle_run(31, 9601, 0, false), "retry settles successfully")
	expect(MetaService.points == 131, "payout applied once after the retry (got %d)" % MetaService.points)
	expect(SaveService.settle_run(31, 9601, 0, false) and MetaService.points == 131, "repeat of the same run never pays again")
