# 멀티 엔딩 3단계: 히든 선택 규칙 · 도감 표시 데이터 (END-TEST-11~16). 순수 계산만 (저장 · 메타 변경 없음)
extends TestBase


func _ending(over: Dictionary = {}) -> Dictionary:
	var e := EndingStats.new().to_dict()
	for k in over:
		e[k] = over[k]
	return e


## H01 (매출 60%) · H02 (퀘스트 19/20 이상 + 95%) 를 모두 만족하는 통계 (N00 보유 판)
func _two_candidate_stats() -> Dictionary:
	return {"intake": 10, "sold": 7, "quest_success": 20, "quest_failed": 0, "quest_total": 20}


func _ev(owned: Array, frags: Array = [], stats := {}) -> Dictionary:
	var st := stats if not stats.is_empty() else _two_candidate_stats()
	return EndingRules.evaluate({"outcome": "clear", "debug": false, "run_stats": st, "ending": _ending(), "owned": owned, "fragments": frags})


func test_first_clear_is_auto_n00_without_choice() -> void:
	# END-TEST-11: 최초 클리어는 N00 자동 · 선택 없음 · 히든 동시 지급 없음
	var ev := _ev([])
	expect(ev["auto_grant"] == ["N00"], "N00 auto")
	expect(not EndingRules.needs_choice(ev), "no choice on first clear")
	var pl := EndingRules.plan(ev, EndingRules.auto_pick(ev), [], [])
	expect(pl["endings"] == ["N00"], "only N00 granted, no hidden")


func test_two_candidates_need_choice_and_only_selected_is_granted() -> void:
	# END-TEST-12: 후보 2개 이상 → 선택 필요. 고른 1개만 지급, 나머지는 이월 없음
	var ev := _ev(["N00"])
	var cands: Array = ev["candidates"]
	expect(cands.size() >= 2 and EndingRules.needs_choice(ev), "two or more -> choice")
	expect(EndingRules.auto_pick(ev) == "", "no auto pick with two")
	var pl := EndingRules.plan(ev, "H01", ["N00"], [])
	expect(bool(pl["ok"]) and pl["endings"] == ["H01"], "only H01 granted")
	expect(not ("H02" in pl["endings"]), "unselected candidate not granted")


func test_unselected_candidate_not_granted_by_settle_payload() -> void:
	# END-TEST-13: 선택 없이 정산하면 히든은 지급되지 않는다
	var st := _two_candidate_stats()
	var pl := EndingRules.settle_payload("clear", false, st, _ending(), ["N00"], [], "")
	expect(pl["endings"].is_empty(), "no hidden without selection when choice needed")


func test_single_candidate_auto_confirms() -> void:
	# END-TEST-14: 후보가 정확히 1개면 선택 없이 자동 확정
	var st := {"intake": 10, "sold": 7, "quest_success": 0, "quest_failed": 0}
	var ev := _ev(["N00"], [], st)
	expect(ev["candidates"].size() == 1 and EndingRules.auto_pick(ev) == ev["candidates"][0], "single auto pick")
	var pl := EndingRules.settle_payload("clear", false, st, _ending(), ["N00"], [])
	expect(pl["endings"] == [str(ev["candidates"][0])], "single candidate granted automatically")


func test_selection_rejects_non_candidate_and_owned() -> void:
	# END-TEST-15: 후보 외 · 이미 보유 ID 는 거절, 지급 없음
	var ev := _ev(["N00"])
	var bad := EndingRules.plan(ev, "H05", ["N00"], [])
	expect(not bool(bad["ok"]) and bad["endings"].is_empty(), "H05 not a candidate -> rejected")
	var owned_ev := _ev(["N00", "H01"])
	var again := EndingRules.plan(owned_ev, "H01", ["N00", "H01"], [])
	expect(not bool(again["ok"]) or again["endings"].is_empty(), "already owned H01 never granted again")
	expect(not ("H01" in again["endings"]), "H01 not duplicated")


func test_final_id_follows_choice() -> void:
	# END-TEST-16: 엔딩 진입 ID 는 확정한 선택을 따른다. 자동 지급은 자동 ID
	var ev := _ev(["N00"])
	expect(EndingRules.final_id(ev, "H02") == "H02", "chosen id passed on")
	var first := _ev([])
	expect(EndingRules.final_id(first, "") == "N00", "first clear -> N00")
	var over := EndingRules.evaluate({"outcome": "gameover", "run_stats": {}, "ending": _ending(), "owned": [], "fragments": []})
	expect(EndingRules.final_id(over, "") == "G00", "game over -> G00")


func test_t00_never_a_choice_option() -> void:
	# END-TEST-11b: T00 은 선택지가 아니다 (분기점 표시만)
	var ev := _ev(["N00", "H01", "H02", "H03", "H04", "H05"], [], _two_candidate_stats())
	expect(not ("T00" in ev["candidates"]), "T00 not offered")
	expect(bool(ev["t00_branch"]), "branch flag set for later stage")
