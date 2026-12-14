# 멀티 엔딩 5단계: 진엔딩 저장 단계 · 보호 · 정산 중복 방지 (END-TEST-42~44). 저장 · 메타는 임시 경로로 격리
extends TestBase

const DIR := "user://true_ending_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"endings": MetaService.codex_endings.duplicate(), "frags": MetaService.ending_fragments.duplicate(),
		"banked": MetaService.banked_runs.duplicate(), "points": MetaService.points, "phase": EconomyManager.true_phase,
		"choice": EconomyManager.ending_choice.duplicate(true)}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	MetaService.ending_fragments = []
	MetaService.banked_runs = []
	MetaService.points = 0
	MetaService.unreadable = false
	MetaService.save_error = false


func _restore() -> void:
	SaveService.path = _saved["save"]
	SaveService.settle_path = _saved["settle"]
	MetaService.path = _saved["meta"]
	MetaService.codex_endings = _saved["endings"]
	MetaService.ending_fragments = _saved["frags"]
	MetaService.banked_runs = _saved["banked"]
	MetaService.points = _saved["points"]
	EconomyManager.true_phase = _saved["phase"]
	EconomyManager.ending_choice = _saved["choice"]


func _write(phase: String) -> void:
	EconomyManager.true_phase = phase
	var text := SaveCodec.encode(SaveData.capture([], "ending_choice", true, 0))
	var f := FileAccess.open_encrypted_with_pass(SaveService.path, FileAccess.WRITE, SaveCodec.KEY)
	f.store_string(text)
	f.close()


func test_phase_round_trips_and_old_save_is_none() -> void:
	# END-TEST-42: 진행 단계는 판 저장에 남고, 키가 없는 구형 저장은 NONE
	_snap()
	_write(TrueEnding.REQUEST)
	expect(SaveService.peek_true_pending(), "request phase is a protected pending state")
	var captured := SaveData.capture([], "ending_choice", true, 0)
	EconomyManager.true_phase = "NONE"
	SaveData.restore(captured)
	expect(EconomyManager.true_phase == TrueEnding.REQUEST, "phase restored from save")
	var old := SaveData.capture([], "village_clear", true, 0)
	old.erase("true_ending")
	SaveData.restore(old)
	expect(EconomyManager.true_phase == "NONE", "old save without key -> NONE")
	_restore()


func test_damaged_save_is_not_protected_and_untouched() -> void:
	# END-TEST-43: 손상 저장은 진엔딩 보호 대상이 아니며 파일을 건드리지 않는다
	_snap()
	var f := FileAccess.open_encrypted_with_pass(SaveService.path, FileAccess.WRITE, SaveCodec.KEY)
	f.store_string("broken")
	f.close()
	var before := FileAccess.get_file_as_bytes(SaveService.path)
	expect(not SaveService.peek_true_pending(), "damaged not protected")
	expect(FileAccess.get_file_as_bytes(SaveService.path) == before, "damaged file unchanged")
	_restore()


func test_t00_settles_once_when_confirmed() -> void:
	# END-TEST-44: 확정 정산은 T00 을 정확히 1회 지급하고, 같은 run_id 재정산은 중복 지급하지 않는다
	_snap()
	var plan := {"endings": TrueEnding.grant_for(TrueEnding.CONFIRMED, MetaService.codex_endings, false), "fragments": [], "candidates": [], "ok": true, "reason": ""}
	expect(SaveService.settle_complete(0, 9301, 0, false, plan), "first settlement")
	expect(SaveService.settle_complete(0, 9301, 0, false, plan), "same run retry is done")
	expect(MetaService.codex_endings.count("T00") == 1, "T00 granted exactly once")
	_restore()
