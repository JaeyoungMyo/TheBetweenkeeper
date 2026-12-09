# 긴급 요청 시기 · 구성 (0.7.2): 요청은 2번째 전투부터, 요청 제한시간 스킬은 레벨당 +2.5초,
# 주문서는 요청 줄에 들어가지 않고, 물건이 모자라 미뤄 둔 요청은 다음 전투가 시작될 때 다시 본다
extends TestBase


func _item(id: int, path: String) -> ItemInstance:
	return ItemInstance.new(id, load("res://data/items/%s.tres" % path), 0)


func test_quests_can_start_from_the_second_battle() -> void:
	var flow := DungeonFlow.new()
	var rng := RandomNumberGenerator.new()
	var seen_second := false
	for seed in 60:
		rng.seed = seed
		flow.start(5, rng)
		for b in flow.quest_battles:
			expect(b >= 2 and b <= flow.battle_total, "quest battle %d within 2..%d" % [b, flow.battle_total])
		if flow.quest_battles.has(2):
			seen_second = true
	expect(seen_second, "battle 2 is picked for some seeds")
	rng.seed = 1
	flow.start(1, rng)
	expect(flow.quest_battles == [2], "dungeon 1 keeps its fixed quest at battle 2")


func test_time_bonus_is_half_of_before() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	expect(is_equal_approx(float(cfg["quest_time_per_level"]), 2.5), "skills.json quest_time_per_level 2.5")
	var skill: Dictionary = (cfg["skills"] as Array).filter(func(s: Dictionary) -> bool: return s["id"] == "time_bonus")[0]
	expect(skill["effects"] == ["긴급 요청 제한 시간 +2.5초", "긴급 요청 제한 시간 +5초", "긴급 요청 제한 시간 +7.5초"], "effect text matches: %s" % str(skill["effects"]))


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
	DungeonManager.flow.quest_battles = []
	DungeonManager.flow.battle_total = 5
	# 물약이 없어 요청을 만들 수 없다: 대기열에 남는다
	var r := DungeonManager.quests.spawn(DungeonManager.flow.quest_spec(), [], rng)
	expect(r["status"] == "queued" and DungeonManager.quests.pending.size() == 1, "no potion yet: quest waits")
	var p := ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0)
	p.state = ItemInstance.State.STORED
	var s := ItemManager.create_item(load("res://data/items/sword.tres"), 0)
	s.state = ItemInstance.State.STORED
	var s2 := ItemManager.create_item(load("res://data/items/dagger.tres"), 0)
	s2.state = ItemInstance.State.STORED
	DungeonManager.start_battle()
	expect(DungeonManager.quests.is_active(), "the waiting quest starts at the next battle")
	expect(DungeonManager.quests.pending.is_empty(), "queue emptied")
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()
