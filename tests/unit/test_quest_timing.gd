# 긴급 요청 시기 · 구성 (0.7.2 · 0.7.4): 요청은 1번째 전투부터 (0.7.4, 전에는 2번째), 요청 제한시간 스킬은 레벨당 +2.5초,
# 주문서는 요청 줄에 들어가지 않고, 물건이 모자라 미뤄 둔 요청은 다음 전투가 시작될 때 다시 본다
extends TestBase


func _item(id: int, path: String) -> ItemInstance:
	return ItemInstance.new(id, load("res://data/items/%s.tres" % path), 0)


func test_quests_can_start_from_the_first_battle() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	var seen_first := false
	for seed in 60:
		rng.seed = seed
		flow.start(5, rng)
		for b in flow.quest_battles:
			expect(b >= 1 and b <= flow.battle_total, "quest battle %d within 1..%d" % [b, flow.battle_total])
		if flow.quest_battles.has(1):
			seen_first = true
	expect(seen_first, "battle 1 is picked for some seeds")
	rng.seed = 1
	flow.start(1, rng)
	expect(flow.quest_battles == [1], "dungeon 1 fixed quest at battle 1")


func test_time_bonus_is_five_seconds_per_level() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	expect(is_equal_approx(float(cfg["quest_time_per_level"]), 5.0), "skills.json quest_time_per_level 5")
	var skill: Dictionary = (cfg["skills"] as Array).filter(func(s: Dictionary) -> bool: return s["id"] == "time_bonus")[0]
	expect(skill["effects"] == ["긴급 요청 제한 시간 +5초", "긴급 요청 제한 시간 +10초", "긴급 요청 제한 시간 +15초"], "effect text matches: %s" % str(skill["effects"]))


func test_dungeon_battles_and_quests_0_7_3() -> void:
	# 전투 수 고정 (1 · 2 = 3, 3 · 4 = 4, 5 · 6 = 5, 7 = 6, 8 = 7, 9 = 8, 10 = 9), 요청 제한 시간 20초 고정, 요청 수량 최대 7
	var battles := [3, 3, 4, 4, 5, 5, 6, 7, 8, 9]
	var rng := RandomNumberGenerator.new()
	for no in range(1, 11):
		var c := DungeonTable.get_config(no)
		expect(int(c["battle_min"]) == battles[no - 1] and int(c["battle_max"]) == battles[no - 1], "dungeon %d has %d battles" % [no, battles[no - 1]])
		expect(int(c["quest_time_limit_sec"]) == 20 and int(c["quest_quantity"]) <= 7, "dungeon %d: 20 s limit, at most 7 items" % no)
		var flow := DungeonFlow.new()
		rng.seed = no
		flow.start(no, rng)
		expect(is_equal_approx(float(flow.quest_spec()["time_limit"]), 20.0 + MetaService.quest_time_bonus() + EconomyManager.augment_bonus("quest_time_add")), "dungeon %d time limit is 20 s + bonuses" % no)
		expect(flow.quest_battles.size() == mini(int(c["quest_count"]), flow.quest_last_battle()) or no == 1, "dungeon %d: every configured quest gets a battle (%s)" % [no, str(flow.quest_battles)])
		for b in flow.quest_battles:
			expect(b >= 1 and b < flow.battle_total, "dungeon %d quest at battle %d fits before the end" % [no, b])
	var last := DungeonFlow.new()
	rng.seed = 3
	last.start(10, rng)
	expect(last.quest_battles.size() == 7, "dungeon 10: all 7 quests appear (%s)" % str(last.quest_battles))


func test_scroll_is_never_a_quest_line() -> void:
	var rng := RandomNumberGenerator.new()
	var items: Array = [_item(1, "potion_hp"), _item(2, "scroll"), _item(3, "scroll"), _item(4, "sword")]
	for trial in 40:
		rng.seed = trial
		var lines := QuestRules.build_lines_from_items(items, 3, rng, "potion_hp")
		var kinds := lines.map(func(l: Dictionary) -> String: return str(l["item_kind"]))
		expect(not kinds.has("scroll"), "scroll not requested (%s)" % str(kinds))


func test_deferred_quest_is_retried_when_a_battle_starts() -> void:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	DungeonManager.flow.start(2, rng)
	DungeonManager.flow.quest_battles.clear()
	DungeonManager.flow.battle_total = 5
	# 물약이 없어 요청을 만들 수 없다: 대기열에 남는다
	var r := DungeonManager.quests.spawn(DungeonManager.flow.quest_spec(), [], rng)
	expect(r["status"] == "queued" and DungeonManager.quests.pending.size() == 1, "no potion yet: quest waits")
	var p := ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0)
	p.state = ItemInstance.State.STORED
	# 던전 2 는 줄 최대 1 (line_max): 수량 3 을 회복약 한 줄로 채운다
	for i in 2:
		var more := ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0)
		more.state = ItemInstance.State.STORED
	DungeonManager.start_battle()
	expect(DungeonManager.quests.is_active(), "the waiting quest starts at the next battle")
	expect(DungeonManager.quests.pending.is_empty(), "queue emptied")
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()


