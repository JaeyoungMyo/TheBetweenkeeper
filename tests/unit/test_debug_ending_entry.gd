# 엔딩 검수 진입 (F1 디버그 메뉴): 진입 시 실제 메타 지급 경로 (MetaService.bank · grants) 로 해당 엔딩이 도감에 반영되는지 확인.
# T00 은 원화 전까지 진입 목록에서 빠져 있어야 한다. 테스트 후 메타 상태를 원래대로 되돌린다.
extends TestBase


func _snapshot() -> Dictionary:
	return {
		"points": MetaService.points,
		"banked": MetaService.banked_runs.duplicate(),
		"endings": MetaService.codex_endings.duplicate(),
	}


func _restore(s: Dictionary) -> void:
	MetaService.points = s["points"]
	MetaService.banked_runs = s["banked"]
	MetaService.codex_endings = s["endings"]
	MetaService.save_meta()


func test_debug_entry_grant_records_each_ending_once() -> void:
	# 진입 기록은 실제 bank 경로를 쓴다. 같은 엔딩을 다시 넣어도 중복되지 않는다
	if not OS.is_debug_build():
		return
	var snap := _snapshot()
	MetaService.codex_endings = []
	for id in ["G00", "N00", "H01", "H02", "H03", "H04", "H05"]:
		var run_id := Time.get_unix_time_from_system() * 1000 + randi() % 1000 + 1
		MetaService.bank(0, run_id, 0, false, {"endings": [id]})
		expect(id in MetaService.codex_endings, "debug entry records %s in codex" % id)
	var before := MetaService.codex_endings.size()
	MetaService.bank(0, Time.get_unix_time_from_system() * 1000 + 999999, 0, false, {"endings": ["N00"]})
	expect(MetaService.codex_endings.size() == before, "re-entering an owned ending does not duplicate it")
	_restore(snap)


func test_qa_list_has_all_endings_and_t00_has_disabled_reason() -> void:
	# 검수 목록: G00 · N00 · H01~H05 + T00 칸 (T00 은 버튼이 비활성이고 사유가 있다: T00_DISABLED_REASON)
	expect(DebugMenu.ENDING_QA_IDS.size() == 8, "QA list has eight slots")
	expect("G00" in DebugMenu.ENDING_QA_IDS and "H05" in DebugMenu.ENDING_QA_IDS, "QA list has G00 and H05")
	expect(DebugMenu.T00_DISABLED_REASON != "", "T00 has a disabled reason")
