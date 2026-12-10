# 긴급 요청 시기 · 구성: 요청은 모든 던전 2번째 전투부터 (0.12.0), 요청 제한시간 스킬은 레벨당 +5초,
# 주문서는 요청 줄에 들어가지 않고, 물건이 모자라 미뤄 둔 요청은 다음 전투가 시작될 때 다시 본다
extends TestBase


func _item(id: int, path: String) -> ItemInstance:
	return ItemInstance.new(id, load("res://data/items/%s.tres" % path), 0)


func test_quests_start_after_the_first_battle() -> void:
	# 0.12.0: 1번째 전투에는 요청이 없다 (그 전투의 입고로 물건을 모은다)
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	var seen_second := false
	for no in range(1, 11):
		for seed in 20:
			rng.seed = seed
			flow.start(no, rng)
			for b in flow.quest_battles:
				expect(b >= 2 and b < flow.battle_total, "dungeon %d quest battle %d within 2..%d" % [no, b, flow.battle_total - 1])
			if flow.quest_battles.has(2):
				seen_second = true
	expect(seen_second, "battle 2 is picked for some seeds")
	rng.seed = 1
	flow.start(1, rng)
	expect(flow.quest_battles == [2], "dungeon 1 fixed quest at battle 2")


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
		expect(int(c["quest_time_limit_sec"]) == (20 if no < 5 else (18 if no < 7 else (17 if no < 9 else 16))) and int(c["quest_quantity"]) <= 8, "dungeon %d: quest limit by stage, at most 8 items" % no)
		var flow := DungeonFlow.new()
		rng.seed = no
		flow.start(no, rng)
		expect(is_equal_approx(float(flow.quest_spec()["time_limit"]), float(flow.config["quest_time_limit_sec"]) + MetaService.quest_time_bonus() + EconomyManager.augment_bonus("quest_time_add")), "dungeon %d time limit is config + bonuses" % no)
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


func test_short_quest_collapses_the_hero_at_once() -> void:
	# 0.11.0: 물건이 모자라 요청을 만들 수 없으면 요청을 내지 않고 바로 실패 (쓰러짐). 대기열에 남지 않는다
	ItemManager.reset_run()
	DungeonManager.reset_run()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	DungeonManager.flow.start(2, rng)
	var r := DungeonManager.quests.spawn(DungeonManager.flow.quest_spec(), [], rng)
	expect(r["status"] == "short" and DungeonManager.quests.pending.is_empty() and not DungeonManager.quests.is_active(), "no potion: no quest, nothing waits")
	var before := DungeonManager.failures.count
	var got := [{}]
	var cb := func(x: Dictionary) -> void: got[0] = x
	DungeonManager.quest_result.connect(cb)
	DungeonManager._handle(DungeonManager._outcome(r))
	DungeonManager.quest_result.disconnect(cb)
	expect(DungeonManager.failures.count == before + 1, "the hero collapses at once")
	expect(got[0].get("result") == "failed" and got[0].get("short", false), "reported as a short failure")
	DungeonManager.reset_run()
	ItemManager.reset_run()


func test_final_boss_gets_more_time_for_more_items() -> void:
	# 0.11.0: 중간 보스가 있으면 마지막 보스 요청 수량 +1 마다 제한 시간 +4초 (던전 10: 10 + 8 = 18초)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for no in [6, 7, 10]:
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		while flow.battle_index < flow.battle_total:
			flow.begin_battle()
			if flow.is_midboss_battle():
				expect(is_equal_approx(flow.boss_quest_time_limit(), float(flow.config["boss_quest_time_limit_sec"]) + MetaService.boss_time_bonus()), "mid-boss quest keeps 15 s")
			if flow.is_boss_battle():
				var want := float(flow.config["boss_quest_time_limit_sec"]) + 4.0 * flow.midboss_battles.size() + MetaService.boss_time_bonus()
				expect(is_equal_approx(flow.boss_quest_time_limit(), want), "dungeon %d final boss limit %.0f s" % [no, want])
			flow.finish_battle()


func test_start_drop_only_dungeon_one_kit() -> void:
	# 던전 시작 때 먼저 던지는 아이템: 던전 1 시작 꾸러미 (회복약 · 무기 · 방어구 + 무작위 2) 만. 던전 4 · 7 새 회복약은 없앴다 (0.12.0)
	expect(DungeonFlow.start_drop(1) == ["potion_hp", "sword", "armor"], "dungeon 1 start kit")
	expect(DungeonFlow.start_drop_count(1) == 5, "dungeon 1 throws 5 (kit 3 + 2 random)")
	for no in range(2, 11):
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