func test_start_drop_kit_and_new_potion() -> void:
	# 던전 시작 때 먼저 던지는 아이템 (0.7.4): 던전 1 = 회복약 · 무기 · 방어구, 회복약 단계가 바뀌는 던전 4 · 7 = 새 회복약 1개
	expect(DungeonFlow.start_drop(1) == ["potion_hp", "sword", "armor"], "dungeon 1 start kit")
	expect(DungeonFlow.start_drop_count(1) == 5, "dungeon 1 throws 5 (kit 3 + 2 random)")
	expect(DungeonFlow.start_drop_count(4) == 1 and DungeonFlow.start_drop_count(2) == 0, "other dungeons: only the new potion")
	expect(DungeonFlow.start_drop(4) == ["potion_hp_m"] and DungeonFlow.start_drop(7) == ["potion_hp_l"], "new potion thrown when the tier changes")
	for no in [2, 3, 5, 6, 8, 9, 10]:
		expect(DungeonFlow.start_drop(no).is_empty(), "dungeon %d drops nothing at start" % no)


func test_dungeon_intake_grows_by_five() -> void:
	# 0.7.6: 던전 하나의 입고 평균 (보스 보너스 빼고) = 25 에서 던전 5 까지 약 5개씩, 0.8.0: 던전 6 부터는 약 8 ~ 10개씩 (후반을 가파르게)
	var totals: Array = []
	for no in range(1, 11):
		var c := DungeonTable.get_config(no)
		var avg := (float(c["intake_min"]) + float(c["intake_max"])) / 2.0
		var battles := int(c["battle_min"])
		var total := avg * battles
		if c.has("fixed_intake_battle1"):
			total = float((c["fixed_intake_battle1"] as Array).size()) + avg * (battles - 1)
		totals.append(total)
	expect(absf(totals[0] - 25.0) <= 1.0, "dungeon 1 is 25 (%s)" % str(totals))
	for i in range(1, 5):
		expect(totals[i] - totals[i - 1] >= 3.0 and totals[i] - totals[i - 1] <= 7.0, "dungeons 1-5 grow by about 5 (%s)" % str(totals))
	expect(totals[9] - totals[4] >= 40.0, "dungeons 6-10 grow faster: 5 -> 10 by 40+ (%s)" % str(totals))
	for i in range(1, totals.size()):
		expect(totals[i] > totals[i - 1], "intake grows every dungeon (%s)" % str(totals))


func test_quest_lines_respect_line_max() -> void:
	# 0.7.7: 요청 줄 수 (종류 수) 는 던전 설정 line_max 를 넘지 않는다
	var rng := RandomNumberGenerator.new()
	var items: Array = [_item(1, "potion_hp"), _item(2, "potion_hp"), _item(3, "sword"), _item(4, "sword"), _item(5, "dagger"), _item(6, "bow"), _item(7, "helmet"), _item(8, "armor")]
	for trial in 40:
		rng.seed = trial
		for lm in [1, 2, 3]:
			var lines := QuestRules.build_lines_from_items(items, 4 if lm > 1 else 2, rng, "potion_hp", lm)
			var total := 0
			for l: Dictionary in lines:
				total += int(l["required"])
			expect(not lines.is_empty() and lines.size() <= lm and total == (4 if lm > 1 else 2) and str(lines[0]["item_kind"]) == "potion_hp", "line_max %d: %s" % [lm, str(lines)])
	expect(QuestRules.build_lines_from_items(items, 5, rng, "potion_hp", 1).is_empty(), "not enough of one kind: the quest waits")


func test_quests_are_spaced_when_time_limit_is_long() -> void:
	# 0.7.7: 제한 시간이 20초를 넘으면 요청 사이를 띄워, 앞 요청과 겹쳐 대기열에서 버려지지 않는다
	var rng := RandomNumberGenerator.new()
	for seed in 30:
		rng.seed = seed
		var picks := DungeonRules.spawn_battles_spaced(8, 7, rng, 1, 2)
		expect(picks.size() == 4, "8 battles with spacing 2 fit 4 quests (%s)" % str(picks))
		for i in range(1, picks.size()):
			expect(picks[i] - picks[i - 1] >= 2, "spaced by 2 (%s)" % str(picks))
		expect(picks[0] >= 1 and picks[-1] <= 8, "within range (%s)" % str(picks))
	rng.seed = 1
	expect(DungeonRules.spawn_battles_spaced(8, 7, rng, 1, 1).size() == 7, "20 s limit: all 7 quests fit")


