# 멀티 엔딩 3단계: 도감 엔딩 탭 · 기억 조각 표시 (END-TEST-17~18). 읽기 전용 계산
extends TestBase


func test_summary_counts_and_fragment_lock() -> void:
	# END-TEST-17: 0/8 · 부분 · 8/8 과 N00 전 조각 잠김 · 후 n/5
	expect(EndingCodex.summary([], []) == "엔딩 0 / 8  ·  조각 잠김", "empty codex: 0/8 and locked")
	expect(EndingCodex.summary(["N00", "H01"], []).begins_with("엔딩 2 / 8"), "partial 2/8")
	var all_e := ["G00", "N00", "H01", "H02", "H03", "H04", "H05", "T00"]
	expect(EndingCodex.summary(all_e, ["F01", "F02", "F03", "F04", "F05"]) == "엔딩 8 / 8  ·  조각 5 / 5", "full 8/8 and 5/5")
	expect(EndingCodex.summary(["N00"], ["F01"]).ends_with("조각 1 / 5"), "after N00 shows n/5")


func test_fragments_hidden_before_n00_and_read_only() -> void:
	# END-TEST-18: N00 전에는 조각 이름 비공개. 조회는 입력만 받고 아무것도 바꾸지 않는다
	var before := EndingCodex.entries([], ["F01"])
	var frag_before := before.filter(func(x: Dictionary) -> bool: return x["kind"] == "fragment")
	expect(frag_before.size() == 5, "five fragment entries")
	for f: Dictionary in frag_before:
		expect(not bool(f["got"]) and f["name"] == "???" and bool(f["locked"]), "locked before N00: no name")
	var after := EndingCodex.entries(["N00"], ["F01"])
	var f1: Dictionary = after.filter(func(x: Dictionary) -> bool: return x["id"] == "F01")[0]
	expect(bool(f1["got"]) and f1["name"] != "???", "owned fragment shows name after N00")
	var f2: Dictionary = after.filter(func(x: Dictionary) -> bool: return x["id"] == "F02")[0]
	expect(not bool(f2["got"]) and f2["name"] == "신뢰의 조각" and f2["hint"] != "", "unowned after N00: name visible with hint")


func test_t00_hint_hidden_until_all_hidden_owned() -> void:
	var partial := EndingCodex.entries(["N00", "H01", "H02", "H03", "H04"], [])
	var t_partial: Dictionary = partial.filter(func(x: Dictionary) -> bool: return x["id"] == "T00")[0]
	expect(t_partial["hint"] == "???", "T00 hint hidden before all five")
	var full := EndingCodex.entries(["N00", "H01", "H02", "H03", "H04", "H05"], [])
	var t_full: Dictionary = full.filter(func(x: Dictionary) -> bool: return x["id"] == "T00")[0]
	expect(t_full["hint"] == "모든 이야기의 끝에서 새로운 모험이 시작된다.", "T00 hint after all five")
	expect(not bool(t_full["got"]), "viewing does not grant T00")


func test_hidden_endings_show_name_only_when_owned() -> void:
	var list := EndingCodex.entries(["H03"], [])
	var h3: Dictionary = list.filter(func(x: Dictionary) -> bool: return x["id"] == "H03")[0]
	expect(bool(h3["got"]) and h3["name"] == "완벽한 관리인", "owned hidden shows real name")
	var h1: Dictionary = list.filter(func(x: Dictionary) -> bool: return x["id"] == "H01")[0]
	expect(not bool(h1["got"]) and h1["hint"] == "물건의 진정한 가치는 어디에 있을까?", "unowned: hint only")


func test_choice_order_is_h01_to_h05() -> void:
	expect(EndingCodex.choice_order(["H04", "H01", "T00", "H02"]) == ["H01", "H02", "H04"], "sorted H01..H05, T00 excluded")
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		expect(EndingCodex.texts()["choice"].has(h), "choice text for %s" % h)
