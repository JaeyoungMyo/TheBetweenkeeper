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
	DungeonManager.intake_ready.emit(3, ["battle_hammer", "battle_hammer", "battle_hammer"])  # 지정 입고 (전투 종료 입고와 같은 신호)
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


func test_d01_player_cooldowns_run_while_debug_clock_held() -> void:
	_start_debug_room()
	expect(DungeonManager.time_stopped(), "debug hold stops the dungeon clock")
	expect(not DungeonManager.player_cooldown_frozen(), "debug hold does not freeze player cooldowns (D01)")
	_stop_debug_room()


func test_d06_request_clock_runs_alone_while_dungeon_held() -> void:
	_start_debug_room()
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	DungeonManager.debug_spawn_quest()
	var q := DungeonManager.quests.quest
	ui._battle_len = 30.0
	ui._battle_timer = 30.0
	var left: float = q.remaining
	_run_frames(10, 0.1)
	expect(is_equal_approx(q.remaining, left), "request frozen when only dungeon is held")
	DebugClock.quest_clock = true
	_run_frames(10, 0.1)
	expect(q.remaining < left, "request timer runs with quest clock on (%.2f -> %.2f)" % [left, q.remaining])
	expect(is_equal_approx(ui._battle_timer, 30.0), "dungeon battle clock still frozen with quest clock on")
	_stop_debug_room()


func test_d03_direct_entry_boss_and_rest() -> void:
	_start_debug_room()
	DungeonManager.flow.state = DungeonFlow.State.READY
	var r := ui.debug_enter("boss")
	expect(r == "", "boss direct entry accepted (%s)" % r)
	expect(DungeonManager.flow.state == DungeonFlow.State.IN_BATTLE and DungeonManager.flow.is_boss_battle(), "direct entry starts the boss battle")
	DungeonManager.flow.state = DungeonFlow.State.READY  # 보스전 뒤 완료 상태를 대기로 맞춘다 (휴식 진입 전제)
	var rest := ui.debug_enter("rest")
	expect(rest == "" and DungeonManager.flow.state == DungeonFlow.State.SLEEP, "rest direct entry starts sleep (ret=%s state=%s)" % [rest, str(DungeonManager.flow.state)])
	DungeonManager.flow.wake_up()
	_run_frames(1, 0.1)
	expect(DungeonManager.flow.state == DungeonFlow.State.VILLAGE_HANDOFF, "manual wake leaves sleep even while held")
	_stop_debug_room()


func test_d05_gameover_path_sets_run_state() -> void:
	_start_debug_room()
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	var r := ui.debug_end("gameover")
	expect(r == "" and DungeonManager.flow.state == DungeonFlow.State.GAME_OVER, "gameover goes through the real game-over state")
	_stop_debug_room()


func test_qa01_village_sale_timer_follows_auto_events() -> void:
	_start_debug_room()
	ui._open_village()
	var v = ui.village
	expect(v.state == VillageFlow.State.SELL, "village sale is open (state %s)" % str(v.state))
	v.time_left = 10.0
	_run_frames(20, 0.5)  # 정지 · 자동 끔: 차감 없음
	expect(v.state == VillageFlow.State.SELL and is_equal_approx(v.time_left, 10.0), "held + auto off: sale timer frozen (left %.2f)" % v.time_left)
	DebugClock.set_held(false)
	_run_frames(4, 0.5)  # 재개 + 자동 끔: 여전히 차감 없음
	expect(v.state == VillageFlow.State.SELL and is_equal_approx(v.time_left, 10.0), "resumed + auto off: sale timer still frozen (left %.2f)" % v.time_left)
	DebugClock.auto_events = true
	_run_frames(4, 0.5)  # 재개 + 자동 켬: 정상 차감
	expect(v.time_left < 10.0, "resumed + auto on: sale timer counts down (left %.2f)" % v.time_left)
	v.time_left = 0.5
	_run_frames(2, 0.5)  # 자동 켬: 시간이 다 되면 자동 종료 허용
	expect(v.state != VillageFlow.State.SELL, "resumed + auto on: sale ends automatically at zero")
	_stop_debug_room()


## R03 Q01: 정지 · 자동 OFF 에서 마을 방문 (F1) 은 재개 없이 판매 화면에 들어간다
func test_r03_q01_village_visit_opens_while_held_and_auto_off() -> void:
	_start_debug_room()
	expect(DebugClock.frozen() and not DebugClock.auto_events, "start: held + auto off")
	ui._on_village_visit()
	_run_frames(8, 0.5)  # 방문 연출 2.5초 뒤 판매 창
	expect(ui._village_active, "visit opens the village sale while held + auto off")
	_stop_debug_room()


## R03 Q03: 정지 · 자동 OFF 에서 Enter 로 판매를 끝내면 패널이 닫히고 자동 진행이 없다
func test_r03_q03_enter_end_cleans_panel_while_held_auto_off() -> void:
	_start_debug_room()
	ui._open_village()
	expect(ui._village_active and ui.village.state == VillageFlow.State.SELL, "sale open with list")
	ui._on_village_end_pressed()  # 시간 보내기 버튼 과 같은 종료 경로
	_run_frames(4, 0.5)
	expect(not ui._village_active, "button end cleans the village panel while held + auto off (active=%s)" % str(ui._village_active))
	expect(DebugClock.frozen(), "end keeps the clock held")
	_stop_debug_room()


## R03 Q03/Q10: 정지 · 자동 OFF 에서 판매 종료 후 다음 전투 · 시작 입고가 강제되지 않고, 자동 ON 때만 진행한다
func test_r03_q03_end_does_not_force_next_battle_while_auto_off() -> void:
	_start_debug_room()
	ui._open_village()
	ui._on_village_end_pressed()
	_run_frames(4, 0.5)
	expect(not ui._village_active, "panel closed after manual end")
	expect(DungeonManager.flow.state == DungeonFlow.State.READY, "no battle forced after end (state %s)" % str(DungeonManager.flow.state))
	expect(ui._start_kit_pending, "start intake deferred while auto off")
	DebugClock.set_held(false)
	DebugClock.auto_events = true
	_run_frames(2, 0.5)
	expect(DungeonManager.flow.state == DungeonFlow.State.IN_BATTLE, "auto on: next battle starts (state %s)" % str(DungeonManager.flow.state))
	expect(not ui._start_kit_pending, "start intake ran once")
	_stop_debug_room()
