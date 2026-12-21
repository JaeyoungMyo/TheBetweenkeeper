# 멀티 엔딩 4단계: 엔딩 재생 데이터 · 노출 규칙 (END-TEST-24~31). 순수 조회 (저장 · 메타 변경 없음)
extends TestBase

const CUT_2 := "res://assets/art/illustrations/ending/n00/cut_02_special.png"
const CUT_4 := "res://assets/art/illustrations/ending/n00/cut_04_special.png"


func test_playable_endings_have_four_cuts_and_t00_is_not_playable() -> void:
	# END-TEST-24: 8종 중 T00 을 뺀 7종은 4컷, T00 은 재생 비활성 (데이터만)
	for id in ["G00", "N00", "H01", "H02", "H03", "H04", "H05"]:
		expect(EndingPlayback.playable(id), "%s playable" % id)
		expect(EndingPlayback.cuts_for(id).size() == 4, "%s has four cuts" % id)
	expect(EndingPlayback.cuts_for("T00", false, true, "a").size() == 4, "T00 first part 4 cuts")
	expect(EndingPlayback.cuts_for("T00", false, true, "b").size() == 6, "T00 second part 6 cuts")


func test_g00_first_full_and_repeat_last_cut_only() -> void:
	# END-TEST-25: G00 최초 · 다시 보기는 전체 4컷, 반복 게임오버는 마지막 1컷
	expect(EndingPlayback.cuts_for("G00", false, true).size() == 4, "G00 full")
	expect(EndingPlayback.cuts_for("G00", false, false).size() == 1, "G00 repeat: last cut only")


func test_n00_normal_never_shows_revealing_art() -> void:
	# END-TEST-26: N00 일반판은 정체를 드러내는 기존 CUT02 · CUT04 를 쓰지 않는다
	for c: Dictionary in EndingPlayback.cuts_for("N00", false, true):
		expect(str(c["img"]) != CUT_2 and str(c["img"]) != CUT_4, "normal N00 does not use cut_2/cut_4")


func test_n00_special_requires_t00_owned() -> void:
	# END-TEST-27: 특별판 보기는 T00 보유 후에만 열린다
	var owned := ["N00"]
	expect(not EndingPlayback.can_view("N00", owned, true), "special refused without T00")
	expect(EndingPlayback.can_view("N00", owned + ["T00"], true), "special allowed with T00 (test data)")
	var sp := EndingPlayback.cuts_for("N00", true, true)
	expect(str(sp[1]["img"]) == CUT_2 and str(sp[3]["img"]) == CUT_4, "special uses the reference art")


func test_unowned_endings_cannot_be_viewed() -> void:
	# END-TEST-28: 미보유 엔딩 다시 보기 차단, T00 은 보유 데이터가 있어도 차단
	expect(not EndingPlayback.can_view("H03", ["N00"], false), "unowned H03 refused")
	expect(not EndingPlayback.can_view("T00", ["N00", "H01", "H02", "H03", "H04", "H05"], false), "T00 unowned refused")
	expect(EndingPlayback.can_view("T00", ["T00"], false) and not EndingPlayback.can_view("T00", ["T00"], true), "T00 owned: replay only, never special")
	expect(EndingPlayback.can_view("H03", ["N00", "H03"], false), "owned H03 viewable")


func test_hidden_endings_never_use_n00_cuts() -> void:
	# END-TEST-29: 히든 엔딩 재생에 N00 사직서 연출이 섞이지 않는다
	for id in ["H01", "H02", "H03", "H04", "H05"]:
		for c: Dictionary in EndingPlayback.cuts_for(id):
			expect(str(c["img"]) != CUT_2 and str(c["img"]) != CUT_4, "%s does not reuse N00 reveal art" % id)
		expect(str(EndingPlayback.cuts_for(id)[0]["name"]) == EndingCodex.ending_name(id), "%s card shows its own name" % id)


func test_missing_art_falls_back_to_name_card() -> void:
	# END-TEST-30: 누락 리소스는 실행을 막지 않고 이름 카드로 대체한다
	EndingPlayback.data()["ZTEST"] = {"cuts": [{"img": "res://assets/art/illustrations/ending/does_not_exist_zz.png"}]}
	var cuts := EndingPlayback.cuts_for("ZTEST")
	EndingPlayback.data().erase("ZTEST")
	expect(cuts.size() == 1 and str(cuts[0]["img"]) == "", "missing image -> name card, no crash")


func test_request_round_trip_and_return_position() -> void:
	# END-TEST-31: 다시 보기 요청은 한 번 읽으면 비워지고, 돌아갈 도감 칸을 기억한다
	EndingPlayback.request_replay("H02", false, 5)
	var r := EndingPlayback.take_request()
	expect(str(r["id"]) == "H02" and str(r["source"]) == "replay" and bool(r["full"]), "replay request built")
	expect(EndingPlayback.take_request().is_empty(), "request cleared after read")
	expect(int(EndingPlayback.return_to["tab"]) == 4 and int(EndingPlayback.return_to["sel"]) == 5, "return to ending tab and cell")
	EndingPlayback.return_to = {}


func test_ui_scripts_do_not_hardcode_fragment_text() -> void:
	# 기억 조각 독백 · 힌트는 texts.json 에만 둔다 (UI 스크립트에 중복 하드코딩 금지)
	for path in ["res://scripts/ui/codex_panel.gd", "res://scripts/ending/ending.gd", "res://scripts/ui/ending_choice.gd"]:
		var src := FileAccess.get_file_as_string(path)
		expect(not src.contains("어릴 적") and not src.contains("두 번째 모험"), "%s has no fragment text" % path)
