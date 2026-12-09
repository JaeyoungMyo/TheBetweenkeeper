# 요청 시작 판정 (BR-R03, 0.9.0): 요청 중에는 전투 · 쉬는 시간이 멈추므로, 일반 요청은 보스전 앞 전투면 언제든 낼 수 있다
extends TestBase


func test_regular_quests_any_battle_before_the_boss() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	flow.start(10, rng)
	var total := flow.battle_total
	expect(flow.quest_last_battle() == total - 1, "last regular quest battle = the one before the boss")
	for i in range(1, total):
		flow.battle_index = i
		expect(flow.can_start_regular_quest() == not flow.midboss_battles.has(i), "battle %d: regular quest unless a mid-boss (%s)" % [i, str(flow.midboss_battles)])
	flow.battle_index = total
	expect(not flow.can_start_regular_quest(), "no regular quest in the boss battle")


func test_long_time_limit_does_not_drop_quests() -> void:
	# 제한 시간이 길어도 (스킬 · 증강) 요청 수가 줄지 않는다: 시간이 멈추므로 겹치지 않는다
	var saved := MetaService.levels.duplicate()
	MetaService.levels["time_bonus"] = 3
	var rng := RandomNumberGenerator.new()
	for no in range(2, 11):
		rng.seed = no
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		expect(flow.quest_battles.size() == mini(int(flow.config["quest_count"]), flow.battle_total - 1), "dungeon %d: all quests placed with a 35 s limit (%s)" % [no, str(flow.quest_battles)])
	MetaService.levels = saved


func test_boss_start_drops_waiting_regular_quests() -> void:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	DungeonManager.start_dungeon(5)
	DungeonManager.flow.quest_battles.clear()
	DungeonManager.quests.pending.append(DungeonManager.flow.quest_spec())
	while true:
		DungeonManager.start_battle()
		if DungeonManager.flow.is_boss_battle():
			break
		DungeonManager.flow.finish_battle()
	expect(DungeonManager.quests.pending.is_empty(), "waiting regular quests are dropped when the boss starts")
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()
