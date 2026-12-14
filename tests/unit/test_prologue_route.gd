# 최초 새 게임 판정 (P-04): 기존 흔적 신호, 프롤로그 표시 저장, 종료 사유별 처리
extends TestBase

const ROUTE := "res://scripts/prologue/prologue_route.gd"
const HOST := "res://scripts/prologue/prologue_host.gd"


func _save():
	return Engine.get_main_loop().root.get_node("SaveService")


func test_empty_trace_is_first_run_with_prologue() -> void:
	var r: Dictionary = load(ROUTE).judge({})
	expect(r["first"] == true and r["prologue"] == true, "no traces -> first run with prologue")


func test_each_progress_trace_marks_existing_user() -> void:
	for key in ["save", "settlement", "tutorial", "meta"]:
		var r: Dictionary = load(ROUTE).judge({key: true})
		expect(r["first"] == false and r["prologue"] == false, "trace %s -> existing user" % key)


func test_seen_flag_alone_skips_prologue_but_keeps_tutorial_auto() -> void:
	var r: Dictionary = load(ROUTE).judge({"seen": true})
	expect(r["first"] == true, "seen flag is not a progress trace")
	expect(r["prologue"] == false, "already watched -> no prologue")


func test_missing_keys_are_not_treated_as_new_user_when_traces_exist() -> void:
	var r: Dictionary = load(ROUTE).judge({"save": true})
	expect(r["first"] == false, "a single trace decides existing user even with other keys missing")


func test_completed_and_skipped_mark_seen_error_does_not() -> void:
	var h = load(HOST)
	expect(h.next_action("completed")["mark_seen"] == true, "completed marks seen")
	expect(h.next_action("skipped")["mark_seen"] == true, "skipped marks seen")
	var err: Dictionary = h.next_action("error")
	expect(err["mark_seen"] == false and err["log"] != "", "error is logged and not marked")
	expect(h.next_action("weird")["mark_seen"] == false, "unknown reason is not a completion")


func test_prologue_seen_flag_round_trip_is_independent_of_tutorial() -> void:
	var s = _save()
	expect(s.mark_prologue_seen(), "write succeeds")
	expect(s.prologue_seen_saved(), "seen flag reads back")
	s.clear_tutorial_done()
	expect(s.prologue_seen_saved(), "clearing tutorial done does not clear prologue seen")
	expect(not s.tutorial_done_saved(), "tutorial flag stays independent")