func test_quest_lines_have_no_kind_limit() -> void:
	# 0.12.0: 줄 수 제한 없음. 그 던전 회복약 1개 + 나머지는 있는 아이템 중 무작위. 한 종류가 모자라도 다른 종류로 채운다
	var rng := RandomNumberGenerator.new()
	var items: Array = [_item(1, "potion_hp"), _item(3, "sword"), _item(5, "dagger"), _item(6, "bow"), _item(7, "helmet"), _item(8, "armor")]
	var saw_many := false
	for trial in 40:
		rng.seed = trial
		var lines := QuestRules.build_lines_from_items(items, 5, rng, "potion_hp")
		var total := 0
		for l: Dictionary in lines:
			total += int(l["required"])
		expect(total == 5 and str(lines[0]["item_kind"]) == "potion_hp", "potion first, 5 items (%s)" % str(lines))
		if lines.size() > 2:
			saw_many = true
		for l: Dictionary in lines:
			if str(l["item_kind"]) != "potion_hp":
				expect(str(l["item_kind"]).begins_with("cat:"), "weapon / armor line is by category (%s)" % str(l["item_kind"]))
	expect(saw_many, "category lines: potion + 무기 + 방어구 can all appear (no line limit)")
	expect(QuestRules.build_lines_from_items(items, 7, rng, "potion_hp").is_empty(), "only when fewer items than the quantity exist, no quest")


func test_boss_battle_is_the_last_battle() -> void:
	# 0.8.0 보스전: 마지막 전투, 보스전 시계 36초 (0.9.1, 요청 중 멈춤), 짧은 요청 (1 ~ 2개, 10초) 2 ~ 3번이 겹치지 않게, 끝나면 입고 1.5배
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
				expect(is_equal_approx(flow.battle_seconds(), 36.0), "boss clock 36 s")
				var times := flow.boss_quest_times()
				expect(times.size() >= 2 and times.size() <= 3, "2-3 boss quests (%s)" % str(times))
				for k in times.size():
					var end_at := float(times[k]) + float(flow.config["boss_quest_time_limit_sec"])
					expect(float(times[k]) < 36.0, "boss quest inside the boss clock (%s)" % str(times))
					if k + 1 < times.size():
						expect(float(times[k + 1]) - float(times[k]) >= 11.0, "at least 11 s of boss clock to clean up between quests (%s)" % str(times))
				var spec := flow.boss_quest_spec()
				var add := flow.midboss_battles.size()
				expect(int(spec["quantity"]) >= 1 + add and int(spec["quantity"]) <= 2 + add and is_equal_approx(float(spec["time_limit"]), float(flow.config["boss_quest_time_limit_sec"]) + 4.0 * add), "small, short boss quest")
			elif not flow.is_midboss_battle():
				expect(is_equal_approx(flow.battle_seconds(), 12.0), "normal battle 12 s (0.11.0)")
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
	expect(DungeonManager.quests.is_active() and is_equal_approx(DungeonManager.quests.quest.time_limit, float(DungeonManager.flow.config["boss_quest_time_limit_sec"])), "first boss quest starts at the dungeon base limit")
	var left := DungeonManager.boss_queue.size()
	DungeonManager.boss_tick(35.0)
	expect(DungeonManager.boss_queue.size() == left, "next boss quest waits while one is active (0.9.0)")
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()


func test_boss_time_skill_adds_one_second_per_level() -> void:
	# 0.8.1 스킬 "보스 요청 시간 +": 레벨당 +1초 (5레벨), 보통 요청 시간에는 붙지 않는다. 최대 레벨에서도 보스 요청 수는 그대로
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	expect(is_equal_approx(float(cfg["boss_time_per_level"]), 2.0), "skills.json boss_time_per_level 2")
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
		expect(is_equal_approx(float(flow.boss_quest_spec()["time_limit"]), 11.0 + 2.0 * lv), "level %d: boss limit +%d s" % [lv, 2 * lv])
		expect(is_equal_approx(float(flow.quest_spec()["time_limit"]), normal), "regular quest limit unchanged")
	while flow.battle_index < flow.battle_total - 1:
		flow.begin_battle()
		flow.finish_battle()
	flow.begin_battle()
	for t in 20:
		var times := flow.boss_quest_times()
		expect(times.size() >= 2 and times.size() <= 3, "level 5: still 2-3 boss quests (%s)" % str(times))
	MetaService.levels = saved


