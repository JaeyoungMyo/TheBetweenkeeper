# 멀티 엔딩 5-4-R1: 독립 QA 결함 회귀 (END-QA-03 · END-QA-04). 순수 계산 · 격리된 값만 사용
extends TestBase


func _plan(over: Dictionary = {}) -> Dictionary:
	var p := {"run_id": 7, "sp": 100, "rebirth": 0, "endings": ["T00"], "fragments": ["F01"], "candidates": []}
	for k in over:
		p[k] = over[k]
	return p


func test_plan_rejects_rebirth_and_bad_fragments() -> void:
	# END-QA-03: 환생 포인트 · 알 수 없는 조각 · 중복 조각이 든 계획은 지급하지 않는다
	expect(TrueEnding.plan_valid(_plan(), 7, 100, []), "clean plan is valid")
	expect(not TrueEnding.plan_valid(_plan({"rebirth": 700}), 7, 100, []), "rebirth in true plan -> invalid")
	expect(not TrueEnding.plan_valid(_plan({"fragments": ["F99"]}), 7, 100, []), "unknown fragment -> invalid")
	expect(not TrueEnding.plan_valid(_plan({"fragments": ["F01", "F01"]}), 7, 100, []), "duplicate fragment -> invalid")
	expect(not TrueEnding.plan_valid(_plan({"endings": ["T00", "N00"]}), 7, 100, []), "extra ending -> invalid")
	expect(not TrueEnding.plan_valid(_plan(), 0, 100, []), "run id 0 -> invalid")
	expect(not TrueEnding.plan_valid(_plan({"sp": -5}), 7, -5, []), "negative sp -> invalid")


func test_success_needs_run_grant_record_not_codex_alone() -> void:
	# END-QA-04: 도감에 T00 이 있어도 이 판의 지급 기록 (banked_runs) 이 없으면 정산 성공이 아니다
	var keep_runs: Array = MetaService.banked_runs.duplicate()
	var keep_codex: Array = MetaService.codex_endings.duplicate()
	var keep_id := EconomyManager.run_id
	var keep_plan: Dictionary = EconomyManager.true_plan
	EconomyManager.run_id = 987654
	EconomyManager.true_plan = {}
	MetaService.banked_runs = []
	MetaService.codex_endings = ["T00"]
	expect(not TrueEnding.settle_confirmed(), "codex T00 without this run's grant record -> not success")
	MetaService.banked_runs = [987654]
	expect(TrueEnding.settle_confirmed(), "this run's grant record with T00 -> success")
	MetaService.banked_runs = keep_runs
	MetaService.codex_endings = keep_codex
	EconomyManager.run_id = keep_id
	EconomyManager.true_plan = keep_plan
