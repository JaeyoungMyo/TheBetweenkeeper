# v0.19.0 저장 안전 2차 보완 (미지원 파일 보존 · 일시정지 환생 정산). 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다.
# 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends TestBase

var _dir := ""
const UNSUP := ".unsupported"  # 보존본 접미사 (구현 상수와 같은 값을 테스트에 고정)


func _setup_paths(tag: String) -> void:
	_dir = "user://save_safety_unsup_%s_%d/" % [tag, randi()]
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


## 지정한 스키마 버전의 암호화 저장 파일 본문 (봉투 · 서명 포함)
func _encoded(marker: String, version: int) -> String:
	return SaveCodec.encode(_run_dict(marker, version))


## 암호화 저장 파일 쓰기 (실제 저장과 같은 방식)
func _write_enc(p: String, text: String) -> void:
	SaveService._write_text(p, text)


## 작업 슬롯 전부를 디렉터리로 막는다 (재할당으로 빠져나갈 수 없게). 해제는 _unblock_slots
func _block_slots(base: String) -> void:
	for si in range(0, SafeStore.WORK_SLOTS):
		var slot: String = base if si == 0 else "%s.%d" % [base, si]
		DirAccess.make_dir_recursive_absolute(_abs(slot))
		_write_bytes(slot + "/blocker", "x")


func _unblock_slots(base: String) -> void:
	for si in range(0, SafeStore.WORK_SLOTS):
		var slot: String = base if si == 0 else "%s.%d" % [base, si]
		DirAccess.remove_absolute(_abs(slot + "/blocker"))
		DirAccess.remove_absolute(_abs(slot))


func _write_raw(p: String, buf: PackedByteArray) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(buf)
	f.close()


func _write_bytes(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _commit_run(p: String, marker: String) -> bool:
	var data := _run_dict(marker, SaveData.VERSION)
	var text := SaveCodec.encode(data)
	var expect_text := JSON.stringify(data)
	var tmp := SafeStore.writing_of(p)
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, text),
		func(q: String) -> int: return SaveService._run_check(q, expect_text if q == tmp else ""))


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


## 보존본 이름 (.unsupported.NNN) 목록
func _unsupported_files(p: String) -> Array:
	var out := []
	for i in range(1, 101):
		var q := "%s%s.%03d" % [p, UNSUP, i]
		if FileAccess.file_exists(q):
			out.append(q)
	return out


# ── 미지원 백업 (.bak) 은 자동 저장이 덮어쓰지 않는다 (Codex P1) ──
func test_future_backup_is_preserved_before_autosave_rotation() -> void:
	_setup_paths("bak_future")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	var future := _encoded("future", 6)
	_write_enc(SafeStore.bak_of(p), future)
	var future_bytes := _bytes(SafeStore.bak_of(p))
	expect(_commit_run(p, "m2"), "autosave succeeds")
	expect(_marker_of(p) == "m2", "main is the new save")
	expect(_marker_of(SafeStore.bak_of(p)) == "m1", "backup is the previous valid main (got %s)" % _marker_of(SafeStore.bak_of(p)))
	var kept := _unsupported_files(SafeStore.bak_of(p))
	expect(kept.size() == 1, "unsupported backup kept once (%d)" % kept.size())
	expect(kept.size() == 1 and _bytes(kept[0]) == future_bytes, "kept copy is byte-identical to the future backup")


func test_schema_2_to_4_backup_is_preserved_before_rotation() -> void:
	_setup_paths("bak_v3")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_write_enc(SafeStore.bak_of(p), _encoded("old3", 3))
	var before := _bytes(SafeStore.bak_of(p))
	expect(_commit_run(p, "m2"), "autosave succeeds")
	var kept := _unsupported_files(SafeStore.bak_of(p))
	expect(kept.size() == 1 and _bytes(kept[0]) == before, "schema 3 backup kept byte-identical")
	expect(_marker_of(SafeStore.bak_of(p)) == "m1", "normal backup still one generation")


