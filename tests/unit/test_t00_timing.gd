# END-01-05-05-IMPL-02: T00 승인 재생 시간. 컷당 총 시간 (페이드 인 + 유지 + 페이드 아웃) = 승인 초.
# 전반 CUT01~04 = 28초, 후반 CUT05~10 = 52초, 합 80초. 중간 플레이 시간은 별도.
extends TestBase

const APPROVED := [6.0, 7.0, 8.0, 7.0, 4.0, 6.0, 8.0, 9.0, 10.0, 15.0]


func _total(cuts: Array) -> float:
	var t := 0.0
	for c: Dictionary in cuts:
		t += float(c["fade"]) * 2.0 + float(c["hold"])
	return t


func test_each_t00_cut_matches_approved_seconds() -> void:
	var cuts := EndingPlayback.cuts_for("T00", false, false, "")  # 감상 카드 제외, 원화 10컷만
	expect(cuts.size() == 10, "T00 has ten cuts (found %d)" % cuts.size())
	for i in mini(cuts.size(), APPROVED.size()):
		var got := float(cuts[i]["fade"]) * 2.0 + float(cuts[i]["hold"])
		expect(absf(got - APPROVED[i]) < 0.001, "CUT%02d total %.2f == %.1f" % [i + 1, got, APPROVED[i]])


func test_t00_first_half_28_and_second_half_52() -> void:
	expect(absf(_total(EndingPlayback.cuts_for("T00", false, false, "a")) - 28.0) < 0.001, "first half is 28 seconds")
	expect(absf(_total(EndingPlayback.cuts_for("T00", false, false, "b")) - 52.0) < 0.001, "second half is 52 seconds")
