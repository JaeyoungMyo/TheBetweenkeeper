# 0.12.2: 요청을 만들 수 없는 경우가 없어야 한다.
# ② 입고에 그 던전 회복약을 다음 입고 전까지 나올 요청 수만큼 넣는다. ③ 포탈 (전달 영역) 아이템도 요청 후보다
extends TestBase


func test_ensure_potion_fills_the_count() -> void:
	var ids := DungeonRules.ensure_potion(["sword", "helmet", "bow", "armor"], "potion_hp_m", 3)
	expect(ids.count("potion_hp_m") == 3 and ids[0] == "potion_hp_m" and ids[1] == "helmet", "first slot then from the back (%s)" % str(ids))
	expect(DungeonRules.ensure_potion(["potion_hp", "sword"], "potion_hp", 0) == ["potion_hp", "sword"], "count 0 still means at least 1, already there")
	expect(DungeonRules.ensure_potion(["sword"], "potion_hp", 4) == ["potion_hp"], "never more than the intake size")
	expect(DungeonRules.ensure_potion(["potion_hp", "potion_hp", "sword"], "potion_hp", 2) == ["potion_hp", "potion_hp", "sword"], "enough already: unchanged")


func test_potions_needed_next_counts_quests_and_bosses() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	flow.start(10, rng)
	for b in flow.battle_total:
		flow.battle_index = b
		var next := b + 1
		var want := flow.quest_battles.count(next)
		if next == flow.battle_total:
			want += int(flow.config["boss_quest_count"][1])
		elif flow.midboss_battles.has(next):
			want += int(flow.config["midboss_quest_count"][1])
		expect(flow.potions_needed_next() == want, "after battle %d: %d potions needed (got %d)" % [b, want, flow.potions_needed_next()])
	flow.battle_index = flow.battle_total
	expect(flow.potions_needed_next() == 0, "after the boss nothing is needed")


func test_intakes_always_cover_every_quest_potion() -> void:
	# 최악: 입고 풀에서 회복약이 하나도 안 뽑히고, 입고 수는 최소, 요청은 모두 성공해 회복약을 하나씩 가져간다
	for no in range(1, 11):
		var potion := DungeonRules.potion_for(no)
		for seed in 200:
			var flow := DungeonFlow.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			flow.start(no, rng)
			var stock := 0
			var ok := true
			for b in flow.battle_total:
				flow.battle_index = b
				var size := int(flow.config["intake_min"])
				var ids: Array = flow.fixed_intake_kinds().duplicate()
				if b == 0:  # 던전 시작 꾸러미 (던전 1 만, 나머지는 입고 없음)
					ids = DungeonFlow.start_drop(no)
					size = DungeonFlow.start_drop_count(no)
				elif b == 1 and flow.config.has("fixed_intake_battle1"):
					size = ids.size()
				while ids.size() < size:
					ids.append("sword")
				stock += DungeonRules.ensure_potion(ids, potion, flow.potions_needed_next()).count(potion)
				var next := b + 1
				var demand := flow.quest_battles.count(next)
				if next == flow.battle_total:
					demand += int(flow.config["boss_quest_count"][1])
				elif flow.midboss_battles.has(next):
					demand += int(flow.config["midboss_quest_count"][1])
				stock -= demand
				if stock < 0:
					ok = false
					break
			expect(ok, "dungeon %d seed %d: every quest finds a potion" % [no, seed])


func test_portal_items_are_quest_candidates() -> void:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	var potion := ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0)
	potion.state = ItemInstance.State.DELIVERED
	var got: Array = DungeonManager._quest_items()
	expect(got.has(potion), "a potion in the portal can be asked for")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var lines := QuestRules.build_lines_from_items(got, 1, rng, "potion_hp")
	expect(not lines.is_empty(), "the quest is made from the portal potion")
	DungeonManager.reset_run()
	ItemManager.reset_run()
