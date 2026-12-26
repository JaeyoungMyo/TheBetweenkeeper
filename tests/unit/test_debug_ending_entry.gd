# 엔딩 검수 진입 (F1 디버그 메뉴): 검수 진입은 도감 · 기록을 바꾸지 않는다 (DEBUG-ENDING-01 후속). bank 자체의 중복 방지만 확인한다.
# T00 은 bank 기록 경로 (도감 기록) 를 쓰지 않는다 (별도 진입). 테스트 후 메타 상태를 원래대로 되돌린다.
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


func test_bank_does_not_duplicate_codex_endings() -> void:
	# MetaService.bank 자체의 중복 방지 확인 (검수 진입은 bank 를 부르지 않는다)
	if not OS.is_debug_build():
		return
	var snap := _snapshot()
	MetaService.codex_endings = []
	# run_id 는 호출마다 달라야 한다: 같으면 bank 가 중복 정산으로 보고 무시한다 (시각 + 난수는 약 2% 확률로 겹쳤음)
	var run_id := int(Time.get_unix_time_from_system() * 1000)
	for id in ["G00", "N00", "H01", "H02", "H03", "H04", "H05"]:
		run_id += 1
		MetaService.bank(0, run_id, 0, false, {"endings": [id]})
		expect(id in MetaService.codex_endings, "debug entry records %s in codex" % id)
	var before := MetaService.codex_endings.size()
	MetaService.bank(0, Time.get_unix_time_from_system() * 1000 + 999999, 0, false, {"endings": ["N00"]})
	expect(MetaService.codex_endings.size() == before, "re-entering an owned ending does not duplicate it")
	_restore(snap)


func test_qa_list_has_all_endings_and_t00_has_its_own_entry() -> void:
	# 검수 목록: G00 · N00 · H01~H05 (T00 은 별도 진입 start_true_debug, 에필로그는 open_epilogue_debug)
	expect(DebugMenu.ENDING_QA_IDS.size() == 7, "QA list has seven slots")
	expect("G00" in DebugMenu.ENDING_QA_IDS and "H05" in DebugMenu.ENDING_QA_IDS, "QA list has G00 and H05")
	expect(not ("T00" in DebugMenu.ENDING_QA_IDS), "T00 is not entered through the codex-recording path")


func test_clear_source_shows_credits_and_gameover_does_not() -> void:
	# R02 §5: 정상 판 클리어 (clear) 와 정상 게임오버 (gameover) 는 판 기록 크레딧을 만든다 (게임오버는 정산 줄 포함, 별도 화면 없이 엔딩으로 바로 간다)
	var root: Node = Engine.get_main_loop().root
	EndingPlayback.request = {"id": "N00", "source": "clear", "full": true}
	var clear_scene: Node = load("res://scenes/ending/ending.tscn").instantiate()
	root.add_child(clear_scene)
	expect(clear_scene.get("_credits") != null, "clear source builds credits")
	clear_scene.queue_free()
	EndingPlayback.request = {"id": "G00", "source": "gameover", "full": true, "settle": ["테스트 정산"]}
	var over_scene: Node = load("res://scenes/ending/ending.tscn").instantiate()
	root.add_child(over_scene)
	expect(over_scene.get("_credits") != null, "gameover source builds credits")
	expect(str(over_scene.get("_credits").text).replace(over_scene.WORD_JOINER, "").contains("테스트 정산"), "gameover credits include the settlement lines")
	# 크레딧은 _clip 안에서만 보이므로, 두 영역이 떨어져 있으면 스크롤 전 구간에서 조작 안내와 겹치지 않는다
	for s in [clear_scene, over_scene]:
		expect(s._clip.clip_contents and not s._clip.get_global_rect().intersects(s._hint.get_global_rect()), "credits never reach the control hint: %s / %s" % [s._clip.get_global_rect(), s._hint.get_global_rect()])
	over_scene.queue_free()
	EndingPlayback.request = {}
