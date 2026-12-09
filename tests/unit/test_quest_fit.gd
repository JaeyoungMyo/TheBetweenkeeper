# 요청 시작 판정 (BR-R03): 던전 끝나기 전에 요청이 끝날 수 있을 때만 시작
extends TestBase


func test_quest_fits_only_when_remaining_battles_cover_time_limit() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	flow.start(10, rng)
	var total := flow.battle_total
	flow.battle_index = 1  # 첫 전투 중
	# 일반 요청은 보스전 (마지막 전투) 이 시작되기 전에 끝나야 한다 (0.8.0): 보스전 전 남은 일반 전투 + 쉬는 시간
	var later := total - 2
	var at_start := DungeonFlow.BATTLE_SECONDS + float(later) * (DungeonFlow.BATTLE_GAP_SECONDS + DungeonFlow.BATTLE_SECONDS) + DungeonFlow.BATTLE_GAP_SECONDS
	expect(flow.quest_fits(DungeonFlow.BATTLE_SECONDS, at_start), "exactly enough time fits")
	expect(not flow.quest_fits(DungeonFlow.BATTLE_SECONDS, at_start + 0.5), "one more second does not fit")
	# 보스전 바로 앞 전투: 그 전투 16초 + 쉬는 4초 = 20초까지 맞는다
	flow.battle_index = total - 1
	expect(flow.quest_fits(DungeonFlow.BATTLE_SECONDS, 20.0), "battle before the boss fits 20 seconds")
	expect(not flow.quest_fits(DungeonFlow.BATTLE_SECONDS, 21.0), "and no longer")
	# 보스전에서는 일반 요청을 내지 않는다
	flow.battle_index = total
	expect(not flow.quest_fits(DungeonFlow.BATTLE_SECONDS, 1.0), "no regular quest in the boss battle")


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
