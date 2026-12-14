# 멀티 엔딩 5-4-R3: 저장 · 정산 복구 회귀 (QA-01 빈 배치, QA-03 정수 검증, QA-05 후보별 판별 · 대기 저널 보호, QA-06 CONFIRMED 보존).
# 모든 파일은 테스트마다 만든 격리 폴더 아래에만 쓴다. 실사용 save.dat · meta 는 건드리지 않는다.
extends TestBase

var _dir := ""


func _setup_paths(tag: String) -> void:
	_dir = "user://ending_recovery_5_4r3_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	SaveService.path = _dir + "save.dat"
	SaveService.settle_path = _dir + "settlement.cfg"
	MetaService.path = _dir + "meta.cfg"
	MetaService.points = 100
	MetaService.rebirths = 0
	MetaService.sp_residual = 0
	MetaService.banked_runs = []
	MetaService.codex_endings = []
	MetaService.ending_fragments = []
	MetaService.unreadable = false
	MetaService.save_error = false


func _run_data(run_id: int, shelves: Array) -> Dictionary:
	var d := SaveData.capture(shelves, "dungeon_clear", true, 0)
	d["run_id"] = run_id
	d["run_sp"] = 31
	return d


func _write_at(p: String, data: Dictionary) -> bool:
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, SaveCodec.encode(data)),
		func(q: String) -> int: return SaveService._run_check(q, ""))


func _write_journal(run_id: int) -> void:
	var cfg := ConfigFile.new()
	var vals := {"run_id": run_id, "sp": 9, "rebirth": 0, "rebirth_flag": false, "jv": SaveService.JOURNAL_VERSION,
		"endings": "", "fragments": "", "cands": ""}
	for k in vals:
		cfg.set_value("settle", k, vals[k])
	cfg.save(SaveService.settle_path)


func _no_shelves() -> Array:
	return []


func test_qa01_valid_empty_provider_is_recorded_as_empty() -> void:
	# QA-01: 살아 있는 제공자가 유효한 빈 배열을 주면 이전 선반을 되살리지 않고 빈 배열을 기록한다
	_setup_paths("empty")
	var keep_id := EconomyManager.run_id
	EconomyManager.run_id = 456
	expect(_write_at(SaveService.path, _run_data(456, [{"facility_id": "shelf_a", "slot_count": 4, "slot_items": []}])), "seed a run with one shelf")
	SaveService.shelves_provider = Callable(self, "_no_shelves")
	expect(SaveService.save_point("true_request"), "save with a valid empty provider")
	expect(SaveService._peek_dict().get("shelves", []) is Array and SaveService._peek_dict().get("shelves", []).is_empty(), "valid empty layout recorded as []")
	SaveService.shelves_provider = Callable()
	EconomyManager.run_id = keep_id


func test_qa03_integer_checks_reject_fractions_and_negative_ids() -> void:
	# QA-03: 정수형 · 양수 run_id · 음이 아닌 SP 를 강제 변환 전에 검사한다. 정상 정수값 (JSON 왕복) 은 허용
	var good := {"run_id": 456.0, "sp": 31.0, "rebirth": 0.0, "endings": ["T00"], "fragments": ["F02", "F05"], "candidates": []}
	expect(TrueEnding.plan_valid(good, 456, 31, []), "integral JSON-roundtrip values are accepted")
	var frac := good.duplicate(); frac["sp"] = 31.9
	expect(not TrueEnding.plan_valid(frac, 456, 31, []), "fractional SP rejected even when it rounds to the run SP")
	var neg := good.duplicate(); neg["run_id"] = -456.0
	expect(not TrueEnding.plan_valid(neg, -456, 31, []), "negative run id rejected on both sides")
	var text := good.duplicate(); text["sp"] = "31"
	expect(not TrueEnding.plan_valid(text, 456, 31, []), "string SP rejected")
	expect(TrueEnding.sanitize_plan({"run_id": 456.5, "sp": 31, "rebirth": 0, "endings": [], "fragments": [], "candidates": []}).is_empty(), "sanitize rejects fractional run id")


func test_qa05_backup_only_run_is_kept_when_other_run_settles() -> void:
	# QA-05: 456 정상 백업만 남은 상태에서 999 정산이 끝나도 456 백업을 지우지 않는다
	_setup_paths("bak_only")
	expect(_write_at(SafeStore.bak_of(SaveService.path), _run_data(456, [])), "456 is only in the backup")
	MetaService.banked_runs = [999]
	_write_journal(999)
	SaveService.recover_settlement()
	expect(SafeStore.exists(SafeStore.bak_of(SaveService.path)), "456 backup kept")


func test_qa05_pending_journal_of_other_run_blocks_new_payment() -> void:
	# QA-05: 미지급 저널 999 가 있으면 456 의 새 정산을 막고 999 저널을 보존한다 (지급 없음)
	_setup_paths("journal_block")
	_write_journal(999)
	expect(not SaveService.settle_run(31, 456, 0, false), "new payment for run 456 refused while run 999 is pending")
	expect(MetaService.points == 100, "no payment (points %d)" % MetaService.points)
	expect(int(SaveService.settlement_pending().get("run_id", -1)) == 999, "run 999 journal kept")


func test_qa06_confirmed_save_survives_settlement_cleanup() -> void:
	# QA-06: 지급 후 POST 가 저장되기 전 정리 (복구 포함) 는 CONFIRMED 저장 (후반부 재개 근거) 을 지우지 않는다
	_setup_paths("confirmed_kept")
	var d := _run_data(456, [])
	d["true_ending"] = TrueEnding.CONFIRMED
	expect(_write_at(SaveService.path, d), "seed a CONFIRMED save for run 456")
	_write_journal(456)
	MetaService.banked_runs = [456]
	expect(SaveService.recover_settlement(), "recovery completes the payment-cleanup step")
	expect(FileAccess.file_exists(SaveService.path), "CONFIRMED save kept for postgame resume")
	expect(str(SaveService._peek_dict().get("true_ending", "")) == TrueEnding.CONFIRMED, "still CONFIRMED")
