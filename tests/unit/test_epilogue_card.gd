# T00 진엔딩 에필로그 1컷 (EPILOGUE-01-P02): 승인 원화 연결 · 설정 · 다른 엔딩 미노출 (순수 조회)
extends TestBase


func test_epilogue_config_points_to_approved_image() -> void:
	# Q01: 승인 원화 경로 연결, 규격 1671x941 (재작화 · 크롭 없음)
	var cfg := EndingPlayback.epilogue()
	expect(not cfg.is_empty(), "epilogue config resolves")
	expect(str(cfg.get("img", "")) == "res://art/ending/epilogue/cut_01.png", "epilogue image path")
	var tex := load("res://art/ending/epilogue/cut_01.png") as Texture2D
	expect(tex != null, "epilogue texture loads")
	if tex != null:
		expect(tex.get_width() == 1671 and tex.get_height() == 941, "epilogue size 1671x941")
	expect(float(cfg.get("hold", 0.0)) > 0.0, "epilogue hold positive")


func test_epilogue_key_is_not_an_ending() -> void:
	# Q07: 에필로그 설정은 엔딩 ID 가 아니므로 재생 · 다시 보기 대상에 들어가지 않는다
	expect(not EndingPlayback.playable("_epilogue"), "_epilogue not playable")
	expect(EndingPlayback.cuts_for("_epilogue").is_empty(), "_epilogue has no cuts")
	expect(not EndingPlayback.can_view("_epilogue", ["_epilogue"], false), "_epilogue not viewable")


func test_t00_cuts_unchanged_by_epilogue() -> void:
	# Q06/Q07: T00 후반부는 기존 6컷 그대로 (에필로그는 별도 1컷)
	expect(EndingPlayback.cuts_for("T00", false, true, "b").size() == 6, "T00 part b still 6 cuts")
	for c: Dictionary in EndingPlayback.cuts_for("T00", false, true, "b"):
		expect(str(c["img"]) != "res://art/ending/epilogue/cut_01.png", "epilogue not inside T00 cuts")
