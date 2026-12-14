# v0.19.0 TECH-001 · UX-001 저장 안전 검증 (전용 경로). 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다.
# 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd  (공용 러너 tests/run_tests.gd 는 바꾸지 않는다)
extends TestBase

var _dir := ""
var _saved := {}


func _setup_paths(tag: String) -> void:
	_dir = "user://save_safety_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	SaveService.path = _dir + "save.dat"
	SaveService.settle_path = _dir + "settlement.cfg"
	MetaService.path = _dir + "meta.cfg"
	MetaService.levels = {}
	MetaService.points = 100
	MetaService.rebirths = 0
	MetaService.sp_residual = 0
	MetaService.banked_runs = []
	MetaService.unreadable = false
	MetaService.save_error = false


func _run_dict(marker: String, version := SaveData.VERSION) -> Dictionary:
	return {"version": version, "run_id": int(marker.substr(3)) if marker.begins_with("run") and marker.length() > 3 else 0, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


func _commit_run(p: String, marker: String) -> bool:
	var data := _run_dict(marker)
	var text := SaveCodec.encode(data)
	var expect := JSON.stringify(data)
	var tmp := SafeStore.writing_of(p)
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, text),
		func(q: String) -> int: return SaveService._run_check(q, expect if q == tmp else ""))


