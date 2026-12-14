# 멀티 엔딩 5-4-R1b: 저장 파일 수준 회귀 (END-QA-01 선반 보존, END-QA-05 다른 판 저장 보호).
# 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다. 실사용 save.dat · meta 는 건드리지 않는다.
extends TestBase

var _dir := ""


func _setup_paths(tag: String) -> void:
	_dir = "user://ending_recovery_5_4r1_%s_%d/" % [tag, randi()]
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


func _write_save(data: Dictionary) -> bool:
	return SafeStore.commit(SaveService.path,
		func(p: String) -> bool: return SaveService._write_text(p, SaveCodec.encode(data)),
		func(p: String) -> int: return SaveService._run_check(p, ""))


func _write_journal(run_id: int) -> void:
	var cfg := ConfigFile.new()
	var vals := {"run_id": run_id, "sp": 9, "rebirth": 0, "rebirth_flag": false, "jv": SaveService.JOURNAL_VERSION,
		"endings": "", "fragments": "", "cands": ""}
	for k in vals:
		cfg.set_value("settle", k, vals[k])
	cfg.save(SaveService.settle_path)


func test_end_qa_01_shelves_kept_when_provider_is_gone() -> void:
	# END-QA-01: 보관실을 벗어난 저장 (무효 제공자) 은 기존 선반 배치를 그대로 쓴다. 빈 배치로 덮어쓰지 않는다
	_setup_paths("shelves")
	var shelves := [{"facility_id": "shelf_a", "slot_count": 4, "slot_items": [{"uid": 11, "id": "ITEM_X"}]}]
	expect(_write_save(_run_data(456, shelves)), "seed the run save with a shelf layout")
	SaveService.shelves_provider = Callable()  # 보관실이 해제된 뒤의 무효 제공자
	var keep_id := EconomyManager.run_id
	EconomyManager.run_id = 456  # save_point 는 현재 판의 run_id 를 쓴다
	expect(SaveService.save_point("true_request"), "REQUEST save succeeds without a live shelf provider")
	EconomyManager.run_id = keep_id
	var after := SaveService._peek_dict()
	var want = JSON.parse_string(JSON.stringify(shelves))  # 숫자 자료형 (정수 · 실수) 만 맞춘 비교
	expect(JSON.stringify(after.get("shelves", [])) == JSON.stringify(want), "shelf layout and slot items kept, not replaced by []")
	expect(int(after.get("run_id", -1)) == 456, "same run identity after the save (run_id %s)" % str(after.get("run_id", "missing")))


func test_end_qa_05_foreign_journal_never_deletes_other_run_save() -> void:
	# END-QA-05: run 999 의 정산 기록이 있어도 현재 판 (run 456) 파일은 지우지 않는다
	_setup_paths("foreign")
	expect(_write_save(_run_data(456, [])), "seed run 456 save")
	MetaService.banked_runs = [999]  # 999 는 이미 지급된 판: 정리만 남은 기록
	_write_journal(999)
	SaveService.recover_settlement()
	expect(FileAccess.file_exists(SaveService.path), "run 456 save kept after cleaning run 999 journal")
	expect(int(SaveService._peek_dict().get("run_id", -1)) == 456, "run 456 save content unchanged")


func test_end_qa_05_legacy_save_without_run_id_is_kept() -> void:
	# END-QA-05 (정책): run_id 가 없어 동일 런을 확인할 수 없는 구형 저장은 정산 후에도 지우지 않는다
	_setup_paths("legacy")
	var d := _run_data(0, [])
	d.erase("run_id")
	expect(_write_save(d), "seed legacy save without run_id")
	expect(SaveService.settle_run(31, 777, 0, false), "settlement of run 777 completes")
	expect(FileAccess.file_exists(SaveService.path), "legacy save without run_id is not deleted")