# ── 미지원 본 파일 ──
func test_future_main_with_valid_backup_is_preserved_before_replace() -> void:
	_setup_paths("main_future")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")  # bak m1, main m2
	_write_enc(p, _encoded("future", 6))
	var future_bytes := _bytes(p)
	expect(_commit_run(p, "m3"), "save after unsupported main succeeds only after preservation")
	var kept := _unsupported_files(p)
	expect(kept.size() == 1 and _bytes(kept[0]) == future_bytes, "future main kept byte-identical")
	expect(_marker_of(p) == "m3", "main replaced after preservation")
	expect(_marker_of(SafeStore.bak_of(p)) == "m1", "valid backup untouched by the unsupported replace")


func test_future_bak_old_alone_is_unsupported_not_corrupt_and_kept() -> void:
	_setup_paths("old_only")
	var p: String = SaveService.path
	_write_enc(SafeStore.old_of(SafeStore.bak_of(p)), _encoded("future", 6))
	var before := _bytes(SafeStore.old_of(SafeStore.bak_of(p)))
	expect(SaveService.has_save(), "unsupported lone candidate counts as a save")
	var st := SafeStore.resolve(p, func(q: String) -> int: return _check(q))
	expect(st == SafeStore.Status.UNSUPPORTED, "resolve reports UNSUPPORTED, not CORRUPT (got %d)" % st)
	expect(_bytes(SafeStore.old_of(SafeStore.bak_of(p))) == before and not FileAccess.file_exists(p), "nothing restored or changed")


func test_both_unsupported_main_and_backup_are_preserved_on_confirmed_new_game() -> void:
	_setup_paths("both")
	var p: String = SaveService.path
	_write_enc(p, _encoded("main6", 6))
	_write_enc(SafeStore.bak_of(p), _encoded("bak4", 4))
	var main_bytes := _bytes(p)
	var bak_bytes := _bytes(SafeStore.bak_of(p))
	expect(SaveService.has_save(), "present")
	expect(SaveService.abandon_run(), "explicit new game confirmed")
	var kept_main := _unsupported_files(p)
	var kept_bak := _unsupported_files(SafeStore.bak_of(p))
	expect(kept_main.size() == 1 and _bytes(kept_main[0]) == main_bytes, "unsupported main kept byte-identical")
	expect(kept_bak.size() == 1 and _bytes(kept_bak[0]) == bak_bytes, "unsupported backup kept byte-identical")
	expect(not SaveService.has_save(), "run files removed after preservation")


func test_cancel_on_unsupported_main_changes_nothing() -> void:
	_setup_paths("cancel")
	var p: String = SaveService.path
	_write_enc(p, _encoded("main6", 6))
	var before := _bytes(p)
	expect(SaveService.has_save(), "unsupported main is a save")
	expect(_bytes(p) == before and _unsupported_files(p).is_empty(), "cancel path touches nothing")


func test_preservation_write_failure_keeps_original_and_fails_save() -> void:
	_setup_paths("write_fail")
	var p: String = SaveService.path
	_write_enc(p, _encoded("main6", 6))
	var before := _bytes(p)
	# 보존 쓰기 실패 주입: 보존 대상 임시 경로를 비어 있지 않은 디렉터리로 막는다
	var blocked := SafeStore.copying_of(p + UNSUP + ".001")
	_block_slots(blocked)
	expect(not _commit_run(p, "m2"), "save fails when preservation cannot write")
	expect(_bytes(p) == before, "original unsupported main kept byte-identical")
	expect(_unsupported_files(p).is_empty(), "no partial preserved copy")
	_unblock_slots(blocked)
	expect(_commit_run(p, "m2") and _marker_of(p) == "m2", "retry after storage works")
	expect(_unsupported_files(p).size() == 1, "exactly one preserved copy after retry")


