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


## 저장 호환: 빵 제거 전 튜토리얼이 남긴 빵 도감 기록만 있어도 튜토리얼 전용 기록으로 본다
func test_legacy_tutorial_bread_codex_is_not_progress() -> void:
	var route = load(ROUTE)
	expect(route.meta_is_progress(0, 0, ["bread"], [], [], []) == false, "legacy tutorial bread codex is not play history")
	expect(route.meta_is_progress(0, 0, ["bread", "jam"], [], [], []) == true, "a non-tutorial codex item is play history")


## TUT-PLAY-01-02-R03: 튜토리얼만 완료한 신규 사용자. 튜토리얼 실습이 실제로 남기는 도감 기록 (MetaService.record_item) 을 그대로 만든다.
func test_tutorial_only_codex_records_keep_new_user_prologue() -> void:
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	var tut = load("res://scripts/storage/tutorial_storage.gd")
	var original_path: String = meta.path
	var snap := {"points": meta.points, "rebirths": meta.rebirths, "items": meta.codex_items.duplicate(), "skills": meta.codex_skills.duplicate(), "augments": meta.codex_augments.duplicate(), "scrolls": meta.codex_scrolls.duplicate()}
	meta.path = "user://test_r03_meta.cfg"
	meta.reset_all()
	for id in tut.TUTORIAL_IDS:
		meta.record_item(id)
	var route = load(ROUTE)
	expect(not meta.codex_items.is_empty(), "tutorial pickups recorded in codex")
	var progress: bool = route.meta_is_progress(int(meta.points), int(meta.rebirths), meta.codex_items, meta.codex_skills, meta.codex_augments, meta.codex_scrolls)
	expect(progress == false, "tutorial-only codex is not play history")
	var r: Dictionary = route.judge({"save": false, "settlement": false, "meta": progress, "tutorial": true, "seen": false})
	expect(r["first"] == true and r["prologue"] == true and r["tutorial"] == false, "tutorial-only new user -> unseen prologue, then game")
	meta.record_item("dagger_real_player_item")
	var progress2: bool = route.meta_is_progress(int(meta.points), int(meta.rebirths), meta.codex_items, meta.codex_skills, meta.codex_augments, meta.codex_scrolls)
	expect(progress2 == true, "non-tutorial codex item -> existing user")
	meta.points = 5
	expect(route.meta_is_progress(5, 0, [], [], [], []) == true, "points -> existing user")
	meta.path = original_path
	meta.points = snap["points"]
	meta.rebirths = snap["rebirths"]
	meta.codex_items = snap["items"]
	meta.codex_skills = snap["skills"]
	meta.codex_augments = snap["augments"]
	meta.codex_scrolls = snap["scrolls"]


## 완전 초기화 (디버그 메뉴) 가 테스트 모드 안에서 눌려도 도감이 실제로 비워지고 되돌아오지 않는지 확인 (R04)
func test_full_reset_clears_codex_even_inside_debug_play() -> void:
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	var dbg = load("res://scripts/ui/debug_play.gd")
	var original_path: String = meta.path
	var snap := {"items": meta.codex_items.duplicate(), "points": meta.points}
	meta.path = "user://test_r04_meta.cfg"
	meta.reset_all()
	meta.record_item("bread")
	expect(meta.save_meta(), "codex saved to test file")
	dbg.enter()
	# 디버그 메뉴 완전 초기화와 같은 순서: 테스트 모드 종료 → 초기화
	dbg.end()
	meta.reset_all()
	expect(meta.codex_items.is_empty(), "memory codex cleared")
	meta.load_meta()
	expect(meta.codex_items.is_empty(), "codex not restored after reset in debug play")
	meta.path = original_path
	meta.codex_items = snap["items"]
	meta.points = snap["points"]
