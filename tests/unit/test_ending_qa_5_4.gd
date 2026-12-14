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


func test_postgame_resume_and_blocking_phases() -> void:
	# END-QA-06: 정산 후 후반부 대기는 이어하기 대상 (정산 없음), 정산 전 단계만 일반 정산을 막는다
	expect(TrueEnding.resume_kind(TrueEnding.POINT_POST) == "post", "post save resumes into part b")
	expect(TrueEnding.resume_kind(TrueEnding.POINT_DONE) == "done", "done save stays complete")
	expect(TrueEnding.is_pending(TrueEnding.POST), "postgame wait is still a pending true run")
	expect(not TrueEnding.blocks_general(TrueEnding.POST), "postgame wait does not block new run")
	expect(TrueEnding.blocks_general(TrueEnding.CONFIRMED), "confirmed blocks general settlement")


func test_eligibility_is_pinned_at_run_start() -> void:
	# END-QA-07: 런 시작 때 고정한 자격만 쓴다. 고정 없음 (구버전 저장) 이나 이미 T00 보유는 진엔딩으로 가지 않는다
	var all_h := ["N00", "H01", "H02", "H03", "H04", "H05"]
	expect(TrueEnding.route_pinned(true, all_h, "clear", false, true) == "INTRO", "pinned eligible -> intro")
	expect(TrueEnding.route_pinned(false, all_h, "clear", false, true) == "NORMAL", "not pinned (old save) -> normal")
	expect(TrueEnding.route_pinned(true, all_h + ["T00"], "clear", false, true) == "NORMAL", "already T00 -> normal")
	expect(TrueEnding.route_pinned(true, all_h, "gameover", false, true) == "NORMAL", "game over -> normal")
	expect(TrueEnding.pin_at_run_start(all_h, false), "pin eligible at run start")
	expect(not TrueEnding.pin_at_run_start(all_h, true), "debug never pinned")
	expect(not TrueEnding.pin_at_run_start(all_h.slice(0, 5), false), "missing H at start -> not pinned")