func test_midbosses_by_battle_count() -> void:
	# 0.10.0 중간 보스: 전투 6회 이상 1번, 9회 이상 2번. 일반 요청은 중간 보스전에 안 나온다. 중간 보스가 있으면 마지막 보스 요청 수량 + 중간 보스 수
	expect(DungeonRules.midboss_battles(5) == [], "5 battles: none")
	expect(DungeonRules.midboss_battles(6) == [3], "6 battles: battle 3")
	expect(DungeonRules.midboss_battles(7) == [4] and DungeonRules.midboss_battles(8) == [4], "7 · 8 battles: battle 4")
	expect(DungeonRules.midboss_battles(9) == [3, 6], "9 battles: battles 3 and 6")
	var rng := RandomNumberGenerator.new()
	var expect_mids := [0, 0, 0, 0, 0, 0, 1, 1, 1, 2]
	for no in range(1, 11):
		for sd in 5:
			rng.seed = no * 10 + sd
			var flow := DungeonFlow.new()
			flow.start(no, rng)
			expect(flow.midboss_battles.size() == expect_mids[no - 1], "dungeon %d: %d mid-bosses (%s)" % [no, expect_mids[no - 1], str(flow.midboss_battles)])
			for b in flow.quest_battles:
				expect(not flow.midboss_battles.has(b) and b < flow.battle_total, "dungeon %d: regular quest at battle %d is not a boss battle" % [no, b])
			if no > 1:
				expect(flow.quest_battles.size() == int(flow.config["quest_count"]), "dungeon %d: all %d quests placed (%s)" % [no, int(flow.config["quest_count"]), str(flow.quest_battles)])
			for i in flow.battle_total:
				flow.begin_battle()
				var mid := flow.is_midboss_battle()
				expect(mid == flow.midboss_battles.has(i + 1), "mid-boss flag")
				if mid:
					expect(is_equal_approx(flow.battle_seconds(), 26.0) and not flow.can_start_regular_quest(), "mid-boss: 26 s clock, no regular quests")
					var q := int(flow.boss_quest_spec()["quantity"])
					expect(q >= 1 and q <= 2, "mid-boss quest 1-2 items")
					var n := flow.boss_quest_times().size()
					expect(n >= 1 and n <= 2, "mid-boss: 1-2 quests")
				elif flow.is_boss_battle():
					var add := flow.midboss_battles.size()
					for t in 10:
						var q := int(flow.boss_quest_spec()["quantity"])
						expect(q >= 1 + add and q <= 2 + add, "dungeon %d final boss quantity %d..%d (got %d)" % [no, 1 + add, 2 + add, q])
				flow.finish_battle()


func test_midboss_battle_runs_boss_quests() -> void:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	DungeonManager.start_dungeon(7)
	DungeonManager.flow.quest_battles.clear()
	for i in 4:
		var p := ItemManager.create_item(load("res://data/items/potion_hp_l.tres"), 0)
		p.state = ItemInstance.State.STORED
	var seen := [false]
	var cb := func() -> void: seen[0] = true
	DungeonManager.midboss_started.connect(cb)
	while true:
		DungeonManager.start_battle()
		if DungeonManager.flow.is_midboss_battle():
			break
		DungeonManager.flow.finish_battle()
	expect(seen[0], "mid-boss announced")
	expect(DungeonManager.boss_queue.size() >= 1, "mid-boss quests scheduled (%s)" % str(DungeonManager.boss_queue))
	DungeonManager.midboss_started.disconnect(cb)
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()


func test_quest_items_only_potion_weapon_armor() -> void:
	# 0.12.1: 긴급 요청에는 회복약 · 무기 · 방어구 분류만 나온다 (재료 · 장신구 · 주문서는 많아도 안 나온다)
	var rng := RandomNumberGenerator.new()
	var items: Array = [_item(1, "potion_hp"), _item(2, "sword"), _item(3, "armor")]
	var id := 10
	for path in ["scroll"]:
		items.append(_item(id, path)); id += 1
	for f in DirAccess.get_files_at("res://data/items"):
		if not f.ends_with(".tres"):
			continue
		var d: Resource = load("res://data/items/" + f)
		if d.category in ["재료", "장신구"]:
			items.append(ItemInstance.new(id, d, 0)); id += 1
	for trial in 30:
		rng.seed = trial
		var lines := QuestRules.build_lines_from_items(items, 3, rng, "potion_hp")
		for l: Dictionary in lines:
			var kind := str(l["item_kind"])
			var cat: String = kind.substr(4) if kind.begins_with("cat:") else load("res://data/items/%s.tres" % kind).category
			expect(cat in ["물약", "무기", "방어구"], "only potion / weapon / armor (%s is %s)" % [l["item_kind"], cat])
	expect(QuestRules.build_lines_from_items(items, 4, rng, "potion_hp").is_empty(), "junk does not count toward the quantity")
