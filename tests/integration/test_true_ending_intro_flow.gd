# 멀티 엔딩 5-3a: 진엔딩 INTRO · REQUEST 저장 연결과 저장 실패 보호 (격리 경로, 실제 사용자 저장 미사용)
extends TestBase

const DIR := "user://true_intro_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"endings": MetaService.codex_endings.duplicate(), "banked": MetaService.banked_runs.duplicate(),
		"points": MetaService.points, "phase": EconomyManager.true_phase}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	MetaService.banked_runs = []
	MetaService.points = 0
	MetaService.save_error = false
	EconomyManager.true_phase = TrueEnding.NONE


func _restore() -> void:
	SaveService.path = _saved["save"]
	SaveService.settle_path = _saved["settle"]
	MetaService.path = _saved["meta"]
	MetaService.codex_endings = _saved["endings"]
	MetaService.banked_runs = _saved["banked"]
	MetaService.points = _saved["points"]
	EconomyManager.true_phase = _saved["phase"]


func test_intro_save_persists_phase_and_point() -> void:
	_snap()
	expect(TrueEnding.begin_intro_save(), "intro save succeeds")
	expect(EconomyManager.true_phase == TrueEnding.INTRO, "phase is INTRO")
	expect(SaveService.peek_point() == TrueEnding.POINT_INTRO, "saved point is true_intro")
	expect(SaveService.peek_true_pending(), "pending true ending is readable without restoring state")
	expect(MetaService.banked_runs.is_empty(), "intro never settles")
	_restore()


func test_request_save_moves_to_request_point() -> void:
	_snap()
	expect(TrueEnding.begin_intro_save(), "intro saved first")
	expect(TrueEnding.advance_to_request_save(), "request save succeeds")
	expect(EconomyManager.true_phase == TrueEnding.REQUEST, "phase is REQUEST")
	expect(SaveService.peek_point() == TrueEnding.POINT_REQUEST, "saved point is true_request")
	expect(MetaService.banked_runs.is_empty(), "request save never settles")
	_restore()


func test_intro_save_failure_keeps_phase_and_does_not_play() -> void:
	_snap()
	# 파일을 디렉터리 자리에 만들어 쓰기를 실패시킨다 (실제 IO 실패)
	var blocker := DIR + "blocker"
	var f := FileAccess.open(blocker, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	SaveService.path = blocker + "/save.dat"
	expect(not TrueEnding.begin_intro_save(), "intro save failure reported")
	expect(EconomyManager.true_phase == TrueEnding.NONE, "phase reverted, nothing played")
	expect(MetaService.banked_runs.is_empty(), "no settlement on failure")
	_restore()


func test_request_save_failure_reverts_to_intro() -> void:
	_snap()
	expect(TrueEnding.begin_intro_save(), "intro saved")
	var blocker := DIR + "blocker2"
	var f := FileAccess.open(blocker, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	SaveService.path = blocker + "/save.dat"
	expect(not TrueEnding.advance_to_request_save(), "request save failure reported")
	expect(EconomyManager.true_phase == TrueEnding.INTRO, "phase back to INTRO for retry")
	_restore()