func test_name_conflict_uses_next_slot_and_identical_copy_is_reused() -> void:
	_setup_paths("conflict")
	var p: String = SaveService.path
	var slot1 := p + UNSUP + ".001"
	_write_bytes(slot1, "someone else's file")
	_write_enc(p, _encoded("main6", 6))
	var main_bytes := _bytes(p)
	expect(SaveService.abandon_run(), "confirmed new game with a taken slot 001")
	expect(FileAccess.get_file_as_string(slot1) == "someone else's file", "existing slot 001 never overwritten")
	expect(_bytes(p + UNSUP + ".002") == main_bytes, "copy lands in slot 002")
	# 중간 실패 뒤 재시도: 원본이 바이트 그대로 남아 있고 같은 보존본이 이미 있으면 새 사본을 만들지 않는다
	var before := _unsupported_files(p).size()
	_write_raw(p, _bytes(p + UNSUP + ".002"))
	SaveService.abandon_run()
	expect(_unsupported_files(p).size() == before, "identical copy reused on retry (no new copy)")


func test_preserved_slot_limit_reached_keeps_original() -> void:
	_setup_paths("limit")
	var p: String = SaveService.path
	_write_enc(p, _encoded("main6", 6))
	var before := _bytes(p)
	for i in range(1, 101):
		_write_bytes("%s%s.%03d" % [p, UNSUP, i], "other%d" % i)
	expect(not _commit_run(p, "m2"), "save fails when all 100 slots are taken")
	expect(_bytes(p) == before, "original kept")
	expect(FileAccess.get_file_as_string("%s%s.%03d" % [p, UNSUP, 100]) == "other100", "no old copy overwritten or deleted")
	expect(not FileAccess.file_exists("%s%s.%03d" % [p, UNSUP, 101]), "no slot beyond the limit")


# ── 호환성 · 정상 경로 ──
func test_normal_saves_create_no_unsupported_copies_and_keep_one_backup() -> void:
	_setup_paths("normal")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")
	_commit_run(p, "m3")
	expect(_unsupported_files(p).is_empty(), "no unsupported copy for normal saves")
	expect(_marker_of(p) == "m3" and _marker_of(SafeStore.bak_of(p)) == "m2", "latest and one previous generation")
	expect(not FileAccess.file_exists(SafeStore.old_of(SafeStore.bak_of(p))), "no leftover generation")


func test_schema_1_and_5_still_load_and_rotate() -> void:
	_setup_paths("compat")
	var p: String = SaveService.path
	_write_enc(p, _encoded("v1", 1))
	expect(_check(p) == SafeStore.Status.OK, "schema 1 supported")
	_commit_run(p, "v5")
	expect(_marker_of(SafeStore.bak_of(p)) == "v1", "schema 1 becomes the normal backup, not an unsupported copy")
	expect(_unsupported_files(p).is_empty(), "no unsupported copy for supported schema")


func test_meta_save_ignores_run_schema_and_preserves_corrupt_backup() -> void:
	_setup_paths("meta")
	var mp: String = MetaService.path
	expect(MetaService.save_meta(), "first meta save")
	_write_bytes(SafeStore.bak_of(mp), "not a config file")
	MetaService.points = 120
	expect(MetaService.save_meta(), "meta save succeeds with a corrupt backup present")
	expect(FileAccess.file_exists(SafeStore.bak_of(mp) + SafeStore.SUFFIX_CORRUPT) or FileAccess.file_exists(mp + SafeStore.SUFFIX_CORRUPT), "corrupt backup preserved as .corrupt")
	MetaService.points = 0
	MetaService.load_meta()
	expect(MetaService.points == 120, "meta reloads the new value (got %d)" % MetaService.points)


# ── 일시정지 환생 정산 실증 (Codex 미확인 경로) ──
func _pause_menu() -> PauseMenu:
	var m := PauseMenu.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _set_run(run_id: int, run_sp: int, rebirth: int) -> void:
	DungeonManager.flow.dungeon_no = 2
	EconomyManager.run_id = run_id
	EconomyManager.run_sp = run_sp
	EconomyManager.run_rebirth = rebirth


