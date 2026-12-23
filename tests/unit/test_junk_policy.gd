# 긴급 요청 구성 (물약 1 + 잡템 제외 existing 아이템) 과 마을 최소 수량 (분류 기준)
extends TestBase


func _item(id: String, path: String) -> ItemInstance:
	return ItemInstance.new(1, load("res://data/items/%s.tres" % path), 0)


func test_quest_always_has_potion_and_no_junk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var items: Array = [_item("p", "potion_hp"), _item("s", "wooden_sword"), _item("m", "boar_hide"), _item("h", "iron_helmet"), _item("j", "slime_gel"), _item("b", "curved_sword")]
	for trial in 20:
		var lines := QuestRules.build_lines_from_items(items, 4, rng)
		var kinds := lines.map(func(l: Dictionary) -> String: return l["item_kind"])
		expect(kinds.has("potion_hp"), "quest includes a potion line")
		expect(not kinds.has("boar_hide") and not kinds.has("slime_gel"), "quest never asks for junk")
		var total := 0
		for l in lines:
			total += int(l["required"])
		expect(total <= 4, "quest never asks more than its quantity")


func test_quest_is_not_made_without_a_potion() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	expect(QuestRules.build_lines_from_items([_item("s", "wooden_sword"), _item("h", "iron_helmet")], 3, rng).is_empty(), "no potion means no quest")


func test_village_minimum_is_by_category() -> void:
	var cfg: Dictionary = VillageRules.load_config()
	expect(VillageRules.reserve_for(cfg, _item("p", "potion_hp")) == 2, "potions keep 2")
	expect(VillageRules.reserve_for(cfg, _item("s", "wooden_sword")) == 1, "weapons keep 1")
	expect(VillageRules.reserve_for(cfg, _item("h", "iron_helmet")) == 1, "armor keeps 1")
	expect(VillageRules.reserve_for(cfg, _item("r", "boar_hide")) == 0, "junk is sold in full")


func test_intake_always_contains_a_potion() -> void:
	expect(DungeonRules.ensure_potion(["wooden_sword", "iron_helmet"]).has("potion_hp"), "a potion replaces the first kind when missing")
	expect(DungeonRules.ensure_potion(["potion_hp", "wooden_sword"]) == ["potion_hp", "wooden_sword"], "existing potion is kept")
	expect(DungeonRules.ensure_potion([]).is_empty(), "no intake means no change")


func test_reserve_grows_with_dungeon_number() -> void:
	var d1: Dictionary = VillageRules.load_config(1)["sell_reserve_by_category"]
	var d10: Dictionary = VillageRules.load_config(10)["sell_reserve_by_category"]
	expect(d1["물약"] == 2 and d1["무기"] == 1 and d1["방어구"] == 1, "dungeon 1 keeps 2 potions, 1 weapon, 1 armor")
	expect(d10["물약"] > d1["물약"] and d10["무기"] > d1["무기"] and d10["주문서"] > d1["주문서"], "dungeon 10 keeps more of each")
	expect(VillageRules.load_config(99)["sell_reserve_by_category"] == d10, "after dungeon 10 the last values stay")


func test_urgent_quests_start_after_second_battle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for trial in 30:
		for b in DungeonRules.spawn_battles(6, 2, rng, 3):
			expect(b >= 3, "no quest before the third battle")


func test_quest_start_scatters_delivery_zone_items() -> void:
	var dm = Engine.get_main_loop().root.get_node("DungeonManager")
	dm.delivery.items.clear()
	var item := _item("s", "wooden_sword")
	dm.delivery.put(item)
	# 0.11.0: 요청 판정 전에 흩는다 (남은 칼로 새 요청이 바로 성공하지 않게)
	var lines := [{"item_kind": "wooden_sword", "required": 1}]
	var r: Dictionary = dm.quests.spawn({"fixed_lines": lines, "time_limit": 20.0, "sp": 1}, [], RandomNumberGenerator.new())
	expect(r["status"] == "started" and r["result"].is_empty(), "the leftover sword does not complete the new quest at once")
	expect(dm.delivery.items.is_empty(), "delivery zone is emptied when a quest starts")
	expect(item.state == ItemInstance.State.INCOMING, "scattered item goes back to the floor")
	dm.quests.quest = null


func test_quest_is_not_short_when_items_run_out() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# 아이템이 수량보다 적으면 요청을 만들지 않는다 (모자란 요청은 나오지 않는다)
	var few: Array = [_item("p", "potion_hp"), _item("s", "wooden_sword")]
	expect(QuestRules.build_lines_from_items(few, 4, rng).is_empty(), "no short quest")
	var enough: Array = [_item("p", "potion_hp"), _item("s", "wooden_sword"), _item("h", "iron_helmet"), _item("b", "curved_sword")]
	var lines := QuestRules.build_lines_from_items(enough, 4, rng)
	var total := 0
	for l in lines:
		total += int(l["required"])
	expect(total == 4, "quest asks exactly its quantity when enough items exist")
