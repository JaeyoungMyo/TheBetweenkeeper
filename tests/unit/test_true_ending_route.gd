# 멀티 엔딩 5-3a: 진엔딩 분기 · 이어하기 복구 경로 (순수 판정). 실제 연결 스위치는 ENTRY_ENABLED 로 따른다
extends TestBase

const ALL_H := ["N00", "H01", "H02", "H03", "H04", "H05"]


func test_route_is_normal_while_entry_is_off() -> void:
	expect(TrueEnding.route_clear(ALL_H, "clear", false, false) == "NORMAL", "eligible but entry off -> normal D10")


func test_route_intro_when_eligible_and_entry_on() -> void:
	expect(TrueEnding.route_clear(ALL_H, "clear", false, true) == "INTRO", "eligible at D10 clear -> intro")


func test_route_normal_when_not_eligible() -> void:
	expect(TrueEnding.route_clear(["N00", "H01", "H02", "H03", "H04"], "clear", false, true) == "NORMAL", "missing H05 -> normal")
	expect(TrueEnding.route_clear(["H01", "H02", "H03", "H04", "H05"], "clear", false, true) == "NORMAL", "missing N00 -> normal")
	expect(TrueEnding.route_clear(ALL_H + ["T00"], "clear", false, true) == "NORMAL", "T00 already owned -> normal")
	expect(TrueEnding.route_clear(ALL_H, "clear", true, true) == "NORMAL", "debug play never enters")
	expect(TrueEnding.route_clear(ALL_H, "gameover", false, true) == "NORMAL", "game over never enters")


func test_resume_kind_maps_only_true_points() -> void:
	expect(TrueEnding.resume_kind(TrueEnding.POINT_INTRO) == "intro", "intro point -> intro")
	expect(TrueEnding.resume_kind(TrueEnding.POINT_REQUEST) == "request", "request point -> request")
	expect(TrueEnding.resume_kind("ending_choice") == "", "normal points untouched")
	expect(TrueEnding.resume_kind("dungeon_clear") == "", "village point untouched")
