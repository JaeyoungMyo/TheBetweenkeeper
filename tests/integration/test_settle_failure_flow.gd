# 정산 저장 실패 경로 (게임오버): 실패 시 오류 오버레이, 실패 엔딩 진입 차단, 저장 재시도 성공 뒤 정상 진행,
# 중복 정산 · 보상 지급 방지. 정산 · 메타 · 저장은 임시 경로로 격리한다 (실제 사용자 저장을 건드리지 않는다)
extends TestBase

const DIR := "user://settle_failure_flow_test/"
var tree: SceneTree
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var m := MetaService
	_saved = {"path": m.path, "settle": SaveService.settle_path, "save": SaveService.path,
		"points": m.points, "levels": m.levels.duplicate(true), "rebirths": m.rebirths, "sp_residual": m.sp_residual,
		"banked": m.banked_runs.duplicate(), "endings": m.codex_endings.duplicate(), "frags": m.ending_fragments.duplicate(),
		"unreadable": m.unreadable, "ending": EconomyManager.ending, "request": EndingPlayback.request.duplicate(true)}
	m.path = DIR + "meta.cfg"
	SaveService.settle_path = DIR + "settlement.cfg"
	SaveService.path = DIR + "save.dat"
	for f in ["meta.cfg", "settlement.cfg", "save.dat"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	m.points = 0
	m.levels = {}
	m.rebirths = 0
	m.sp_residual = 0
	m.banked_runs = []
	m.codex_endings = ["N00"]
	m.ending_fragments = []
	m.unreadable = false
	m.save_error = false
	EndingPlayback.request = {}


func _restore() -> void:
	var m := MetaService
	m.path = _saved["path"]
	SaveService.settle_path = _saved["settle"]
	SaveService.path = _saved["save"]
	m.points = _saved["points"]
	m.levels = _saved["levels"]
	m.rebirths = _saved["rebirths"]
	m.sp_residual = _saved["sp_residual"]
	m.banked_runs = _saved["banked"]
	m.codex_endings = _saved["endings"]
	m.ending_fragments = _saved["frags"]
	m.unreadable = _saved["unreadable"]
	EconomyManager.ending = _saved["ending"]
	EndingPlayback.request = _saved["request"]
	tree.paused = false


func _make_room() -> Node:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_settle_failure_shows_error_blocks_ending_and_retry_pays_once() -> void:
	_snap()
	var room := _make_room()
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui.scene_transitions_enabled = false
	EconomyManager.reset_run()
	EconomyManager.set_run_sp(30)
	EconomyManager.run_rebirth = 5
	var good_path := MetaService.path
	var points_before: int = MetaService.points

	# 1) 저장 실패: 오류 오버레이가 뜨고 엔딩 요청은 없다
	MetaService.path = DIR + "missing_dir/meta.cfg"
	ui._show_game_over("바닥 한도 초과")
	expect(ui._game_over.visible, "settle failure shows the error overlay")
	expect(ui._game_over_label.text.contains("정산을 저장하지 못했습니다"), "error overlay explains the settlement failure")
	expect(EndingPlayback.request.is_empty(), "settle failure does not enter the failure ending")
	expect(EconomyManager.run_sp == 30, "run SP is kept after a failed settlement")
	expect(not ui._settled, "run is not marked settled after a failed settlement")

	# 2) 같은 판에서 다시 시도해도 실패 중에는 지급되지 않는다
	expect(ui._settle_retry_btn.visible and not ui._again_btn.visible, "only the dedicated retry button is offered")
	ui._new_game()  # 새 게임은 정산을 대신하지 않고 막힌다
	expect(EconomyManager.run_sp == 30 and ui._game_over.visible, "new game is refused while unsettled")
	ui._settle_retry_btn.pressed.emit()
	expect(ui._game_over.visible and ui._settle_retry_btn.visible, "failed retry offers the button again")
	expect(MetaService.points == points_before, "no reward is granted while the save keeps failing (points %d)" % MetaService.points)
	expect(EndingPlayback.request.is_empty(), "still no ending while the save keeps failing")

	# 3) 저장 재시도 성공: 정상 진행 (G00 엔딩 요청, 오버레이 없음)
	MetaService.path = good_path
	ui._settle_retry_btn.pressed.emit()
	expect(EndingPlayback.request.get("id", "") == "G00", "retry success enters the G00 ending")
	expect(not ui._game_over.visible, "retry success hides the error path (no overlay)")
	expect(ui._settled, "run is settled after retry")
	var paid_once: int = MetaService.points - points_before
	expect(paid_once == 35, "reward is granted exactly once (granted %d, expected 35)" % paid_once)

	# 4) 중복 정산 방지: 다시 불러도 보상은 더 늘지 않는다
	var points_settled: int = MetaService.points
	ui._show_game_over("바닥 한도 초과")
	expect(MetaService.points == points_settled, "second call does not pay the reward again")
	expect(EconomyManager.stat("earned_sp") == 30, "earned SP stat is counted once (got %d)" % EconomyManager.stat("earned_sp"))

	EconomyManager.reset_run()
	room.free()
	_restore()


## D10 클리어 화면을 만든다: H01 · H02 동시 충족, SP 30 + 환생 5
func _clear_ui(room: Node) -> Node:
	var ui = room.find_child("DungeonUi", true, false)
	ui.scene_transitions_enabled = false
	EconomyManager.reset_run()
	EconomyManager.true_eligible = false
	EconomyManager.set_run_sp(30)
	EconomyManager.run_rebirth = 5
	EconomyManager.run_stats = {"intake": 10, "sold": 7, "quest_success": 20}
	return ui


## 크레딧에 보이는 글자 (줄바꿈 방지용 연결 문자를 뺀다)
func _shown(scene: Node) -> String:
	return scene._credits.text.replace(scene.WORD_JOINER, "")


func _drop(room: Node) -> void:
	EconomyManager.reset_run()
	room.free()
	_restore()


func test_clear_auto_confirms_and_enters_the_ending_without_a_result_screen() -> void:
	_snap()
	var room := _make_room()
	await tree.process_frame
	var ui = _clear_ui(room)
	EconomyManager.ending.record_perfect(2, 0, 0, 0, 0)  # F01
	ui._on_run_cleared()
	expect(MetaService.codex_endings == ["N00", "H01"], "only the first candidate by priority is granted (%s)" % str(MetaService.codex_endings))
	expect(EndingPlayback.request.get("id") == "H01" and EndingPlayback.request.get("source") == "clear", "ending requested at once")
	expect(not ui._game_over.visible and not tree.paused, "no result screen, no pause")
	expect(MetaService.points == 35, "paid once (%d)" % MetaService.points)
	var text := "\n".join(PackedStringArray(EndingPlayback.request.get("settle", [])))
	expect(text.contains("+35") and text.contains("환생 포인트 5"), "credits carry the settled SP: %s" % text)
	expect(text.count(EndingCodex.fragment_name("F01")) == 1, "new fragment listed once: %s" % text)
	_drop(room)


func test_clear_without_new_fragment_lists_none_and_replay_has_no_stale_sp() -> void:
	_snap()
	MetaService.ending_fragments = ["F01"]
	var room := _make_room()
	await tree.process_frame
	var ui = _clear_ui(room)
	EconomyManager.ending.record_perfect(2, 0, 0, 0, 0)
	ui._on_run_cleared()
	expect(not str(EndingPlayback.request.get("settle", [])).contains("조각"), "owned fragment is not announced")
	# 정산 없이 연 재생 (디버그 검수) 에는 방금 판의 SP 가 남지 않는다
	EndingPlayback.request = {"id": "H01", "source": "clear", "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	tree.root.add_child(scene)
	expect(scene._credits != null and not _shown(scene).contains("스킬 포인트") and not _shown(scene).contains("SP"), "no stale settlement in a plain replay")
	scene.free()
	_drop(room)


func test_clear_settle_failure_retries_the_same_ending_once() -> void:
	_snap()
	var room := _make_room()
	await tree.process_frame
	var ui = _clear_ui(room)
	var good_path := MetaService.path
	MetaService.path = DIR + "missing_dir/meta.cfg"
	ui._on_run_cleared()
	expect(ui._game_over.visible and ui._settle_retry_btn.visible and not ui._again_btn.visible, "failure shows only the retry button")
	expect(EndingPlayback.request.is_empty() and MetaService.codex_endings == ["N00"] and MetaService.points == 0, "nothing granted or announced")
	expect(SaveService.peek_point() == "ending_choice", "confirmed ending kept for continue")
	ui._settle_retry_btn.pressed.emit()
	ui._settle_retry_btn.pressed.emit()
	expect(EndingPlayback.request.is_empty() and MetaService.points == 0, "still nothing while failing")
	MetaService.path = good_path
	ui._settle_retry_btn.pressed.emit()
	ui._settle_retry_btn.pressed.emit()  # 연타
	expect(EndingPlayback.request.get("id") == "H01" and not ui._game_over.visible, "retry success enters the ending")
	expect(MetaService.points == 35 and MetaService.codex_endings == ["N00", "H01"], "paid exactly once (%d)" % MetaService.points)
	expect(not SaveService.has_save(), "run save removed after settlement")
	_drop(room)


func test_grant_seen_before_a_cleanup_failure_is_still_listed() -> void:
	# 지급은 됐고 파일 정리만 실패하면 재시도의 신규 목록은 비어 있다: 처음 지급분을 잃거나 두 번 적지 않는다
	_snap()
	var room := _make_room()
	await tree.process_frame
	var ui = _clear_ui(room)
	SaveService.last_granted_fragments = ["F01"]
	ui._note_granted_fragments()
	ui._note_granted_fragments()
	SaveService.last_granted_fragments = []
	ui._note_granted_fragments()
	expect(ui._granted_fragments == ["F01"], "kept once: %s" % str(ui._granted_fragments))
	_drop(room)


func test_old_choice_saves_settle_without_a_choice_screen() -> void:
	# 구버전 "ending_choice" 저장: 확정 기록 (H02) 은 우선순위로 바꾸지 않고, 미확정은 우선순위 (H01) 로 정산한다
	for c in [["H02", "H02"], ["", "H01"]]:
		_snap()
		var room := _make_room()
		await tree.process_frame
		var ui = _clear_ui(room)
		var ev := {"auto_grant": [], "candidates": ["H01", "H02"], "fragments_new": [], "primary": "H01", "reason": "", "t00_branch": false}
		EconomyManager.ending_choice = {"ev": ev, "sel": c[0]}
		expect(SaveService.save_point("ending_choice"), "old style save written")
		EconomyManager.ending_choice = {}
		expect(not SaveService.load_save().is_empty(), "save restored")
		ui.resume_ending_choice()
		expect(MetaService.codex_endings == ["N00", c[1]] and EndingPlayback.request.get("id") == c[1], "sel '%s' -> %s (%s)" % [c[0], c[1], str(MetaService.codex_endings)])
		expect(EconomyManager.ending_choice.is_empty(), "pending state cleared")
		_drop(room)
