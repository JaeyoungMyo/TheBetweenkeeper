# 디버그 던전 시간 정지 · 수동 입고 · 요청 (DEBUG-DUNGEON-01) 실제 씬 통합 검증.
# 실제 게임 씬 (game.tscn, 디버그 던전 설정) 을 띄우고 던전 화면의 _process 를 프레임 단위로 직접 돌린다.
# T01 (60초 정지), T03 (수동 입고), T04 (요청 중복 차단 · 연출), T05 (재개 · 자동 이벤트 게이트) 를 확인한다.
extends TestBase

var room: StorageRoom
var ui: DungeonUi


func _start_debug_room() -> void:
	DebugPlay.enter()
	DebugClock.enter()
	GameSession.continue_requested = false
	GameSession.debug_dungeon = true
	room = load("res://scenes/game/game.tscn").instantiate()
	Engine.get_main_loop().root.add_child(room)
	ui = room.find_child("DungeonUi", true, false) as DungeonUi


func _stop_debug_room() -> void:
	if room != null and is_instance_valid(room):
		room.free()
	room = null
	ui = null
	DebugPlay.end()


## 던전 화면을 delta 씩 n 번 돌린다 (실제 게임 루프와 같은 _process 경로)
func _run_frames(n: int, delta: float) -> void:
	for i in n:
		ui._process(delta)
		DungeonManager._process(delta)


func test_t01_held_clock_no_auto_events_for_60s() -> void:
	_start_debug_room()
	var flow := DungeonManager.flow
	var battle := flow.battle_index
	var state := flow.state
	var items := ItemManager.items.size()
	expect(DebugClock.frozen(), "debug dungeon starts frozen")
	_run_frames(600, 0.1)  # 60초
	expect(flow.battle_index == battle, "no automatic battle progress in 60s (%d)" % flow.battle_index)
	expect(flow.state == state, "no automatic state change in 60s (%s)" % str(flow.state))
	expect(ItemManager.items.size() == items, "no automatic intake in 60s")
	expect(not DungeonManager.quests.is_active(), "no automatic request in 60s")
	_stop_debug_room()


func test_t03_manual_intake_adds_items_through_real_path() -> void:
	_start_debug_room()
	var before := ItemManager.items.size()
	DungeonManager.intake_ready.emit(3, ["axe", "axe", "axe"])  # 지정 입고 (전투 종료 입고와 같은 신호)
	expect(ItemManager.items.size() >= before + 3, "fixed intake adds at least 3 items (%d -> %d)" % [before, ItemManager.items.size()])
	_stop_debug_room()


func test_t04_urgent_request_block_and_forced_result() -> void:
	_start_debug_room()
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	var first := DungeonManager.debug_spawn_quest()
	expect(first == "", "urgent request starts during battle (%s)" % first)
	expect(DungeonManager.quests.is_active(), "request is active")
	var dup := DungeonManager.debug_spawn_quest()
	expect(dup != "", "duplicate urgent request blocked with reason")
	var fail := DungeonManager.debug_force_quest("failed")
	expect(fail == "" and not DungeonManager.quests.is_active(), "forced failure ends the request")
	DungeonManager.debug_spawn_quest()
	var ok := DungeonManager.debug_force_quest("success")
	expect(ok == "" and not DungeonManager.quests.is_active(), "forced success ends the request")
	_stop_debug_room()


func test_t05_resume_without_auto_clamps_battle_timer_then_auto_on_finishes() -> void:
	_start_debug_room()
	var flow := DungeonManager.flow
	flow.state = DungeonFlow.State.IN_BATTLE
	DungeonManager.start_battle()
	ui._battle_len = 5.0
	ui._battle_timer = 5.0
	DebugClock.set_held(false)  # 재개, 자동 이벤트 끔
	_run_frames(100, 0.1)  # 10초 흐름
	expect(flow.state == DungeonFlow.State.IN_BATTLE, "auto off: battle end does not fire automatically")
	expect(ui._battle_timer == 0.0, "auto off: battle timer waits at zero")
	DebugClock.auto_events = true
	_run_frames(1, 0.1)
	expect(flow.state != DungeonFlow.State.IN_BATTLE, "auto on: battle end fires once (state %s)" % str(flow.state))
	_stop_debug_room()


func test_t05_urgent_request_timer_runs_on_resume() -> void:
	_start_debug_room()
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	DungeonManager.debug_spawn_quest()
	var q := DungeonManager.quests.quest
	var left := q.remaining
	_run_frames(10, 0.1)
	expect(is_equal_approx(q.remaining, left), "request timer frozen while held")
	DebugClock.set_held(false)
	_run_frames(10, 0.1)
	expect(q.remaining < left, "request timer runs on resume (%.2f -> %.2f)" % [left, q.remaining])
	_stop_debug_room()


func test_t10_normal_dungeon_clock_runs_and_no_debug_control() -> void:
	DebugPlay.end()
	DebugClock.exit()
	GameSession.continue_requested = false
	GameSession.debug_dungeon = false
	room = load("res://scenes/game/game.tscn").instantiate()
	Engine.get_main_loop().root.add_child(room)
	ui = room.find_child("DungeonUi", true, false) as DungeonUi
	expect(not DebugClock.frozen() and not DebugClock.auto_blocked(), "normal dungeon has no debug clock control")
	var flow := DungeonManager.flow
	flow.state = DungeonFlow.State.IN_BATTLE
	DungeonManager.start_battle()
	ui._battle_len = 5.0
	ui._battle_timer = 5.0
	_run_frames(10, 0.1)
	expect(ui._battle_timer < 5.0, "normal dungeon battle clock runs (%.2f)" % ui._battle_timer)
	_stop_debug_room()
