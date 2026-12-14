# 멀티 엔딩 5-4-R5 단계 4 QA-03: 원시 자료형 검사 (문자열 · bool · 소수 · 비유한 거부, JSON 정수 허용) 와 같은 판 저널 우선.
# 격리 경로만 쓴다. 실사용 저장 · 메타는 건드리지 않는다.
extends TestBase

const DIR := "user://raw_types_5_4r5/"


func _base_save() -> Dictionary:
	var d := SaveData.capture([], "dungeon_clear", true, 0)
	return d


func test_run_numbers_reject_strings_bools_decimals_and_non_finite() -> void:
	var base := _base_save()
	var cases := {
		"run_sp string": ["run_sp", "37"],
		"run_sp bool": ["run_sp", true],
		"run_sp decimal": ["run_sp", 37.5],
		"run_sp infinity": ["run_sp", INF],
		"run_id decimal": ["run_id", 731.9],
		"run_id string": ["run_id", "731"],
		"run_rebirth bool": ["run_rebirth", false],
	}
	for label in cases:
		var d := base.duplicate(true)
		d[cases[label][0]] = cases[label][1]
		expect(not SaveData.is_valid(d), "%s is rejected before coercion" % label)
	var ok := base.duplicate(true)
	ok["run_sp"] = 37.0  # JSON 정수 (실수형으로 읽힌 정수) 는 허용
	ok["run_id"] = 731.0
	expect(SaveData.is_valid(ok), "whole JSON numbers are accepted")


func test_direct_settlement_uses_same_run_journal_and_refuses_mismatch() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var keep_settle := SaveService.settle_path
	var keep_meta := MetaService.path
	var keep_points := MetaService.points
	var keep_banked: Array = MetaService.banked_runs.duplicate()
	var keep_run_id := EconomyManager.run_id
	var keep_sp := EconomyManager.run_sp
	var keep_plan: Dictionary = EconomyManager.true_plan.duplicate(true)
	var keep_codex: Array = MetaService.codex_endings.duplicate()
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta_fail.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "settlement.cfg"))
	MetaService.points = 0
	MetaService.banked_runs = []
	MetaService.codex_endings = []
	EconomyManager.run_id = 9901
	EconomyManager.run_sp = 37
	# 같은 판 저널 (SP 9) 을 지급 실패로 남긴다: 메타 경로가 깨져 있어 판 기록만 남는다
	MetaService.path = DIR + "missing_dir/meta.cfg"
	SaveService.settle_run(9, 9901, 0, false, {"endings": [], "fragments": [], "candidates": []})
	expect(not SaveService.settlement_pending().is_empty(), "journal left pending for the run")
	# 계획은 SP 37 로 정상이다. 그래도 같은 판 저널 (SP 9) 과 어긋나면 지급하지 않는다
	MetaService.path = DIR + "meta_ok.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "meta_ok.cfg"))
	EconomyManager.true_plan = {"run_id": 9901, "sp": 37, "rebirth": 0, "endings": [TrueEnding.TARGET], "fragments": [], "candidates": []}
	expect(not TrueEnding.settle_confirmed(), "mismatched same-run journal (SP 9 vs run 37) refuses payment")
	expect(MetaService.points == 0 and MetaService.banked_runs.is_empty(), "no payment on mismatch")
	expect(not SaveService.settlement_pending().is_empty(), "mismatched journal is preserved, not overwritten")
	SaveService.settle_path = keep_settle
	MetaService.path = keep_meta
	MetaService.points = keep_points
	MetaService.banked_runs = keep_banked
	MetaService.codex_endings = keep_codex
	EconomyManager.run_id = keep_run_id
	EconomyManager.run_sp = keep_sp
	EconomyManager.true_plan = keep_plan