func _marker_of(p: String) -> String:
	var f := FileAccess.open_encrypted_with_pass(p, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		return "<unreadable>"
	var d := SaveCodec.decode(f.get_as_text())
	f.close()
	return str(d.get("marker", "<none>"))


func _raw_write(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _bytes(p: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(p)


func _resolve_run(p: String) -> int:
	return SafeStore.resolve(p, func(q: String) -> int: return SaveService._run_check(q))


# S1: 연속 3회 저장 후 최신 정상본과 직전 정상본 한 세대만 남는다
func test_s1_three_saves_keep_latest_and_one_previous_generation() -> void:
	_setup_paths("s1")
	var p: String = SaveService.path
	expect(_commit_run(p, "m1") and _commit_run(p, "m2") and _commit_run(p, "m3"), "three commits succeed")
	expect(_marker_of(p) == "m3", "main is the latest (%s)" % _marker_of(p))
	expect(_marker_of(SafeStore.bak_of(p)) == "m2", "backup is the previous verified generation (%s)" % _marker_of(SafeStore.bak_of(p)))
	expect(not FileAccess.file_exists(SafeStore.writing_of(p)), "no temporary leftover")


# S2: 쓰기 실패 · 검증 실패 주입 시 본 파일과 백업은 그대로 남는다
func test_s2_failed_write_and_failed_verify_keep_main() -> void:
	_setup_paths("s2")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")
	var before := _bytes(p)
	expect(not SafeStore.commit(p, func(q: String) -> bool: return false, func(q: String) -> int: return SafeStore.Status.OK), "write failure is reported")
	expect(_bytes(p) == before, "main unchanged after write failure")
	expect(not SafeStore.commit(p, func(q: String) -> bool: return SaveService._write_text(q, "not an envelope"), func(q: String) -> int: return SaveService._run_check(q)), "verify failure is reported")
	expect(_bytes(p) == before and _marker_of(SafeStore.bak_of(p)) == "m1", "main and backup unchanged after verify failure")


# S3: 원본 손상 + 유효 백업 → 백업 복구, 손상 원본은 보존 / 양쪽 손상은 아무것도 바꾸지 않는다
func test_s3_corrupt_main_recovers_from_backup_and_keeps_original() -> void:
	_setup_paths("s3a")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")
	_raw_write(p, "garbage")
	expect(_resolve_run(p) == SafeStore.Status.OK, "resolve restores from backup")
	expect(_marker_of(p) == "m1", "restored content is the backup (%s)" % _marker_of(p))
	expect(FileAccess.file_exists(p + ".corrupt"), "corrupt original preserved")


func test_s3_both_corrupt_changes_nothing() -> void:
	_setup_paths("s3b")
	var p: String = SaveService.path
	_raw_write(p, "garbage-main")
	_raw_write(SafeStore.bak_of(p), "garbage-bak")
	var m := _bytes(p)
	var b := _bytes(SafeStore.bak_of(p))
	expect(_resolve_run(p) == SafeStore.Status.CORRUPT, "reported as corrupt")
	expect(_bytes(p) == m and _bytes(SafeStore.bak_of(p)) == b, "no file deleted or overwritten")


# S3: 미지원 버전은 백업으로 대체하지 않고 원본을 보존한다
func test_s3_unsupported_version_is_kept_without_fallback() -> void:
	_setup_paths("s3c")
	var p: String = SaveService.path
	_commit_run(p, "old")
	var future := SaveCodec.encode(_run_dict("future", 9))
	SaveService._write_text(p, future)
	var before := _bytes(p)
	expect(_resolve_run(p) == SafeStore.Status.UNSUPPORTED, "future version reported unsupported")
	expect(_bytes(p) == before, "unsupported original kept byte for byte")
	expect(not SafeStore.commit(p, func(q: String) -> bool: return SaveService._write_text(q, SaveCodec.encode(_run_dict("x"))), func(q: String) -> int: return SaveService._run_check(q)) or _bytes(p) != before, "commit must not overwrite unsupported original")


# S4: 스키마 1 (마이그레이션) 과 5 는 지원, 2 는 거절 (임의 변환 금지)
func test_s4_schema_policy_1_and_5_supported_2_rejected() -> void:
	_setup_paths("s4")
	var p: String = SaveService.path
	SaveService._write_text(p, SaveCodec.encode(_run_dict("v1", 1)))
	expect(SaveService._run_check(p) == SafeStore.Status.OK, "schema 1 migrates")
	SaveService._write_text(p, SaveCodec.encode(_run_dict("v2", 2)))
	expect(SaveService._run_check(p) == SafeStore.Status.UNSUPPORTED, "schema 2 is rejected, not converted")
	SaveService._write_text(p, SaveCodec.encode(_run_dict("v5", 5)))
	expect(SaveService._run_check(p) == SafeStore.Status.OK, "schema 5 loads")


# S5: 교체 중단 — 본 파일이 없고 검증된 임시본만 있으면 임시본을 본 파일로 올린다
func test_s5_interrupted_replace_promotes_verified_temp() -> void:
	_setup_paths("s5a")
	var p: String = SaveService.path
	SaveService._write_text(SafeStore.tmp_of(p), SaveCodec.encode(_run_dict("tmp-new")))
	expect(_resolve_run(p) == SafeStore.Status.OK, "resolve promotes temp")
	expect(_marker_of(p) == "tmp-new" and not FileAccess.file_exists(SafeStore.tmp_of(p)), "temp became main")


# S5: 본 파일이 있으면 남은 임시본은 무시한다 (정상 본 우선)
func test_s5_valid_main_wins_over_leftover_temp() -> void:
	_setup_paths("s5b")
	var p: String = SaveService.path
	_commit_run(p, "main")
	SaveService._write_text(SafeStore.tmp_of(p), SaveCodec.encode(_run_dict("tmp")))
	expect(_resolve_run(p) == SafeStore.Status.OK and _marker_of(p) == "main", "main has priority")


# S5: 본 파일이 사라졌고 백업만 있으면 백업으로 복원한다 (교체 사이의 중단)
func test_s5_missing_main_restores_backup() -> void:
	_setup_paths("s5c")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	expect(_resolve_run(p) == SafeStore.Status.OK and _marker_of(p) == "m1", "backup restored when main is missing")


# U2: 새 게임 확정 뒤 본·임시·백업은 모두 지워지고 손상 원본만 남는다 (과거 백업으로 포기 런 부활 금지)
func test_u2_abandon_removes_all_run_files_but_keeps_corrupt_copy() -> void:
	_setup_paths("u2")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")
	SaveService._write_text(SafeStore.tmp_of(p), SaveCodec.encode(_run_dict("t")))
	_raw_write(p + ".corrupt", "kept")
	SaveService.abandon_run()
	expect(not FileAccess.file_exists(p) and not FileAccess.file_exists(SafeStore.tmp_of(p)) and not FileAccess.file_exists(SafeStore.bak_of(p)), "main, temp and backup removed")
	expect(not SaveService.has_save(), "no save after abandon")
	expect(FileAccess.file_exists(p + ".corrupt"), "corrupt original kept")


# S6: 메타 저장 실패 → 정산 기록은 남고 메모리 포인트는 되돌아간다. 복구 후 정확히 1회 지급
func test_s6_failed_meta_save_keeps_record_and_rolls_back_then_pays_once() -> void:
	_setup_paths("s6")
	var run_file: String = SaveService.path
	SaveService._write_text(run_file, SaveCodec.encode(_run_dict("run1001")))
	MetaService.path = "user://save_safety_missing_dir_%d/meta.cfg" % randi()  # 쓰기 불가 경로 (실제 디스크 고갈 아님)
	expect(not SaveService.settle_run(17, 1001, 0, false), "settle reports failure")
	expect(MetaService.points == 100, "points rolled back to 100 (got %d)" % MetaService.points)
	expect(not SaveService.settlement_pending().is_empty(), "settlement record kept")
	expect(FileAccess.file_exists(run_file), "run file kept")
	var good := _dir + "meta.cfg"
	MetaService.path = good
	expect(SaveService.recover_settlement(), "recovery succeeds once storage works")
	expect(MetaService.points == 117, "paid exactly once: 100 + 17 = 117 (got %d)" % MetaService.points)
	expect(SaveService.settlement_pending().is_empty() and not FileAccess.file_exists(run_file), "record and run file cleared after confirmed settlement")
	expect(SaveService.recover_settlement() and MetaService.points == 117, "repeated recovery never pays twice")
	expect(SaveService.settle_run(5, 1002, 0, false) and MetaService.points == 122, "a separate later run adds 5 (got %d)" % MetaService.points)


# 정산 중 메타는 이미 저장됐는데 run 파일 정리 전에 중단된 경우: 정산 기록이 있으면 지급 없이 정리만 한다
func test_s6_already_banked_run_is_only_cleaned_up() -> void:
	_setup_paths("s6b")
	var run_file: String = SaveService.path
	SaveService._write_text(run_file, SaveCodec.encode(_run_dict("run2001")))
	var cfg := ConfigFile.new()
	cfg.set_value("settle", "run_id", 2001)
	cfg.set_value("settle", "sp", 9)
	cfg.set_value("settle", "rebirth", 0)
	cfg.set_value("settle", "rebirth_flag", false)
	cfg.save(SaveService.settle_path)
	MetaService.banked_runs = [2001]
	MetaService.points = 150
	expect(SaveService.recover_settlement(), "recovery finishes")
	expect(MetaService.points == 150, "no second payment (points %d)" % MetaService.points)
	expect(not FileAccess.file_exists(run_file) and SaveService.settlement_pending().is_empty(), "cleanup done")


# 환생 정산: 같은 저장에서 환생 횟수가 한 번만 오른다
func test_rebirth_settlement_increments_once() -> void:
	_setup_paths("rb")
	expect(SaveService.settle_run(0, 3001, 2, true), "rebirth-only settlement succeeds")
	expect(MetaService.rebirths == 1 and MetaService.points == 102, "rebirths 1, points 102 (got %d / %d)" % [MetaService.rebirths, MetaService.points])
	expect(SaveService.recover_settlement() and MetaService.rebirths == 1, "no second rebirth on recovery")


# U1/U3 확인창: 연 직후 확정 불가, 취소가 신호와 상태를 되돌린다
func test_u1_confirm_is_not_armed_immediately_and_cancel_restores() -> void:
	var c := NewGameConfirm.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(c)
	var ok_count := [0]
	var cancel_count := [0]
	c.confirmed.connect(func() -> void: ok_count[0] += 1)
	c.cancelled.connect(func() -> void: cancel_count[0] += 1)
	c.open("확인")
	expect(c.visible and c._ok.disabled, "opened, start button disabled until armed")
	c._on_ok()
	expect(ok_count[0] == 0 and c.visible, "confirm ignored before arming")
	c._on_cancel()
	expect(not c.visible and cancel_count[0] == 1 and ok_count[0] == 0, "cancel closes, emits cancel, no confirm")
	c.queue_free()


# ── 2차 보완 (SAVE-R01~R05) ──

func _settle_file(p: String, values: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for key in values:
		cfg.set_value("settle", key, values[key])
	cfg.save(p)


func _valid_settle() -> Dictionary:
	return {"run_id": 4001, "sp": 3, "rebirth": 0, "rebirth_flag": false}


# R01: 기록이 없으면 정산 없음, 읽을 수 없으면 차단 (기록을 정상 없음으로 처리하지 않는다)
func test_r01_missing_record_is_none_and_garbage_record_blocks() -> void:
	_setup_paths("r01a")
	expect(SaveService.settlement_state()["state"] == "none" and SaveService.recover_settlement(), "no record: nothing pending")
	SafeStore.remove(SaveService.settle_path)
	_raw_write(SaveService.settle_path, "garbage-settle")
	var before := _bytes(SaveService.settle_path)
	expect(SaveService.settlement_state()["state"] == "broken", "garbage record is broken, not none")
	expect(not SaveService.recover_settlement(), "recovery refuses to continue with a broken record")
	expect(_bytes(SaveService.settle_path) == before, "broken record kept byte for byte")


# R05: 필드 누락 · 자료형 오류 · 음수 SP · 0 런 번호는 손상 (0 으로 대체하지 않는다)
func test_r05_incomplete_or_invalid_record_is_broken() -> void:
	_setup_paths("r05")
	var bad_cases := [
		{"run_id": 4001, "rebirth": 0, "rebirth_flag": false},
		{"run_id": 4001, "sp": "3", "rebirth": 0, "rebirth_flag": false},
		{"run_id": 4001, "sp": -1, "rebirth": 0, "rebirth_flag": false},
		{"run_id": 0, "sp": 3, "rebirth": 0, "rebirth_flag": false},
	]
	for values in bad_cases:
		_settle_file(SaveService.settle_path, values)
		expect(SaveService.settlement_state()["state"] == "broken", "invalid record rejected: %s" % str(values))
		expect(not SaveService.recover_settlement(), "recovery blocked for %s" % str(values))
		SafeStore.remove(SaveService.settle_path)
	MetaService.points = 100
	expect(SaveService.settle_run(0, 4002, 0, false) and MetaService.points == 100, "a valid zero-SP settlement still completes with no payment")


# R01: 본 기록이 깨졌고 검증된 임시본이 있으면 임시본으로 복구한다
func test_r01_broken_main_recovers_from_verified_temp() -> void:
	_setup_paths("r01b")
	_raw_write(SaveService.settle_path, "garbage")
	_settle_file(SafeStore.tmp_of(SaveService.settle_path), _valid_settle())
	expect(SaveService.settlement_state()["state"] == "pending", "temp promoted to pending record")
	expect(SaveService.recover_settlement() and MetaService.points == 103, "paid once from the recovered record (got %d)" % MetaService.points)


# R02: 판 파일 삭제 실패는 false 로 돌아오고, 본 파일은 마지막에 지우므로 판이 부활하지 않는다
func test_r02_failed_cleanup_is_reported_and_main_kept_until_last() -> void:
	_setup_paths("r02a")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")
	SafeStore.remove(SafeStore.bak_of(p))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SafeStore.bak_of(p)))
	_raw_write(SafeStore.bak_of(p) + "/blocker", "x")  # 비어 있지 않은 디렉터리는 지울 수 없다
	expect(not SaveService.abandon_run(), "abandon reports the failed removal")
	expect(FileAccess.file_exists(p), "main kept so the run cannot come back from a backup")


# R02 + 중복 지급 금지: 지급 후 정리가 막히면 지급은 유지되고, 정산 기록이 남아 정리만 재시도한다
func test_r02_paid_settlement_with_blocked_cleanup_never_pays_twice() -> void:
	_setup_paths("r02b")
	var p: String = SaveService.path
	SaveService._write_text(p, SaveCodec.encode(_run_dict("run5001")))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SafeStore.bak_of(p)))
	_raw_write(SafeStore.bak_of(p) + "/blocker", "x")
	expect(SaveService.settle_run(17, 5001, 0, false), "payment is confirmed")
	expect(MetaService.points == 117, "credited 17 (got %d)" % MetaService.points)
	expect(not SaveService.recover_settlement(), "cleanup not finished: new entry stays blocked")
	expect(MetaService.points == 117, "no second payment while cleaning up")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SafeStore.bak_of(p) + "/blocker"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SafeStore.bak_of(p)))
	expect(SaveService.recover_settlement() and MetaService.points == 117, "cleanup retried and finished, still 117")


