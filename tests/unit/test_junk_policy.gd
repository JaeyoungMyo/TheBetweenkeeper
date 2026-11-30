# 긴급 요청 구성 (물약 1 + 잡템 제외 existing 아이템) 과 마을 최소 수량 (분류 기준)
extends TestBase


func _item(id: String, path: String) -> ItemInstance:
	return ItemInstance.new(1, load("res://data/items/%s.tres" % path), 0)


func test_quest_always_has_potion_and_no_junk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var items: Array = [_item("p", "potion_hp"), _item("s", "sword"), _item("m", "raw_meat"), _item("h", "helmet"), _item("j", "medal")]
	for trial in 20:
		var lines := QuestRules.build_lines_from_items(items, 4, rng)
		var kinds := lines.map(func(l: Dictionary) -> String: return l["item_kind"])
		expect(kinds.has("potion_hp"), "quest includes a potion line")
		expect(not kinds.has("raw_meat") and not kinds.has("medal"), "quest never asks for junk")
		var total := 0
		for l in lines:
			total += int(l["required"])
		expect(total <= 4, "quest never asks more than its quantity")


func test_quest_is_not_made_without_a_potion() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	expect(QuestRules.build_lines_from_items([_item("s", "sword"), _item("h", "helmet")], 3, rng).is_empty(), "no potion means no quest")


func test_village_minimum_is_by_category() -> void:
	var cfg: Dictionary = VillageRules.load_config()
	expect(VillageRules.reserve_for(cfg, _item("p", "potion_hp")) == 2, "potions keep 2")
	expect(VillageRules.reserve_for(cfg, _item("s", "sword")) == 1, "weapons keep 1")
	expect(VillageRules.reserve_for(cfg, _item("h", "helmet")) == 1, "armor keeps 1")
	expect(VillageRules.reserve_for(cfg, _item("r", "raw_meat")) == 0, "junk is sold in full")


func test_intake_always_contains_a_potion() -> void:
	expect(DungeonRules.ensure_potion(["sword", "helmet"]).has("potion_hp"), "a potion replaces the first kind when missing")
	expect(DungeonRules.ensure_potion(["potion_hp", "sword"]) == ["potion_hp", "sword"], "existing potion is kept")
	expect(DungeonRules.ensure_potion([]).is_empty(), "no intake means no change")
