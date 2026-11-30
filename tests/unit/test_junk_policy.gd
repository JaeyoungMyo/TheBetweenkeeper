# 보관 정책: 마을에서 남기는 종류는 검 1 · 투구 1 · 물약 2 뿐이고, 긴급 요청은 그 종류에서만 나온다
extends TestBase


func test_only_kept_kinds_are_requested() -> void:
	var kept := VillageRules.kept_kinds(VillageRules.load_config())
	expect(kept.size() == 3 and kept.has("sword") and kept.has("helmet") and kept.has("potion_hp"), "kept kinds are sword, helmet, potion")
	expect(not kept.has("raw_meat") and not kept.has("scroll") and not kept.has("shield"), "other kinds are sold in full")


func test_village_sells_everything_except_minimum() -> void:
	var cfg: Dictionary = VillageRules.load_config()
	var junk := ItemInstance.new(1, load("res://data/items/raw_meat.tres"), 0)
	var gear := ItemInstance.new(2, load("res://data/items/sword.tres"), 0)
	expect(VillageRules.reserve_for(cfg, junk) == 0, "junk keeps 0 for sale")
	expect(VillageRules.reserve_for(cfg, gear) == 1, "sword keeps 1 for quests")
