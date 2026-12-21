# 에필로그 (EPILOGUE-01-P03): 승인 원화 연결 · 시간 제한 없음 · 도감 Story 항목 · 미해금 ??? (순수 조회)
extends TestBase

const PANEL := "res://scripts/ui/codex_panel.gd"


func _story_entries(owned: Array) -> Array:
	var saved: Array = MetaService.codex_endings.duplicate()
	MetaService.codex_endings = owned
	var p = load(PANEL).new()
	p._tab = p.STORY_TAB
	var out: Array = p._build_entries()
	p.free()
	MetaService.codex_endings = saved
	return out


func test_epilogue_config_points_to_approved_image() -> void:
	# Q14: 승인 원화 경로 연결, 규격 1671x941 (재작화 · 크롭 없음). 표시 시간 설정은 없다 (무제한)
	var cfg := EndingPlayback.epilogue()
	expect(str(cfg.get("img", "")) == "res://assets/art/illustrations/ending/epilogue/cut_01.png", "epilogue image path")
	expect(not cfg.has("hold"), "no display timer: epilogue ends only by new input")
	var tex := load("res://assets/art/illustrations/ending/epilogue/cut_01.png") as Texture2D
	expect(tex != null and tex.get_width() == 1671 and tex.get_height() == 941, "epilogue size 1671x941")


func test_epilogue_key_is_not_an_ending() -> void:
	# Q06: 에필로그 설정은 엔딩 ID 가 아니므로 재생 · 다시 보기 대상에 들어가지 않는다
	expect(not EndingPlayback.playable("_epilogue"), "_epilogue not playable")
	expect(not EndingPlayback.playable("EPI"), "EPI not playable as an ending")


func test_t00_cuts_unchanged_by_epilogue() -> void:
	expect(EndingPlayback.cuts_for("T00", false, true, "b").size() == 6, "T00 part b still 6 cuts")
	for c: Dictionary in EndingPlayback.cuts_for("T00", false, true, "b"):
		expect(str(c["img"]) != "res://assets/art/illustrations/ending/epilogue/cut_01.png", "epilogue not inside T00 cuts")


func test_story_order_is_prologue_endings_epilogue_then_fragments() -> void:
	# Q07: 이야기 탭 = 프롤로그 1 + 엔딩 8 + 에필로그 1 (10항목), 조각은 뒤의 별도 묶음
	var es := _story_entries([])
	var kinds := []
	for e: Dictionary in es:
		kinds.append(str(e["kind"]))
	expect(kinds[0] == "prologue", "prologue first")
	expect(kinds[9] == "epilogue", "epilogue after the 8 endings")
	expect(kinds.slice(1, 9).all(func(k: String) -> bool: return k == "ending"), "eight endings in between")
	expect(kinds.slice(10).all(func(k: String) -> bool: return k == "fragment"), "fragments are a separate tail group")
	var story := es.filter(func(e: Dictionary) -> bool: return str(e["kind"]) != "fragment")
	expect(story.size() == 10, "ten story items")


func test_epilogue_locked_until_true_ending_then_shown() -> void:
	# Q08: 미해금은 ??? · 그림 없음 · 재생 불가. T00 달성 후 해금
	var locked: Dictionary = _story_entries(["N00"]).filter(func(e: Dictionary) -> bool: return str(e["kind"]) == "epilogue")[0]
	expect(not bool(locked["got"]) and str(locked["name"]) == "???" and locked["tex"] == null, "locked epilogue hides name and art")
	var open: Dictionary = _story_entries(["T00"]).filter(func(e: Dictionary) -> bool: return str(e["kind"]) == "epilogue")[0]
	expect(bool(open["got"]) and str(open["name"]) == "에필로그", "epilogue unlocked by T00")
