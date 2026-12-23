# 멀티 엔딩 2단계: 정산 연결 (END-TEST). 정산 · 메타 · 저장 파일은 임시 경로로 격리하고 테스트 뒤 되돌린다
extends TestBase

const DIR := "user://ending_settle_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var m := MetaService
	_saved = {"path": m.path, "settle": SaveService.settle_path, "save": SaveService.path,
		"points": m.points, "levels": m.levels.duplicate(true), "rebirths": m.rebirths, "sp_residual": m.sp_residual,
		"banked": m.banked_runs.duplicate(), "items": m.codex_items.duplicate(), "skills": m.codex_skills.duplicate(),
		"augments": m.codex_augments.duplicate(), "scrolls": m.codex_scrolls.duplicate(),
		"endings": m.codex_endings.duplicate(), "frags": m.ending_fragments.duplicate(), "unreadable": m.unreadable,
		"ending": EconomyManager.ending}
	m.path = DIR + "meta.cfg"
	SaveService.settle_path = DIR + "settlement.cfg"
	SaveService.path = DIR + "save.dat"
	for f in ["meta.cfg", "settlement.cfg", "save.dat"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	m.points = 0
	m.levels = {}
	m.rebirths = 0
	m.sp_residual = 0
	m.banked_runs = []
	m.codex_items = []
	m.codex_skills = []
	m.codex_augments = []
	m.codex_scrolls = []
	m.codex_endings = []
	m.ending_fragments = []
	m.unreadable = false
	m.save_error = false


func _restore() -> void:
	var m := MetaService
	m.path = _saved["path"]
	SaveService.settle_path = _saved["settle"]
	SaveService.path = _saved["save"]
	m.points = _saved["points"]
	m.levels = _saved["levels"]
	m.rebirths = _saved["rebirths"]
	m.sp_residual = _saved["sp_residual"]
	m.banked_runs = _saved["banked"]
	m.codex_items = _saved["items"]
	m.codex_skills = _saved["skills"]
	m.codex_augments = _saved["augments"]
	m.codex_scrolls = _saved["scrolls"]
	m.codex_endings = _saved["endings"]
	m.ending_fragments = _saved["frags"]
	m.unreadable = _saved["unreadable"]
	m.save_error = false
	EconomyManager.ending = _saved["ending"]


func _payload(endings: Array, frags: Array, cands: Array = []) -> Dictionary:
	return {"endings": endings, "fragments": frags, "candidates": cands}


## 저널을 게임과 같은 방식 (ConfigFile.save) 으로 쓴다. values 는 키 → 값
func _write_journal(values: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settle", k, values[k])
	cfg.save(SaveService.settle_path)


func test_clear_grants_sp_and_ending_in_one_settlement() -> void:
	_snap()
	var ok := SaveService.settle_complete(30, 101, 0, false, _payload(["N00"], ["F01"]))
	expect(ok, "settlement succeeded")
	expect(MetaService.points == 30, "SP granted once")
	expect("N00" in MetaService.codex_endings, "N00 recorded")
	expect("F01" in MetaService.ending_fragments, "fragment recorded")
	expect(SaveService.settlement_state()["state"] == "none", "journal cleared after success")
	_restore()


func test_same_run_second_settlement_is_idempotent() -> void:
	_snap()
	SaveService.settle_complete(30, 102, 0, false, _payload(["N00"], ["F01"]))
	SaveService.settle_complete(30, 102, 0, false, _payload(["N00", "G00"], ["F01", "F02"]))
	expect(MetaService.points == 30, "SP not doubled")
	expect(MetaService.codex_endings.count("N00") == 1, "no duplicate ending")
	expect(MetaService.ending_fragments.count("F01") == 1 and not ("F02" in MetaService.ending_fragments), "no duplicate or unplanned fragment")
	_restore()


func test_no_sp_but_grants_still_banked() -> void:
	_snap()
	expect(SaveService.settle_complete(0, 103, 0, false, _payload(["G00"], [])), "game over with 0 SP still settles")
	expect("G00" in MetaService.codex_endings, "G00 granted without SP")
	_restore()


func test_fault_during_meta_write_keeps_journal_then_recovers_once() -> void:
	_snap()
	MetaService.unreadable = true  # 영구 파일 쓰기 실패를 흉내낸다
	expect(not SaveService.settle_run(25, 104, 0, false, _payload(["N00"], ["F01"])), "write failure reported, not success")
	expect(SaveService.settlement_state()["state"] == "pending", "journal kept as pending")
	expect(MetaService.points == 0 and MetaService.codex_endings.is_empty(), "nothing granted on failure")
	MetaService.unreadable = false
	expect(SaveService.recover_settlement(), "recovery succeeds")
	expect(MetaService.points == 25 and "N00" in MetaService.codex_endings, "recovered grants applied once")
	expect(SaveService.recover_settlement(), "second recovery is a no-op")
	expect(MetaService.points == 25, "no double SP after second recovery")
	_restore()


func test_interrupt_after_meta_saved_before_cleanup_recovers_without_double() -> void:
	_snap()
	# 지급은 끝났지만 정리 전에 끊긴 상황: 같은 판 지급을 먼저 반영하고 기록을 남긴다
	MetaService.bank(40, 105, 0, false, {"endings": ["N00"], "fragments": ["F03"]})
	_write_journal({"run_id": 105, "sp": 40, "rebirth": 0, "rebirth_flag": false, "jv": 2, "endings": "N00", "fragments": "F03", "cands": ""})
	expect(SaveService.recover_settlement(), "recovery finishes cleanup")
	expect(MetaService.points == 40, "SP not applied twice")
	expect(MetaService.ending_fragments.count("F03") == 1, "fragment not applied twice")
	_restore()


func test_v1_journal_without_version_is_supported() -> void:
	_snap()
	_write_journal({"run_id": 106, "sp": 12, "rebirth": 0, "rebirth_flag": false})
	expect(SaveService.settlement_state()["state"] == "pending", "v1 journal readable")
	expect(SaveService.recover_settlement(), "v1 journal recovered")
	expect(MetaService.points == 12, "v1 SP applied")
	expect(MetaService.codex_endings.is_empty(), "v1 has no ending grants")
	_restore()


func test_future_journal_is_preserved_and_blocks() -> void:
	_snap()
	_write_journal({"run_id": 107, "sp": 9, "rebirth": 0, "rebirth_flag": false, "jv": 3, "endings": "N00", "fragments": "", "cands": ""})
	var text := FileAccess.get_file_as_string(SaveService.settle_path)
	expect(SaveService.settlement_state()["state"] == "broken", "future version blocks")
	expect(not SaveService.recover_settlement(), "recovery refused")
	expect(not SaveService.settle_run(9, 108, 0, false, _payload([], [])), "new settlement refused while future journal stands")
	var back := FileAccess.get_file_as_string(SaveService.settle_path)
	expect(back == text, "future journal bytes unchanged")
	_restore()


func test_candidates_are_not_granted_automatically() -> void:
	_snap()
	SaveService.settle_complete(5, 109, 0, false, _payload(["N00"], [], ["H01", "H03"]))
	expect(not ("H01" in MetaService.codex_endings) and not ("H03" in MetaService.codex_endings), "candidates not granted")
	_restore()


func test_selection_rejects_ineligible_and_early_true_ending() -> void:
	var ev := {"auto_grant": [], "candidates": ["H01"], "fragments_new": []}
	var bad := EndingRules.plan(ev, "T00", [], [])
	expect(not bool(bad["ok"]) and bad["endings"].is_empty(), "T00 not in candidates is rejected")
	var unknown := EndingRules.plan(ev, "H05", [], [])
	expect(not bool(unknown["ok"]), "H05 not offered is rejected")
	var good := EndingRules.plan(ev, "H01", [], [])
	expect(bool(good["ok"]) and good["endings"] == ["H01"], "eligible selection granted")
	var twice := EndingRules.plan(ev, "H01", ["H01"], [])
	expect(twice["endings"].is_empty(), "already owned not granted again")


func test_settle_payload_excludes_abandon_rebirth_debug() -> void:
	var stats := {"intake": 10, "sold": 10}
	var none := EndingRules.settle_payload("", false, stats, EndingStats.new().to_dict(), ["N00"], [])
	expect(none["endings"].is_empty(), "rebirth/abandon (no outcome) grants nothing")
	var abandon := EndingRules.settle_payload("abandon", false, stats, EndingStats.new().to_dict(), [], [])
	expect(abandon["endings"].is_empty() and abandon["fragments"].is_empty(), "abandon grants nothing")
	var dbg := EndingRules.settle_payload("clear", true, stats, EndingStats.new().to_dict(), [], [])
	expect(dbg["endings"].is_empty(), "debug grants nothing")
	var real := EndingRules.settle_payload("clear", false, stats, EndingStats.new().to_dict(), [], [])
	expect(real["endings"] == ["N00"], "real clear grants N00")


func test_gameover_keeps_eligible_fragments_and_grants_g00() -> void:
	var s := EndingStats.new()
	s.record_perfect(2, 0, 0, 0)
	var p := EndingRules.settle_payload("gameover", false, {}, s.to_dict(), ["N00"], [])
	expect(p["endings"] == ["G00"], "game over -> G00 only")
	expect(p["fragments"] == ["F01"], "eligible fragment kept on game over")


func test_skill_reset_keeps_endings_and_fragments() -> void:
	_snap()
	MetaService.points = 100
	MetaService.codex_endings = ["N00"]
	MetaService.ending_fragments = ["F02"]
	MetaService.reset_skills(20)
	expect(MetaService.codex_endings == ["N00"] and MetaService.ending_fragments == ["F02"], "reset_skills keeps ending data")
	_restore()


func test_old_meta_without_ending_keys_loads_empty() -> void:
	_snap()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "points", 7)
	cfg.set_value("meta", "rebirths", 0)
	cfg.set_value("meta", "sp_residual", 0)
	cfg.set_value("meta", "levels", {})
	cfg.set_value("meta", "banked_runs", [])
	cfg.set_value("meta", "codex_items", ["traveler_bread"])
	cfg.set_value("meta", "codex_skills", [])
	cfg.set_value("meta", "codex_augments", [])
	cfg.set_value("meta", "codex_scrolls", [])
	cfg.save(MetaService.path)
	MetaService.load_meta()
	expect(MetaService.points == 7 and MetaService.codex_items == ["traveler_bread"], "old SP and codex kept")
	expect(MetaService.codex_endings.is_empty() and MetaService.ending_fragments.is_empty(), "missing keys -> empty arrays")
	_restore()


func test_meta_roundtrip_keeps_other_records() -> void:
	_snap()
	MetaService.record_item("traveler_bread")
	MetaService.bank(15, 110, 0, false, {"endings": ["N00"], "fragments": ["F01"]})
	MetaService.codex_endings = []
	MetaService.ending_fragments = []
	MetaService.load_meta()
	expect(MetaService.points == 15, "SP kept after reload")
	expect(MetaService.codex_items == ["traveler_bread"], "item codex kept")
	expect(MetaService.codex_endings == ["N00"] and MetaService.ending_fragments == ["F01"], "endings kept after reload")
	_restore()


func test_real_default_mode_can_collect_four_families() -> void:
	_snap()
	EconomyManager.reset_run(true)  # 실제 새 게임 (game_room -> start_run) 과 같은 V2.2 모드
	expect(EconomyManager.v22_mode, "real new game runs V2.2 augment mode")
	var picked := {}
	for c in AugmentV22Round.cards():
		var fam := String(c.get("family", ""))
		if fam == "" or fam in picked:
			continue
		picked[fam] = String(c["id"])
		if picked.size() == 4:
			break
	for fam in picked:
		EconomyManager.choose_augment(picked[fam], ItemManager, null, false)
	expect(EconomyManager.ending.families.size() == 4, "four families collected in real mode (F04 possible)")
	EconomyManager.reset_run()
	_restore()


func test_portal_items_count_for_perfect_and_tail() -> void:
	expect(not EndingStats.is_perfect(0, 0, 0, 1), "retrievable portal item blocks perfect")
	expect(EndingStats.is_perfect(0, 0, 0, 0), "all zero is perfect")
	var s := EndingStats.new()
	s.record_final_tail(4, 3, 2, 2)
	expect(not EndingRules.fragment_met("F05", {}, s.to_dict(), false), "portal included: 11 > 10 fails")
	s.record_final_tail(4, 3, 2, 1)
	expect(EndingRules.fragment_met("F05", {}, s.to_dict(), false), "portal included: 10 passes")
