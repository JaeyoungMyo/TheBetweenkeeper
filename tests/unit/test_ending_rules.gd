# 멀티 엔딩 1단계: 엔딩 판정 규칙 (END-TEST). 수치는 data/endings/endings.json 기준
extends TestBase


func _ending(over: Dictionary = {}) -> Dictionary:
	var e := EndingStats.new().to_dict()
	for k in over:
		e[k] = over[k]
	return e


func _eval(outcome: String, stats: Dictionary, ending: Dictionary, owned: Array = [], frags: Array = [], debug := false) -> Dictionary:
	return EndingRules.evaluate({"outcome": outcome, "debug": debug, "run_stats": stats, "ending": ending, "owned": owned, "fragments": frags})


func test_gameover_gives_g00_only() -> void:
	var r := _eval("gameover", {"intake": 10, "sold": 10}, _ending(), [])
	expect(r["auto_grant"] == ["G00"] and r["primary"] == "G00", "game over -> G00")


func test_first_clear_grants_n00_even_if_hidden_met() -> void:
	var r := _eval("clear", {"intake": 10, "sold": 10}, _ending(), [])
	expect(r["auto_grant"] == ["N00"], "first clear grants N00 automatically")
	expect(r["primary"] == "N00", "N00 is primary on first clear")
	expect(r["candidates"].is_empty(), "first clear: no hidden candidate (N00 auto, no simultaneous grant)")


func test_repeat_clear_without_conditions_defaults_to_n00() -> void:
	var r := _eval("clear", {"intake": 0}, _ending(), ["N00"])
	expect(r["auto_grant"].is_empty() and r["primary"] == "N00", "already owned: default primary N00, no grant")


func test_debug_and_abandon_grant_nothing() -> void:
	var d := _eval("clear", {"intake": 10, "sold": 10}, _ending(), [], [], true)
	expect(d["auto_grant"].is_empty() and d["candidates"].is_empty() and d["reason"] == "debug", "debug grants nothing")
	var a := _eval("abandon", {"intake": 10, "sold": 10}, _ending(), [])
	expect(a["auto_grant"].is_empty() and a["reason"] == "abandon", "abandon grants nothing")


func test_h01_sell_ratio_boundary() -> void:
	var under := _eval("clear", {"intake": 100, "sold": 59}, _ending(), ["N00"])
	var same := _eval("clear", {"intake": 100, "sold": 60}, _ending(), ["N00"])
	var over := _eval("clear", {"intake": 100, "sold": 61}, _ending(), ["N00"])
	expect(not ("H01" in under["candidates"]), "59% no H01")
	expect("H01" in same["candidates"], "60% exact yes")
	expect("H01" in over["candidates"], "61% yes")


func test_h01_zero_intake_no_crash() -> void:
	var r := _eval("clear", {"intake": 0, "sold": 0}, _ending(), ["N00"])
	expect(not ("H01" in r["candidates"]), "intake 0 -> not met")


func test_h02_exact_95_boundary_and_min_total() -> void:
	# 19건 (min 20 미달) 전승
	var few := _eval("clear", {"quest_success": 19, "quest_failed": 0}, _ending(), ["N00"])
	expect(not ("H02" in few["candidates"]), "19 total not enough")
	# 20건 중 19 성공 = 95% 정확히
	var exact := _eval("clear", {"quest_success": 19, "quest_failed": 1}, _ending(), ["N00"])
	expect("H02" in exact["candidates"], "exact 95% passes")
	# 20건 중 18 성공 = 90%
	var low := _eval("clear", {"quest_success": 18, "quest_failed": 2}, _ending(), ["N00"])
	expect(not ("H02" in low["candidates"]), "90% fails")


func test_h03_perfect_count_and_dedupe() -> void:
	var s := EndingStats.new()
	for d in [1, 2, 3, 4, 5]:
		s.record_perfect(d, 0, 0, 0)
	s.record_perfect(5, 0, 0, 0)
	expect(not ("H03" in _eval("clear", {}, s.to_dict(), ["N00"])["candidates"]), "5 perfects (dedupe) not enough")
	s.record_perfect(6, 0, 0, 0)
	expect("H03" in _eval("clear", {}, s.to_dict(), ["N00"])["candidates"], "6 perfects met")


func test_h03_bag_or_temp_bypass_blocked() -> void:
	var s := EndingStats.new()
	for d in [1, 2, 3, 4, 5, 6]:
		s.record_perfect(d, 0, 0, 1)  # 임시 보관에 남은 상태는 완벽 정리가 아니다
	expect(s.perfect_count() == 0, "temp-held items never count")


func test_h04_ratio_boundary() -> void:
	var s := EndingStats.new()
	for i in 19:
		s.record_store(i, "auto")
	var under := _eval("clear", {"intake": 100}, s.to_dict(), ["N00"])
	expect(not ("H04" in under["candidates"]), "19% no")
	s.record_store(19, "auto")
	var same := _eval("clear", {"intake": 100}, s.to_dict(), ["N00"])
	expect("H04" in same["candidates"], "20% exact yes")


