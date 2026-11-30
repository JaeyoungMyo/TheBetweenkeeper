# 잡템 정책: 재료 · 장신구는 긴급 요청 대상이 아니고 마을에서 전부 판다
extends TestBase


func test_junk_categories_are_not_quest_kinds() -> void:
	expect(not DungeonRules.is_quest_category("재료"), "재료 is not requested")
	expect(not DungeonRules.is_quest_category("장신구"), "장신구 is not requested")
	expect(DungeonRules.is_quest_category("무기"), "무기 can be requested")
	expect(DungeonRules.is_quest_category("물약"), "물약 can be requested")


func test_village_keeps_nothing_of_junk_but_keeps_gear() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/village/village.json"))
	var junk := ItemInstance.new(1, load("res://data/items/raw_meat.tres"), 0)
	var gear := ItemInstance.new(2, load("res://data/items/sword.tres"), 0)
	expect(VillageRules.reserve_for(cfg, junk) == 0, "junk keeps 0 for sale")
	expect(VillageRules.reserve_for(cfg, gear) == 1, "gear keeps 1 for quests")
