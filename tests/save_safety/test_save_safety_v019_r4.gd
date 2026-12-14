# v0.19.0 저장 안전 4차 최소 보완 (SAVE-R04-A): 작업 파일 경로 충돌. 기존 .writing · .copying (정상 · 미래 · 손상 · 디렉터리) 은 보존된다.
# 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다. 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends TestBase

var _dir := ""


func _setup_paths(tag: String) -> void:
	_dir = "user://save_safety_r4_%s_%d/" % [tag, randi()]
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


func _commit_run(p: String, marker: String) -> bool:
	var data := _run_dict(marker, SaveData.VERSION)
	var text := SaveCodec.encode(data)
	var expect_text := JSON.stringify(data)
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, text),
		func(q: String) -> int: return SaveService._run_check(q, expect_text if SafeStore.is_work_slot(q, SafeStore.writing_of(p)) else ""))


func _write_text_file(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## 기본 이름과 번호 슬롯의 작업 파일 개수 (기존 + 이번 작업이 만든 것 모두 센다)
func _work_count(p: String) -> int:
	var n := 0
	for base in [SafeStore.writing_of(p), SafeStore.copying_of(p), SafeStore.copying_of(SafeStore.bak_of(p))]:
		for i in range(0, SafeStore.WORK_SLOTS):
			var q: String = base if i == 0 else "%s.%d" % [base, i]
			if FileAccess.file_exists(q) or DirAccess.dir_exists_absolute(_abs(q)):
				n += 1
	return n


# 1. 본 파일 없음 + 정상 .bak + 미래 .copying → 이어하기 (기존 .copying 보존)
func test_r4_01_missing_main_with_valid_bak_keeps_future_copying() -> void:
	_setup_paths("copying_future")
	var p: String = SaveService.path
	_commit_run(p, "b1")
	_commit_run(p, "b2")  # bak b1, main b2
	DirAccess.remove_absolute(_abs(p))
	SaveService._write_text(SafeStore.copying_of(p), _encoded("future", 6))
	var before := _bytes(SafeStore.copying_of(p))
	expect(SafeStore.resolve(p, _check) == SafeStore.Status.OK, "resume succeeds from the valid backup")
	expect(_marker_of(p) == "b1", "main restored from the valid backup")
	expect(FileAccess.file_exists(SafeStore.copying_of(p)), "existing future .copying still present")
	expect(_bytes(SafeStore.copying_of(p)) == before, "existing future .copying byte-identical")


# 2. 정상 .writing 존재 + 신규 저장
func test_r4_02_valid_writing_leftover_is_kept_and_save_succeeds() -> void:
	_setup_paths("writing_valid")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.writing_of(p), _encoded("leftover", 5))
	var before := _bytes(SafeStore.writing_of(p))
	expect(_commit_run(p, "new"), "save succeeds with a valid .writing present")
	expect(_marker_of(p) == "new", "new save installed")
	expect(FileAccess.file_exists(SafeStore.writing_of(p)) and _bytes(SafeStore.writing_of(p)) == before, "valid .writing kept byte-identical")


# 3. 미래 .writing 존재 + 신규 저장
func test_r4_03_future_writing_leftover_is_kept_and_save_succeeds() -> void:
	_setup_paths("writing_future")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.writing_of(p), _encoded("future", 6))
	var before := _bytes(SafeStore.writing_of(p))
	expect(_commit_run(p, "new"), "save succeeds with a future .writing present")
	expect(_marker_of(p) == "new", "new save installed")
	expect(_bytes(SafeStore.writing_of(p)) == before, "future .writing byte-identical after save")


# 4. .copying 과 .writing 동시 존재
func test_r4_04_copying_and_writing_both_kept() -> void:
	_setup_paths("both")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	SaveService._write_text(SafeStore.writing_of(p), _encoded("w", 6))
	SaveService._write_text(SafeStore.copying_of(p), _encoded("c", 6))
	var bw := _bytes(SafeStore.writing_of(p))
	var bc := _bytes(SafeStore.copying_of(p))
	expect(_commit_run(p, "m2"), "save succeeds with both work files present")
	expect(_bytes(SafeStore.writing_of(p)) == bw and _bytes(SafeStore.copying_of(p)) == bc, "both existing work files byte-identical")


