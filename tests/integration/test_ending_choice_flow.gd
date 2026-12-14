# 멀티 엔딩 3단계: 선택 대기 저장 · 확정 정산 (END-TEST-19~21). 정산 · 메타 · 저장 파일은 임시 경로로 격리하고 테스트 뒤 되돌린다
extends TestBase

const DIR := "user://ending_choice_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var m := MetaService
	_saved = {"path": m.path, "settle": SaveService.settle_path, "save": SaveService.path,
		"points": m.points, "levels": m.levels.duplicate(true), "rebirths": m.rebirths, "sp_residual": m.sp_residual,
		"banked": m.banked_runs.duplicate(), "endings": m.codex_endings.duplicate(), "frags": m.ending_fragments.duplicate(),
		"unreadable": m.unreadable, "choice": EconomyManager.ending_choice.duplicate(true), "final": EconomyManager.final_ending}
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
	m.codex_endings = ["N00"]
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
	m.codex_endings = _saved["endings"]
	m.ending_fragments = _saved["frags"]
	m.unreadable = _saved["unreadable"]
	m.save_error = false
	EconomyManager.ending_choice = _saved["choice"]
	EconomyManager.final_ending = _saved["final"]


func test_pending_choice_survives_save_roundtrip() -> void:
	# END-TEST-19: 선택 대기 상태는 판 저장에 들어가고 복구 때 같은 후보 · 같은 확정 상태로 돌아온다
	_snap()
	var ev := {"auto_grant": [], "candidates": ["H01", "H02"], "fragments_new": [], "primary": "H01", "reason": "", "t00_branch": false}
	EconomyManager.ending_choice = {"ev": ev, "sel": ""}
	var d := SaveData.capture([], "ending_choice", true, 0)
	EconomyManager.ending_choice = {}
	SaveData.restore(d)
	expect(EconomyManager.ending_choice.get("sel", "x") == "", "pending without selection restored")
	expect(EconomyManager.ending_choice["ev"]["candidates"] == ["H01", "H02"], "same candidates restored")
	# 확정 뒤 저장 (sel 기록) 도 같은 방식으로 남는다
	EconomyManager.ending_choice["sel"] = "H02"
	var d2 := SaveData.capture([], "ending_choice", true, 0)
	EconomyManager.ending_choice = {}
	SaveData.restore(d2)
	expect(EconomyManager.ending_choice.get("sel", "") == "H02", "confirmed selection restored")
	_restore()


func test_no_pending_choice_leaves_no_state() -> void:
	# END-TEST-19b: 대기가 없는 판은 빈 상태로 복구된다 (구형 저장 포함)
	_snap()
	EconomyManager.ending_choice = {}
	var d := SaveData.capture([], "village_clear", true, 0)
	SaveData.restore(d)
	expect(EconomyManager.ending_choice.is_empty(), "no choice when none pending")
	var old := d.duplicate()
	old.erase("ending_choice")
	SaveData.restore(old)
	expect(EconomyManager.ending_choice.is_empty(), "old save without key loads empty")
	_restore()


func test_confirmed_choice_settles_once_and_retry_is_idempotent() -> void:
	# END-TEST-20: 확정한 1개만 지급, 같은 판을 다시 정산해도 중복 지급 없음
	_snap()
	var plan := EndingRules.plan({"auto_grant": [], "candidates": ["H01", "H02"], "fragments_new": []}, "H02", ["N00"], [])
	expect(bool(plan["ok"]), "selected H02 accepted")
	expect(SaveService.settle_complete(0, 9101, 0, false, plan), "first settlement saved")
	expect(SaveService.settle_complete(0, 9101, 0, false, plan), "retry with same run id reports done")
	expect("H02" in MetaService.codex_endings and not ("H01" in MetaService.codex_endings), "only the chosen one granted")
	expect(MetaService.codex_endings.count("H02") == 1, "no duplicate grant on retry")
	_restore()


func test_invalid_or_duplicate_selection_never_changes_meta() -> void:
	# END-TEST-21: 후보 외 확정은 거절되어 메타가 바뀌지 않는다
	_snap()
	var bad := EndingRules.plan({"auto_grant": [], "candidates": ["H01", "H02"], "fragments_new": []}, "H05", ["N00"], [])
	expect(not bool(bad["ok"]), "H05 not in candidates -> rejected")
	expect(MetaService.codex_endings == ["N00"], "meta unchanged after rejection")
	var owned := EndingRules.plan({"auto_grant": [], "candidates": ["H01"], "fragments_new": []}, "H01", ["N00", "H01"], [])
	expect(not ("H01" in owned["endings"]), "already owned never re-granted")
	_restore()
