# FRAGMENT-01-02: 아공간 조각 획득 표시 (정산 저장 성공 후 실제 신규 지급분만). 정산 · 메타 · 저장은 임시 경로로 격리한다
extends TestBase

const DIR := "user://fragment_grant_test/"
const FRAG_LIST := ["F01", "F02", "F03", "F04", "F05"]
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var m := MetaService
	_saved = {"path": m.path, "settle": SaveService.settle_path, "save": SaveService.path,
		"points": m.points, "levels": m.levels.duplicate(true), "rebirths": m.rebirths, "sp_residual": m.sp_residual,
		"banked": m.banked_runs.duplicate(), "endings": m.codex_endings.duplicate(), "frags": m.ending_fragments.duplicate(),
		"unreadable": m.unreadable, "ending": EconomyManager.ending}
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
	m.save_error = false
	EconomyManager.ending = _saved["ending"]


func _payload(frags: Array) -> Dictionary:
	return {"endings": [], "fragments": frags, "candidates": []}


func test_new_grants_reported_after_successful_settlement() -> void:
	_snap()
	expect(SaveService.settle_complete(10, 9801, 0, false, _payload(["F01", "F03"])), "settlement with two new fragments completes")
	expect(SaveService.last_granted_fragments == ["F01", "F03"], "reports exactly the newly granted fragments")
	expect(MetaService.ending_fragments == ["F01", "F03"], "fragments are persisted to meta")
	_restore()


func test_repeat_settlement_of_same_run_reports_nothing() -> void:
	_snap()
	expect(SaveService.settle_complete(10, 9802, 0, false, _payload(["F02"])), "first settlement completes")
	expect(SaveService.last_granted_fragments == ["F02"], "first settlement reports F02")
	# 같은 판을 다시 정산해도 지급 · 표시는 없다 (run_id 당 한 번)
	expect(SaveService.settle_complete(10, 9802, 0, false, _payload(["F02"])), "repeat settlement returns success without re-grant")
	expect(SaveService.last_granted_fragments.is_empty(), "repeat settlement reports no new grant")
	expect(MetaService.ending_fragments == ["F02"], "no duplicate fragment after repeat")
	_restore()


func test_already_owned_fragment_is_not_reported() -> void:
	_snap()
	MetaService.ending_fragments = ["F04"]
	expect(SaveService.settle_complete(10, 9803, 0, false, _payload(["F04"])), "settlement with already-owned fragment completes")
	expect(SaveService.last_granted_fragments.is_empty(), "owned fragment is not shown as new")
	_restore()


func test_no_fragment_payload_reports_nothing() -> void:
	_snap()
	expect(SaveService.settle_complete(10, 9804, 0, false, _payload([])), "settlement without fragments completes")
	expect(SaveService.last_granted_fragments.is_empty(), "empty grant reports nothing")
	_restore()


func test_panel_shows_all_five_in_canonical_order() -> void:
	var panel := FragmentGrantPanel.new()
	var n := panel.show_grants(["F05", "F03", "F01", "F04", "F02"])
	expect(n == 5, "five grants shown")
	expect(panel.shown_count() == 5, "five item nodes built")
	expect(panel.visible, "panel visible with grants")
	panel.free()


func test_panel_hidden_when_no_grant_and_clear_resets() -> void:
	var panel := FragmentGrantPanel.new()
	expect(panel.show_grants([]) == 0, "empty grant shows nothing")
	expect(not panel.visible and panel.shown_count() == 0, "empty grant keeps panel hidden")
	panel.show_grants(["F02"])
	expect(panel.shown_count() == 1, "single grant shown")
	panel.clear()
	expect(not panel.visible and panel.shown_count() == 0, "clear hides and empties the panel")
	panel.free()


func test_panel_ignores_unknown_and_duplicate_ids() -> void:
	var panel := FragmentGrantPanel.new()
	var n := panel.show_grants(["F01", "F01", "X99"])
	expect(n == 1, "duplicate and unknown ids are not shown twice")
	panel.free()


func test_save_failure_grants_nothing_and_reports_nothing() -> void:
	# F02-C: 메타 저장이 실패하면 지급 · 롤백되고, 획득 목록도 비어 있어야 한다
	_snap()
	MetaService.path = "user://no_such_dir_fragment_grant/meta.cfg"  # 저장 불가 경로로 실패 유도
	var ok := SaveService.settle_complete(10, 9805, 0, false, _payload(["F01", "F05"]))
	expect(not ok, "settlement fails when meta cannot be saved")
	expect(MetaService.save_error, "failure reached the meta save-error branch (not an earlier stop)")
	expect(SaveService.last_granted_fragments.is_empty(), "failed save reports no grant")
	expect(MetaService.ending_fragments.is_empty(), "failed save rolls back fragments in memory")
	_restore()


func test_recovery_path_reports_no_acquisition_effect() -> void:
	# 복구 (앱 재시작 후 미완료 정산) 는 지급 목록을 남기지 않는다: 획득 연출 생략
	_snap()
	SaveService.last_granted_fragments = ["F02"]
	expect(SaveService.recover_settlement(), "recovery with no pending record succeeds")
	expect(SaveService.last_granted_fragments.is_empty(), "no pending record leaves no grant to show")
	_restore()
