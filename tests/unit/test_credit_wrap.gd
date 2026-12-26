# CREDIT-TEXT-FIX-01: 크레딧 한글은 낱말 중간에서 줄바꿈되지 않는다. 글자 내용은 그대로이고 한 줄보다 긴 낱말은 끊어진다
extends TestBase

const Ending := preload("res://scripts/ending/ending.gd")
var tree: SceneTree


func _lines(text: String) -> Array:
	var l := Label.new()
	l.size = Vector2(Ending.PANEL_W - 32, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 24)
	l.text = text
	tree.root.add_child(l)
	await tree.process_frame
	await tree.process_frame
	var out := [""]
	var y := -1.0
	for i in text.length():
		var r := l.get_character_bounds(i)
		if r.size.y <= 0.0 or text[i] == "\n" or text[i] == Ending.WORD_JOINER:
			continue
		if y >= 0.0 and r.position.y > y + 1.0:
			out.append("")
		y = r.position.y
		out[-1] += text[i]
		expect(r.end.x <= l.size.x + 1.0, "glyph stays inside the label: %s" % text[i])
	l.free()
	return out


func test_korean_words_are_not_split_and_text_is_unchanged() -> void:
	for line in ["이번 판 스킬 포인트 +35 (환생 포인트 5 포함)", "아공간 조각 획득: 기억의 조각, 열정의 조각",
			"이번 판 스킬 포인트 +999999999 (환생 포인트 999999999 포함)", "아공간 조각 획득: 기억의 조각, 신뢰의 조각, 열정의 조각, 비밀의 조각, 자유의 조각"]:
		var kept: String = Ending.keep_words(line)
		expect(kept.replace(Ending.WORD_JOINER, "") == line, "visible text is unchanged")
		var words := Array(line.split(" "))
		var shown: Array = await _lines(kept)
		var seen: Array = []
		for s: String in shown:
			seen.append_array(Array(s.split(" ", false)))
		expect(seen == words, "every word stays on one line: %s" % str(shown))


func test_a_word_longer_than_the_line_still_wraps_inside_the_panel() -> void:
	var word := "가".repeat(60)
	var shown: Array = await _lines(Ending.keep_words(word))
	expect(shown.size() > 1 and "".join(PackedStringArray(shown)) == word, "long word breaks by character without loss: %s" % str(shown))