func test_boss_battle_is_the_last_battle() -> void:
	# 0.8.0 보스전: 마지막 전투, 60초 (0.8.1), 짧은 요청 (1 ~ 2개, 10초) 2 ~ 3번이 겹치지 않게, 끝나면 입고 1.5배
	var rng := RandomNumberGenerator.new()
	for no in range(1, 11):
		rng.seed = no
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		for b in flow.quest_battles:
			expect(b < flow.battle_total, "dungeon %d: regular quests never in the boss battle (%s)" % [no, str(flow.quest_battles)])
		for i in flow.battle_total:
			flow.begin_battle()
			var boss := i == flow.battle_total - 1
			expect(flow.is_boss_battle() == boss, "dungeon %d battle %d boss flag" % [no, i + 1])
			if boss:
				expect(is_equal_approx(flow.battle_seconds(), 60.0), "boss lasts 60 s")
				var times := flow.boss_quest_times()
				expect(times.size() >= 2 and times.size() <= 3, "2-3 boss quests (%s)" % str(times))
				for k in times.size():
					var end_at := float(times[k]) + 10.0
					expect(end_at <= 60.0 - DungeonFlow.BOSS_QUEST_GAP, "boss quest ends with time to spare (%s)" % str(times))
					if k + 1 < times.size():
						expect(float(times[k + 1]) >= end_at + DungeonFlow.BOSS_QUEST_GAP, "a rest gap between boss quests (%s)" % str(times))
				var spec := flow.boss_quest_spec()
				expect(int(spec["quantity"]) >= 1 and int(spec["quantity"]) <= 2 and is_equal_approx(float(spec["time_limit"]), 10.0), "small, short boss quest")
			else:
				expect(is_equal_approx(flow.battle_seconds(), 16.0), "normal battle 16 s")
			flow.finish_battle()


func test_boss_quests_spawn_during_the_boss_battle() -> void:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	DungeonManager.start_dungeon(3)
	DungeonManager.flow.quest_battles.clear()
	for i in 3:
		var p := ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0)
		p.state = ItemInstance.State.STORED
	while true:
		DungeonManager.start_battle()
		if DungeonManager.flow.is_boss_battle():
			break
		DungeonManager.flow.finish_battle()
	expect(DungeonManager.boss_queue.size() >= 2, "boss quests scheduled (%s)" % str(DungeonManager.boss_queue))
	expect(not DungeonManager.quests.is_active(), "no quest right at the start")
	DungeonManager.boss_tick(2.5)
	expect(DungeonManager.quests.is_active() and is_equal_approx(DungeonManager.quests.quest.time_limit, 10.0), "first boss quest (10 s) starts")
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()


func test_boss_time_skill_adds_one_second_per_level() -> void:
	# 0.8.1 스킬 "보스 요청 시간 +": 레벨당 +1초 (5레벨), 보통 요청 시간에는 붙지 않는다. 최대 레벨에서도 보스 요청 사이에 쉬는 틈이 있다
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	expect(is_equal_approx(float(cfg["boss_time_per_level"]), 1.0), "skills.json boss_time_per_level 1")
	var skill: Dictionary = (cfg["skills"] as Array).filter(func(s: Dictionary) -> bool: return s["id"] == "boss_time")[0]
	expect((skill["costs"] as Array).size() == 5, "5 levels")
	var saved := MetaService.levels.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var flow := DungeonFlow.new()
	flow.start(5, rng)
	var normal := float(flow.quest_spec()["time_limit"])
	for lv in range(0, 6):
		MetaService.levels["boss_time"] = lv
		expect(is_equal_approx(float(flow.boss_quest_spec()["time_limit"]), 10.0 + lv), "level %d: boss limit %d s" % [lv, 10 + lv])
		expect(is_equal_approx(float(flow.quest_spec()["time_limit"]), normal), "regular quest limit unchanged")
	while flow.battle_index < flow.battle_total - 1:
		flow.begin_battle()
		flow.finish_battle()
	flow.begin_battle()
	for t in 20:
		var times := flow.boss_quest_times()
		for k in times.size():
			var end_at := float(times[k]) + 15.0
			expect(end_at <= 60.0, "level 5: boss quest ends before the boss ends (%s)" % str(times))
			if k + 1 < times.size():
				expect(float(times[k + 1]) >= end_at + DungeonFlow.BOSS_QUEST_GAP, "level 5: still a rest gap (%s)" % str(times))
	MetaService.levels = saved
