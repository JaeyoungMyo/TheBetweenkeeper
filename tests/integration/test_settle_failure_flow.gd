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
	ui._new_game()  # 오버레이의 "새 게임" 버튼 = 정산 재시도
	expect(MetaService.points == points_before, "no reward is granted while the save keeps failing (points %d)" % MetaService.points)
	expect(EndingPlayback.request.is_empty(), "still no ending while the save keeps failing")

	# 3) 저장 재시도 성공: 정상 진행 (G00 엔딩 요청, 오버레이 없음)
	MetaService.path = good_path
	ui._new_game()  # 재시도 성공: 새 게임으로 빠지지 않고 G00 엔딩으로 간다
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
