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
	for key in ["save", "settlement", "meta"]:
		var r: Dictionary = load(ROUTE).judge({key: true})
		expect(r["first"] == false and r["prologue"] == false and r["tutorial"] == false, "trace %s -> existing user" % key)


## T09 확정 정책 표: 프롤로그 시청 기록과 튜토리얼 완료 기록은 독립이다
func test_policy_table_combinations() -> void:
	var route = load(ROUTE)
	var none: Dictionary = route.judge({})
	expect(none["prologue"] == true and none["tutorial"] == true, "no seen, no tutorial -> prologue, tutorial, dungeon 1")
	var tut_only: Dictionary = route.judge({"tutorial": true})
	expect(tut_only["prologue"] == true and tut_only["tutorial"] == false, "no seen, tutorial done -> prologue, dungeon 1")
	var seen_only: Dictionary = route.judge({"seen": true})
	expect(seen_only["prologue"] == false and seen_only["tutorial"] == true, "seen, no tutorial -> tutorial, dungeon 1")
	var both: Dictionary = route.judge({"seen": true, "tutorial": true})
	expect(both["prologue"] == false and both["tutorial"] == false and both["first"] == true, "seen and tutorial done -> dungeon 1 direct")


func test_after_prologue_scene_follows_tutorial_record() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_t09_settings.cfg"
	save.clear_tutorial_done()
	expect(load(ROUTE).after_prologue_scene() == load(ROUTE).TUTORIAL_SCENE, "no tutorial record -> tutorial after prologue")
	save.mark_tutorial_done()
	expect(load(ROUTE).after_prologue_scene() == load(ROUTE).GAME_SCENE, "tutorial record -> dungeon 1 after prologue")
	save.settings_path = original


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


## 디버그 완전 초기화 (0.19.12): 프롤로그 시청 기록을 지우면 다음 새 게임에서 프롤로그가 다시 나온다
func test_clear_prologue_seen_makes_prologue_play_again() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_clear_seen_settings.cfg"
	save.mark_prologue_seen()
	expect(load(ROUTE).judge({"seen": save.prologue_seen_saved()})["prologue"] == false, "watched -> no prologue")
	save.clear_prologue_seen()
	expect(load(ROUTE).judge({"seen": save.prologue_seen_saved()})["prologue"] == true, "after full reset -> prologue plays again")
	save.settings_path = original
