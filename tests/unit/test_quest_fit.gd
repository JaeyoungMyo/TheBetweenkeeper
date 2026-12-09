# 요청 시작 판정 (BR-R03): 던전 끝나기 전에 요청이 끝날 수 있을 때만 시작
extends TestBase


func test_quest_fits_only_when_remaining_battles_cover_time_limit() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	flow.start(10, rng)
	var total := flow.battle_total
	flow.battle_index = 1  # 첫 전투 중 (남은 전투 = total - 1)
	var later := total - 1
	var at_start := DungeonFlow.BATTLE_SECONDS + float(later) * (DungeonFlow.BATTLE_GAP_SECONDS + DungeonFlow.BATTLE_SECONDS)  # 쉬는 시간도 요청 시간이 흐른다
	expect(flow.quest_fits(DungeonFlow.BATTLE_SECONDS, at_start), "exactly enough time fits")
	expect(not flow.quest_fits(DungeonFlow.BATTLE_SECONDS, at_start + 0.5), "one more second does not fit")
	# 마지막 전투에서는 남은 전투가 없어서 16초 제한 시간만 맞는다
	flow.battle_index = total
	expect(flow.quest_fits(DungeonFlow.BATTLE_SECONDS, DungeonFlow.BATTLE_SECONDS), "last battle fits 16 seconds")
	expect(not flow.quest_fits(DungeonFlow.BATTLE_SECONDS, DungeonFlow.BATTLE_SECONDS + 1.0), "last battle does not fit longer quests")


func test_quest_fit_is_monotone_in_remaining_battles() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	flow.start(5, rng)
	for limit in [20.0, 30.0, 36.0, 60.0]:
		var prev := false
		for i in range(flow.battle_total, 0, -1):
			flow.battle_index = i
			var ok := flow.quest_fits(DungeonFlow.BATTLE_SECONDS, limit)
			expect(not (prev and not ok), "fit never turns off as more battles remain (limit %s)" % limit)
			prev = ok