# 5. 여러 작업 경로 연속 충돌 (기본 · .1 · .2 · .3 점유)
func test_r4_05_consecutive_slot_conflicts_are_skipped() -> void:
	_setup_paths("consecutive")
	var p: String = SaveService.path
	var occupied := []
	for i in range(0, 4):
		var q: String = SafeStore.writing_of(p) if i == 0 else "%s.%d" % [SafeStore.writing_of(p), i]
		SaveService._write_text(q, _encoded("slot%d" % i, 6))
		occupied.append([q, _bytes(q)])
	expect(_commit_run(p, "new"), "save succeeds after skipping four occupied slots")
	expect(_marker_of(p) == "new", "new save installed")
	var all_same := true
	for pair in occupied:
		all_same = all_same and _bytes(pair[0]) == pair[1]
	expect(all_same, "every occupied slot kept byte-identical")


# 6. 작업 경로와 같은 이름의 디렉터리
func test_r4_06_directory_at_work_path_is_not_removed() -> void:
	_setup_paths("dir_conflict")
	var p: String = SaveService.path
	DirAccess.make_dir_recursive_absolute(_abs(SafeStore.writing_of(p)))
	expect(_commit_run(p, "new"), "save succeeds next to a directory at the work path")
	expect(DirAccess.dir_exists_absolute(_abs(SafeStore.writing_of(p))), "directory at the work path kept")
	expect(_marker_of(p) == "new", "new save installed")


# 7. 작업 경로를 모두 쓸 수 없음 → 원본 보존 후 안전 실패
func test_r4_07_no_free_slot_fails_safely_and_keeps_originals() -> void:
	_setup_paths("no_slot")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	var main_before := _bytes(p)
	var occupied := []
	for i in range(0, SafeStore.WORK_SLOTS):
		var q: String = SafeStore.writing_of(p) if i == 0 else "%s.%d" % [SafeStore.writing_of(p), i]
		SaveService._write_text(q, _encoded("occ%d" % i, 6))
		occupied.append([q, _bytes(q)])
	expect(not _commit_run(p, "m2"), "save fails when every work slot is taken")
	expect(_bytes(p) == main_before and _marker_of(p) == "m1", "main kept byte-identical")
	var all_same := true
	for pair in occupied:
		all_same = all_same and _bytes(pair[0]) == pair[1]
	expect(all_same, "all occupied work files kept byte-identical")


# 8. 쓰기 실패 및 설치 실패 후 기존 작업 파일 보존
func test_r4_08_failed_write_keeps_existing_work_file() -> void:
	_setup_paths("write_fail")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.copying_of(p), _encoded("future", 6))
	var before := _bytes(SafeStore.copying_of(p))
	expect(not SafeStore.commit(p, func(q: String) -> bool: return false, func(q: String) -> int: return _check(q)), "failed write reports failure")
	expect(_bytes(SafeStore.copying_of(p)) == before, "existing .copying untouched after failed write")
	expect(_work_count(p) == 1, "only the existing file remains, no leftover from this attempt")


# 9. 정상 저장 완료 후 이번 작업이 만든 임시 파일 정리
func test_r4_09_successful_save_removes_own_work_files() -> void:
	_setup_paths("own_cleanup")
	var p: String = SaveService.path
	expect(_commit_run(p, "m1"), "first save succeeds")
	expect(_commit_run(p, "m2"), "second save succeeds")
	expect(_work_count(p) == 0, "no work file left after successful saves")
	expect(_marker_of(p) == "m2", "latest save is main")


# 10. 반복 저장 시 작업 파일 누적 없음 (기존 작업 파일 없이 여러 번)
func test_r4_10_repeated_saves_do_not_accumulate_work_files() -> void:
	_setup_paths("repeat")
	var p: String = SaveService.path
	var ok := true
	for i in range(0, 6):
		ok = ok and _commit_run(p, "r%d" % i)
	expect(ok, "six saves succeed in a row")
	expect(_work_count(p) == 0, "no accumulation after repeated saves")
	expect(_marker_of(p) == "r5" and _marker_of(SafeStore.bak_of(p)) == "r4", "one main and one backup remain")