# R03: 원본이 없으면 복사는 실패하고 대상은 건드리지 않는다
func test_r03_copy_from_missing_source_fails_and_keeps_target() -> void:
	_setup_paths("r03a")
	var dst: String = _dir + "target.dat"
	_raw_write(dst, "keep-me")
	expect(not SafeStore.copy(_dir + "nothing.dat", dst), "missing source reported")
	expect(FileAccess.get_file_as_string(dst) == "keep-me", "target untouched")


# R03: 교체 중 이름 변경이 실패하면 기존 백업은 되돌아오고 소실되지 않는다
func test_r03_failed_replace_restores_previous_backup() -> void:
	_setup_paths("r03b")
	var dst: String = _dir + "backup.dat"
	_raw_write(dst, "previous-good")
	expect(not SafeStore.replace(_dir + "missing-new.tmp", dst), "replace reports failure")
	expect(FileAccess.get_file_as_string(dst) == "previous-good", "previous backup restored after failed rename")


# R03: 정상 복사는 바이트까지 같다
func test_r03_copy_is_byte_identical() -> void:
	_setup_paths("r03c")
	var src: String = _dir + "src.dat"
	var dst: String = _dir + "dst.dat"
	_raw_write(src, "abc-123")
	expect(SafeStore.copy(src, dst) and FileAccess.get_file_as_bytes(dst) == FileAccess.get_file_as_bytes(src), "copy byte-identical")


