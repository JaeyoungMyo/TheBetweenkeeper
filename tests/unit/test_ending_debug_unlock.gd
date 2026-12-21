# END-01-03: 엔딩 디버그 임시 해금 (메모리 전용). 도감 표시 · 다시 보기 권한만 합성하고,
# 실제 보유 목록 · 메타 · 판정 · 정산 · 저장에는 영향을 주지 않는다. 연결된 원화 경로 전수 점검 포함.
extends TestBase


func _reset() -> void:
	EndingCodex.clear_debug_unlock()


func test_flag_off_returns_real_owned_list_unchanged() -> void:
	# A1: 임시 해금이 꺼져 있으면 실제 보유 목록을 그대로 쓴다 (정상 획득 상태 보존)
	_reset()
	var owned := ["G00", "N00"]
	expect(EndingCodex.view_owned(owned) == owned, "flag off: owned list unchanged")


func test_flag_on_shows_all_eight_endings_including_t00() -> void:
	# A2: 임시 해금이 켜지면 8종 전부 (T00 포함). 디버그 빌드에서만 적용
	_reset()
	EndingCodex.debug_all_unlocked = true
	var view := EndingCodex.view_owned([])
	if OS.is_debug_build():
		expect(view.size() == 8, "flag on: eight endings")
		expect("T00" in view and "G00" in view, "flag on: includes G00 and T00")
	else:
		expect(view.is_empty(), "release build: flag ignored")
	_reset()


func test_flag_does_not_change_meta_lists() -> void:
	# A3: 임시 해금 중에도 실제 메타 목록 (도감 · 조각) 은 바뀌지 않는다
	_reset()
	var before_end := MetaService.codex_endings.duplicate()
	var before_frag := MetaService.ending_fragments.duplicate()
	EndingCodex.debug_all_unlocked = true
	EndingCodex.view_owned(MetaService.codex_endings)
	EndingPlayback.can_view("T00", EndingCodex.view_owned(MetaService.codex_endings), false)
	expect(MetaService.codex_endings == before_end, "meta codex_endings unchanged")
	expect(MetaService.ending_fragments == before_frag, "meta ending_fragments unchanged")
	_reset()


func test_clear_restores_real_view() -> void:
	# A4: 초기화 (clear) 하면 플래그가 꺼지고 실제 목록으로 돌아간다
	EndingCodex.debug_all_unlocked = true
	EndingCodex.clear_debug_unlock()
	expect(not EndingCodex.debug_all_unlocked, "flag cleared")
	expect(EndingCodex.view_owned(["G00"]) == ["G00"], "real list after clear")


func test_unlock_opens_special_and_t00_view_permission() -> void:
	# A5~A7: 특별판 · T00 감상 권한은 합성 목록으로만 열린다. 재생 로직 자체는 그대로
	_reset()
	expect(not EndingPlayback.can_view("N00", [], true), "flag off: N00 special stays closed")
	EndingCodex.debug_all_unlocked = true
	var view := EndingCodex.view_owned([])
	if OS.is_debug_build():
		expect(EndingPlayback.can_view("N00", view, true), "flag on: N00 special viewable")
		expect(EndingPlayback.can_view("T00", view, false), "flag on: T00 viewable")
		expect(not EndingPlayback.can_view("T00", view, true), "T00 has no special variant")
	_reset()


func test_judgement_is_identical_with_flag_on_and_off() -> void:
	# A8: 임시 해금 on/off 에 관계없이 판정 · 진엔딩 자격 결과가 같다
	_reset()
	var input := {"outcome": "clear", "debug": false, "run_stats": {}, "ending": {}, "owned": ["N00"], "fragments": []}
	var off_result: Dictionary = EndingRules.evaluate(input)
	EndingCodex.debug_all_unlocked = true
	var on_result: Dictionary = EndingRules.evaluate(input)
	expect(off_result == on_result, "evaluate result identical with flag on/off")
	expect(not TrueEnding.eligible(["N00"], "clear", false), "N00 alone is not true-ending eligible")
	_reset()


func test_every_linked_playback_image_exists() -> void:
	# A9: playback.json 에 연결된 모든 원화 경로가 실제 파일로 존재한다 (이동 · 삭제 후 깨진 참조 방지)
	var data := EndingPlayback.data()
	var linked := 0
	for id in data.keys():
		if str(id).begins_with("_"):
			continue
		var entry: Dictionary = data[id]
		var lists: Array = [entry.get("cuts", [])]
		if entry.get("special") is Dictionary:
			lists.append((entry["special"] as Dictionary).get("cuts", []))
		for cuts: Array in lists:
			for c: Dictionary in cuts:
				var img := str(c.get("img", ""))
				if img == "":
					continue
				linked += 1
				expect(ResourceLoader.exists(img), "linked art exists: %s" % img)
	# G00 4 + N00 일반 4 + N00 특별판 4 + H01 4 + H02 4 + H03 4 + H04 4 + H05 4 + T00 10 = 42
	expect(linked == 42, "forty-two linked cut entries (found %d)" % linked)


func test_normal_n00_is_identity_safe_and_special_uses_reveal_art() -> void:
	# 일반판은 가이드 노출 컷 (special 전용) 을 쓰지 않고, 특별판은 공용 CUT03 을 쓴다
	var normal := EndingPlayback.cuts_for("N00", false, true)
	var special := EndingPlayback.cuts_for("N00", true, true)
	expect(str(normal[0]["img"]) == "res://assets/art/illustrations/ending/n00/cut_01.png", "normal CUT01 shared art")
	expect(str(normal[1]["img"]) == "res://assets/art/illustrations/ending/n00/cut_02_normal.png", "normal CUT02 normal art")
	expect(str(normal[2]["img"]) == "res://assets/art/illustrations/ending/n00/cut_03.png", "normal CUT03 shared art")
	expect(str(normal[3]["img"]) == "res://assets/art/illustrations/ending/n00/cut_04_normal.png", "normal CUT04 normal art")
	expect(str(special[1]["img"]) == "res://assets/art/illustrations/ending/n00/cut_02_special.png", "special CUT02 reveal art")
	expect(str(special[2]["img"]) == "res://assets/art/illustrations/ending/n00/cut_03.png", "special CUT03 shared art")
	expect(str(special[3]["img"]) == "res://assets/art/illustrations/ending/n00/cut_04_special.png", "special CUT04 reveal art")