func test_h04_manual_first_not_counted_even_if_auto_later() -> void:
	var s := EndingStats.new()
	s.record_store(1, "manual")
	s.record_store(1, "auto")  # 다시 꺼내 자동 적재해도 첫 적재가 수동이면 제외
	expect(s.auto_first == 0, "manual first excluded")


func test_h05_requires_n00_and_five_fragments() -> void:
	var s := EndingStats.new()
	s.checkpoints = {"2": {}, }
	s.perfect_dungeons = [2]
	s.checkpoints["4"] = {"ok": 2, "ng": 2, "scroll": 0, "families": 0}
	s.checkpoints["6"] = {"ok": 0, "ng": 0, "scroll": 3, "families": 0}
	s.checkpoints["8"] = {"ok": 0, "ng": 0, "scroll": 0, "families": 4}
	s.final_tail = {"floor": 4, "bag": 3, "temp": 3}
	var all := _eval("clear", {}, s.to_dict(), ["N00"])
	expect(all["fragments_new"].size() == 5, "all five fragments in one run")
	expect("H05" in all["candidates"], "H05 met with 5 this run")
	var no_n00 := _eval("clear", {}, s.to_dict(), [])
	expect(no_n00["fragments_new"].is_empty(), "no fragments before N00")


func test_fragments_accumulate_across_runs_without_duplicates() -> void:
	var s := EndingStats.new()
	s.perfect_dungeons = [2]
	var r := _eval("clear", {}, s.to_dict(), ["N00"], ["F01", "F02"])
	expect(r["fragments_new"].is_empty() or not ("F01" in r["fragments_new"]), "already owned F01 not re-granted")
	expect(not ("F02" in r["fragments_new"]), "F02 owned")


func test_fragment_fail_thresholds() -> void:
	var ok := EndingStats.new()
	ok.checkpoints["4"] = {"ok": 2, "ng": 2, "scroll": 0, "families": 0}
	expect(EndingRules.fragment_met("F02", {}, ok.to_dict(), false), "2 success 2 fail passes")
	ok.checkpoints["4"] = {"ok": 1, "ng": 0, "scroll": 0, "families": 0}
	expect(not EndingRules.fragment_met("F02", {}, ok.to_dict(), false), "1 success fails")
	ok.checkpoints["4"] = {"ok": 5, "ng": 3, "scroll": 0, "families": 0}
	expect(not EndingRules.fragment_met("F02", {}, ok.to_dict(), false), "3 fails fails")


func test_t00_branch_flag_only_never_a_candidate() -> void:
	# 3단계: T00 은 분기점 표시만 남긴다. 후보 · 지급 모두 없다
	var all_h := ["N00", "H01", "H02", "H03", "H04", "H05"]
	var r := _eval("clear", {}, _ending(), all_h)
	expect(bool(r["t00_branch"]), "branch when N00 + H01-H05 owned at start")
	expect(not ("T00" in r["candidates"]) and not ("T00" in r["auto_grant"]), "T00 never candidate or granted")
	var four := _eval("clear", {}, _ending(), ["N00", "H01", "H02", "H03", "H04"])
	expect(not bool(four["t00_branch"]), "four hidden: no branch")
	var owned_t := _eval("clear", {}, _ending(), all_h + ["T00"])
	expect(not bool(owned_t["t00_branch"]), "T00 already owned: no branch")


func test_t00_not_same_run_as_last_hidden() -> void:
	# 마지막 히든 (H05) 은 이번 판에서 얻는 것이므로 T00 분기는 시작 시점 기준으로 없다
	var r := _eval("clear", {}, _ending(), ["N00", "H01", "H02", "H03", "H04"])
	expect(not bool(r["t00_branch"]), "H05 only earned this run -> no T00 branch this run")


func test_incomplete_stats_block_h03_h04_and_fragments() -> void:
	var s := EndingStats.new()
	for d in [1, 2, 3, 4, 5, 6]:
		s.record_perfect(d, 0, 0, 0)
	for i in 30:
		s.record_store(i, "auto")
	s.incomplete = true
	var r := _eval("clear", {"intake": 30}, s.to_dict(), ["N00"])
	expect(not ("H03" in r["candidates"]) and not ("H04" in r["candidates"]), "old save: no H03/H04")
	expect(r["fragments_new"].is_empty(), "old save: no fragments")


func test_zero_denominator_quest_no_crash() -> void:
	var r := _eval("clear", {"quest_success": 0, "quest_failed": 0}, _ending(), ["N00"])
	expect(not ("H02" in r["candidates"]), "no quests -> H02 not met")


func test_primary_order_when_new_hidden_and_first_clear() -> void:
	var s := EndingStats.new()
	s.perfect_dungeons = [1, 2, 3, 4, 5, 6]
	var r := _eval("clear", {"intake": 10, "sold": 10}, s.to_dict(), [])
	expect(r["primary"] == "N00", "first clear primary is N00 even with H03 met")
	expect(r["candidates"].is_empty(), "H03 met on first clear is not carried over or offered")