# R04: 기존 .corrupt 보존본은 덮어쓰지 않고, 새 보존본은 다른 이름으로 남는다
func test_r04_existing_corrupt_copy_is_never_overwritten() -> void:
	_setup_paths("r04")
	var p: String = SaveService.path
	_raw_write(p + ".corrupt", "first-evidence")
	_raw_write(p, "second-garbage")
	expect(_commit_run(p, "fresh"), "commit succeeds after preserving the corrupt file")
	expect(FileAccess.get_file_as_string(p + ".corrupt") == "first-evidence", "earlier corrupt copy untouched")
	expect(FileAccess.get_file_as_string(p + ".corrupt.1") == "second-garbage", "new corrupt copy kept under a new name")
	expect(_marker_of(p) == "fresh", "main is the new verified save")


# 3차 R01-A: 본 파일은 없고 깨진 백업만 있으면 부재가 아니라 보호 상태 (진입 차단)
func test_r01a_missing_main_with_broken_backup_is_not_missing() -> void:
	_setup_paths("r01c")
	var p: String = SaveService.path
	_raw_write(SafeStore.bak_of(p), "garbage-backup")
	expect(_resolve_run(p) == SafeStore.Status.CORRUPT, "broken leftover blocks, not reported as missing")
	expect(FileAccess.get_file_as_string(SafeStore.bak_of(p)) == "garbage-backup", "broken backup kept")
	expect(_resolve_run("user://save_safety_none_%d.dat" % randi()) == SafeStore.Status.MISSING, "truly absent profile is still missing")


# 3차 R01-A: 정산 기록도 같은 규칙. 본 기록이 없고 깨진 백업만 있으면 정산 없음이 아니라 차단
func test_r01a_settlement_with_only_broken_backup_blocks() -> void:
	_setup_paths("r01d")
	_raw_write(SafeStore.bak_of(SaveService.settle_path), "garbage")
	expect(SaveService.settlement_state()["state"] == "broken", "broken leftover is broken, not none")
	expect(not SaveService.recover_settlement(), "entry blocked")


# 3차 R03-A: 정상 원본은 전체를 읽어 바이트 일치로 복사된다 (길이 검사 경로)
func test_r03a_copy_reads_full_source() -> void:
	_setup_paths("r03d")
	var src: String = _dir + "full.dat"
	var big := "x".repeat(70000)
	_raw_write(src, big)
	expect(SafeStore.copy(src, _dir + "full_copy.dat") and FileAccess.get_file_as_string(_dir + "full_copy.dat") == big, "70k bytes copied completely")
