# 멀티 엔딩 5단계: 진엔딩 자격 · 지급 게이트 (END-TEST-39~41). 순수 계산
extends TestBase

const ALL_H := ["N00", "H01", "H02", "H03", "H04", "H05"]


func test_eligibility_requires_start_state_and_clear() -> void:
	# END-TEST-39: N00 + H01~H05 보유, T00 미보유, 정상 클리어만 자격. G00 은 조건이 아니다
	expect(TrueEnding.eligible(ALL_H, "clear", false), "all hidden owned at start -> eligible")
	expect(not TrueEnding.eligible(ALL_H.slice(0, 5), "clear", false), "missing one hidden -> not eligible")
	expect(not TrueEnding.eligible(ALL_H + ["T00"], "clear", false), "T00 already owned -> not eligible (no forced replay)")
	expect(not TrueEnding.eligible(ALL_H, "gameover", false), "game over never eligible")
	expect(not TrueEnding.eligible(ALL_H, "clear", true), "debug never eligible")
	expect(not TrueEnding.eligible(["H01", "H02", "H03", "H04", "H05"], "clear", false), "no N00 -> not eligible")


func test_entry_switch_is_on_after_5_3d() -> void:
	# 5-3d: 실제 D10 클리어 → INTRO → REQUEST → 배달구 → 정산 → 후반부 흐름을 자동 통합 테스트 (test_true_ending_d10_flow)로 검증한 뒤 켠다
	expect(TrueEnding.ENTRY_ENABLED, "entry switch on after the real D10 chain is verified")


func test_grant_only_when_confirmed_and_never_twice() -> void:
	# END-TEST-40: T00 은 확정 상태 정산에서만 지급. 진행 중 · 대기 · 디버그 · 이미 보유는 지급 없음
	expect(TrueEnding.grant_for(TrueEnding.INTRO, ALL_H, false).is_empty(), "intro does not grant")
	expect(TrueEnding.grant_for(TrueEnding.REQUEST, ALL_H, false).is_empty(), "request does not grant")
	expect(TrueEnding.grant_for(TrueEnding.CONFIRMED, ALL_H, true).is_empty(), "debug never grants")
	expect(TrueEnding.grant_for(TrueEnding.CONFIRMED, ALL_H + ["T00"], false).is_empty(), "already owned no duplicate")
	expect(TrueEnding.grant_for(TrueEnding.CONFIRMED, ALL_H, false) == ["T00"], "confirmed grants T00 once")
	# 5-2 안전 점검: CONFIRMED 단계만으로는 자격 없이 지급하지 않는다 (N00 · H01~H05 모두 필요)
	expect(TrueEnding.grant_for(TrueEnding.CONFIRMED, ["H01", "H02", "H03", "H04", "H05"], false).is_empty(), "confirmed without N00 does not grant")
	expect(TrueEnding.grant_for(TrueEnding.CONFIRMED, ["N00", "H01", "H02", "H03", "H04"], false).is_empty(), "confirmed without H05 does not grant")
	expect(TrueEnding.grant_for(TrueEnding.CONFIRMED, [], false).is_empty(), "confirmed with nothing does not grant")


func test_t00_is_not_a_normal_hidden_candidate() -> void:
	# END-TEST-41: 일반 히든 후보와 자동 지급에 T00 이 들어가지 않는다
	var ev := EndingRules.evaluate({"outcome": "clear", "debug": false, "run_stats": {"intake": 10, "sold": 10, "quest_success": 20, "quest_failed": 0}, "ending": EndingStats.new().to_dict(), "owned": ALL_H, "fragments": []})
	expect(not ("T00" in ev["candidates"]) and not ("T00" in ev["auto_grant"]), "T00 never a normal candidate or auto grant")
	expect(bool(ev["t00_branch"]), "branch flag still reported for the true-ending check")
