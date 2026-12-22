# 디버그 던전 시간 제어 (DebugClock) 상태 규칙: 기본 정지, 자동 이벤트 기본 끔, 일반 던전은 항상 꺼짐, 종료 시 일반 값 복귀.
extends TestBase


func test_default_inactive_outside_debug() -> void:
	DebugClock.exit()
	expect(not DebugClock.frozen(), "normal dungeon is never frozen")
	expect(not DebugClock.auto_blocked(), "normal dungeon never blocks auto events")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다


func test_enter_starts_frozen_with_auto_off() -> void:
	DebugClock.enter()
	if not OS.is_debug_build():
		return  # 출시 빌드에서는 켜지지 않는다 (확인은 디버그 빌드에서만)
	expect(DebugClock.active, "debug dungeon turns the clock control on")
	expect(DebugClock.held, "debug dungeon starts held (정지 기본)")
	expect(not DebugClock.auto_events, "auto events default off")
	expect(DebugClock.frozen(), "held clock is frozen")
	expect(DebugClock.auto_blocked(), "held blocks auto events")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다


func test_resume_without_auto_still_blocks_auto_events() -> void:
	DebugClock.enter()
	expect(DebugClock.active or not OS.is_debug_build(), "debug clock can be entered in a debug build")
	if not DebugClock.active:
		return
	DebugClock.set_held(false)
	expect(not DebugClock.frozen(), "resumed clock is not frozen")
	expect(DebugClock.auto_blocked(), "resume with auto off still blocks auto events")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다


func test_resume_with_auto_allows_everything() -> void:
	DebugClock.enter()
	expect(DebugClock.active or not OS.is_debug_build(), "debug clock can be entered in a debug build")
	if not DebugClock.active:
		return
	DebugClock.set_held(false)
	DebugClock.auto_events = true
	expect(not DebugClock.frozen(), "resumed clock runs")
	expect(not DebugClock.auto_blocked(), "resume with auto on allows auto events")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다


func test_hold_again_refreezes() -> void:
	DebugClock.enter()
	expect(DebugClock.active or not OS.is_debug_build(), "debug clock can be entered in a debug build")
	if not DebugClock.active:
		return
	DebugClock.set_held(false)
	DebugClock.auto_events = true
	DebugClock.set_held(true)
	expect(DebugClock.frozen(), "pausing again freezes")
	expect(DebugClock.auto_blocked(), "pausing again blocks auto events even with auto on")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다


func test_exit_restores_normal_values() -> void:
	DebugClock.enter()
	DebugClock.set_held(false)
	DebugClock.auto_events = true
	DebugClock.exit()
	expect(not DebugClock.active and not DebugClock.held and not DebugClock.auto_events, "exit resets all clock flags")
	expect(not DebugClock.frozen() and not DebugClock.auto_blocked(), "after exit the normal dungeon runs")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다


func test_time_stopped_follows_debug_hold() -> void:
	DebugClock.enter()
	expect(DebugClock.active or not OS.is_debug_build(), "debug clock can be entered in a debug build")
	if not DebugClock.active:
		return
	var dm = Engine.get_main_loop().root.get_node("DungeonManager")
	dm.stop_left = 0.0  # 다른 테스트가 남긴 시간 정지 (스킬) 와 섞이지 않게 한다
	expect(dm.time_stopped(), "held debug dungeon stops the dungeon clock")
	DebugClock.set_held(false)
	expect(not dm.time_stopped(), "resumed debug dungeon lets the clock run")
	DebugClock.exit()  # 다음 테스트로 상태가 새지 않게 되돌린다