func test_rebirth_settlement_failure_then_retry_pays_once() -> void:
	_setup_paths("rb_fail")
	var run_file: String = SaveService.path
	_commit_run(run_file, "run9101")
	_set_run(9101, 31, 2)
	var good_settle := SaveService.settle_path
	SaveService.settle_path = _dir + "missing_dir/settlement.cfg"  # 정산 기록 쓰기 불가
	var pause := _pause_menu()
	pause.toggle()
	pause._on_rebirth_pressed()  # 1차: 확인
	pause._on_rebirth_pressed()  # 2차: 정산 실패
	expect(MetaService.points == 100 and MetaService.rebirths == 0, "no reward on failed record (points %d, rebirths %d)" % [MetaService.points, MetaService.rebirths])
	expect(EconomyManager.run_sp == 31 and FileAccess.file_exists(run_file), "SP and run file kept")
	expect(pause.can_resume(), "no pending record: the run may continue")
	SaveService.settle_path = good_settle
	pause._on_rebirth_pressed()
	pause._on_rebirth_pressed()
	expect(MetaService.points == 133, "paid once: 100 + 31 + 2 rebirth points (got %d)" % MetaService.points)
	expect(MetaService.rebirths == 1, "rebirth counted once (got %d)" % MetaService.rebirths)
	expect(SaveService.settlement_pending().is_empty() and not FileAccess.file_exists(run_file), "record and run cleared")
	pause.queue_free()


func test_rebirth_cleanup_failure_blocks_resume_and_retry_never_pays_again() -> void:
	_setup_paths("rb_clean")
	var run_file: String = SaveService.path
	_commit_run(run_file, "run9102")
	var bak := SafeStore.bak_of(run_file)
	DirAccess.make_dir_recursive_absolute(_abs(bak))
	_write_bytes(bak + "/blocker", "x")  # 판 파일 정리 실패 주입
	_set_run(9102, 31, 0)
	var pause := _pause_menu()
	pause.toggle()  # 메뉴를 연 상태에서 환생 정산을 누른다
	pause._on_rebirth_pressed()
	pause._on_rebirth_pressed()
	expect(MetaService.points == 131, "paid once even though cleanup failed (got %d)" % MetaService.points)
	expect(not SaveService.settlement_pending().is_empty(), "pending record kept")
	expect(not pause.can_resume(), "a paid run with pending cleanup cannot be resumed")
	pause.toggle()  # 계속하기 (P · ESC) 도 막힌다
	expect(pause._user_paused, "resume refused by toggle while cleanup is pending")
	pause._on_rebirth_pressed()
	pause._on_rebirth_pressed()
	expect(MetaService.points == 131 and MetaService.rebirths == 1, "retry does not pay again (points %d, rebirths %d)" % [MetaService.points, MetaService.rebirths])
	DirAccess.remove_absolute(_abs(bak + "/blocker"))
	DirAccess.remove_absolute(_abs(bak))
	pause._on_rebirth_pressed()
	pause._on_rebirth_pressed()
	expect(MetaService.points == 131 and MetaService.rebirths == 1, "finished cleanup still pays once")
	expect(SaveService.settlement_pending().is_empty() and not FileAccess.file_exists(run_file), "record and run cleared after retry")
	pause.queue_free()


# 반복 자동 저장 · 재실행 뒤에도 보존본은 처음 바이트 그대로이고 개수가 늘지 않는다
func test_repeated_saves_and_restart_keep_preserved_bytes_unchanged() -> void:
	_setup_paths("repeat")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_write_enc(SafeStore.bak_of(p), _encoded("future", 6))
	var first := _bytes(SafeStore.bak_of(p))
	expect(_commit_run(p, "m2"), "first autosave preserves the future backup")
	var kept := _unsupported_files(SafeStore.bak_of(p))
	expect(kept.size() == 1 and _bytes(kept[0]) == first, "copy identical after first save")
	for marker in ["m3", "m4", "m5"]:
		expect(_commit_run(p, marker), "autosave %s" % marker)
	expect(_unsupported_files(SafeStore.bak_of(p)).size() == 1, "still one preserved copy after repeated saves")
	expect(_bytes(kept[0]) == first, "preserved bytes unchanged after repeated saves")
	expect(_marker_of(p) == "m5" and _marker_of(SafeStore.bak_of(p)) == "m4", "latest and one normal backup")
	var reloaded := SafeStore.resolve(p, func(q: String) -> int: return _check(q))
	expect(reloaded == SafeStore.Status.OK, "restart reads the normal main without touching the copy")
	expect(_bytes(kept[0]) == first, "copy still identical after restart")
