# ADD01: 긴급 요청은 몬스터와 마주친 전투 중에만 (이동 · 휴식 · 판매 중에는 보류)
extends TestBase

const AT := DungeonFlow.ENCOUNTER_SECONDS


## 던전 no 를 시작하고 요청을 채울 물건을 넉넉히 둔다
func _start(no: int) -> DungeonFlow:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	DungeonManager.no_failures = true
	DungeonManager.start_dungeon(no)
	var ids := [DungeonRules.potion_for(no), "wooden_sword", "leather_armor", "iron_sword", "traveler_bread"]
	for id in ids:
		for i in 12:
			ItemManager.create_item(load("res://data/items/%s.tres" % id), 0).state = ItemInstance.State.STORED
	return DungeonManager.flow


func _end() -> void:
	DungeonManager.reset_run()
	DungeonManager.no_failures = false
	ItemManager.reset_run()


## index 번째 전투를 시작한다
func _battle(index: int) -> void:
	DungeonManager.flow.state = DungeonFlow.State.READY
	DungeonManager.flow.battle_index = index - 1
	DungeonManager.start_battle()


func _spec() -> Dictionary:
	return DungeonManager.flow.quest_spec()


func test_request_waits_for_the_encounter() -> void:
	_start(1)
	_battle(2)  # 던전 1 의 고정 요청 전투
	expect(not DungeonManager.quests.is_active() and DungeonManager.held_requests == 1, "Q01: walking up to the monster, no request yet")
	DungeonManager.battle_tick(AT - 0.01)
	expect(not DungeonManager.quests.is_active(), "Q01: still approaching")
	DungeonManager.battle_tick(AT)
	expect(DungeonManager.quests.is_active() and DungeonManager.held_requests == 0, "Q02: fighting, the request appears")
	DungeonManager.battle_tick(AT + 1.0)
	expect(DungeonManager.quests.pending.is_empty(), "Q06: not issued twice")
	_end()


func test_boss_request_during_the_boss_battle_only() -> void:
	var flow := _start(3)
	flow.quest_battles.clear()
	_battle(flow.battle_total)
	DungeonManager.battle_tick(AT)
	expect(not DungeonManager.quests.is_active(), "boss requests keep their own times")
	DungeonManager.battle_tick(2.5)
	expect(DungeonManager.quests.is_active() and flow.is_boss_battle(), "Q03: boss battle request")
	_end()


func test_nothing_outside_battle_and_pending_resumes_in_battle() -> void:
	var flow := _start(2)
	flow.quest_battles.clear()
	DungeonManager.quests.pending.append(_spec())
	for state in [DungeonFlow.State.READY, DungeonFlow.State.SLEEP, DungeonFlow.State.VILLAGE_HANDOFF]:
		flow.state = state
		DungeonManager.battle_tick(10.0)
		DungeonManager._try_pending()
		expect(not DungeonManager.quests.is_active() and DungeonManager.quests.pending.size() == 1, "Q04: held outside battle (state %d)" % state)
	_battle(2)
	DungeonManager._try_pending()
	expect(not DungeonManager.quests.is_active(), "Q05: not while approaching")
	DungeonManager.battle_tick(AT)
	expect(DungeonManager.quests.is_active() and DungeonManager.quests.pending.is_empty(), "Q05: held request starts at the next encounter")
	_end()


func test_success_resumes_and_failure_keeps_the_penalty() -> void:
	var flow := _start(2)
	flow.quest_battles = [2, 2] as Array[int]
	_battle(2)
	DungeonManager.battle_tick(AT)
	expect(DungeonManager.quests.is_active() and DungeonManager.quests.pending.size() == 1, "Q06: two due, one active and one queued")
	DungeonManager.debug_force_quest("success")
	expect(DungeonManager.quests.is_active() and DungeonManager.quests.pending.is_empty(), "Q07: the queued one follows in the same fight")
	var falls := [0]
	var count := func(_n: int) -> void: falls[0] += 1
	DungeonManager.hero_collapsed.connect(count)
	DungeonManager.debug_force_quest("failed")
	DungeonManager.hero_collapsed.disconnect(count)
	expect(falls[0] == 1 and DungeonManager.failures.count == 1 and not DungeonManager.quests.is_active(), "Q08: one fall, then the fight goes on")
	expect(flow.state == DungeonFlow.State.IN_BATTLE, "still the same battle")
	_end()


func test_held_requests_survive_and_are_cleared() -> void:
	var flow := _start(2)
	flow.quest_battles = [1] as Array[int]
	_battle(1)
	DungeonManager.finish_battle()  # 마주치기 전에 끝난 전투 (F1 단계 진행)
	expect(DungeonManager.held_requests == 1 and not DungeonManager.quests.is_active(), "Q05: not lost")
	_battle(2)
	DungeonManager.battle_tick(AT)
	expect(DungeonManager.quests.is_active() and DungeonManager.held_requests == 0, "Q05: starts in the next fight")
	DungeonManager.debug_force_quest("success")
	DungeonManager.held_requests = 1
	_battle(flow.battle_total)
	expect(DungeonManager.held_requests == 0, "Q09: boss battle drops normal requests")
	DungeonManager.held_requests = 1
	DungeonManager.finish_battle()
	expect(DungeonManager.held_requests == 0, "Q09: dungeon end drops them")
	DungeonManager.held_requests = 1
	DungeonManager.start_dungeon(3)
	expect(DungeonManager.held_requests == 0, "Q09: new dungeon")
	DungeonManager.held_requests = 1
	DungeonManager.reset_run()
	expect(DungeonManager.held_requests == 0, "Q09: new run")
	_end()


func test_request_count_per_dungeon_is_unchanged() -> void:
	for no in range(1, 11):
		var flow := _start(no)
		var started := [0]
		var count := func() -> void: started[0] += 1
		DungeonManager.quest_started.connect(count)
		for index in range(1, flow.battle_total):
			if flow.midboss_battles.has(index):
				continue
			_battle(index)
			DungeonManager.battle_tick(AT)
			while DungeonManager.quests.is_active():
				DungeonManager.debug_force_quest("success")
			flow.finish_battle()
		DungeonManager.quest_started.disconnect(count)
		expect(started[0] == int(flow.config["quest_count"]), "Q10: dungeon %d requests %d / %d" % [no, started[0], int(flow.config["quest_count"])])
	_end()


func test_manual_and_tutorial_requests_are_not_delayed() -> void:
	var flow := _start(2)
	flow.quest_battles.clear()
	_battle(1)
	expect(DungeonManager.debug_spawn_quest() == "" and DungeonManager.quests.is_active(), "Q12: debug request right away")
	DungeonManager.debug_force_quest("success")
	flow.state = DungeonFlow.State.READY
	DungeonManager.spawn_quest_now(_spec())  # 튜토리얼 실습 요청
	expect(DungeonManager.quests.is_active(), "Q11: tutorial request path unchanged")
	_end()
