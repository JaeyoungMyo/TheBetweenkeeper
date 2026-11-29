# 증강 등급: 모든 증강에 등급이 있고, 추첨은 중복 없이 3개를 뽑으며 등급 가중치를 따른다
extends TestBase


func test_every_augment_has_known_rarity() -> void:
	var table: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments.json"))
	var weights: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/rarity.json"))["weights"]
	for a: Dictionary in table:
		expect(weights.has(a.get("rarity", "")), "%s has a known rarity" % a["id"])


func test_draw_returns_three_distinct_candidates() -> void:
	var table: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments.json"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := AugmentPool.draw(table, {}, 3, rng, {"normal": 60, "rare": 30, "epic": 10})
	var ids := {}
	for a: Dictionary in out:
		ids[a["id"]] = true
	expect(out.size() == 3 and ids.size() == 3, "three distinct augments")


func test_epic_is_rarer_than_normal() -> void:
	var table := [{"id": "n", "max": 9, "rarity": "normal"}, {"id": "e", "max": 9, "rarity": "epic"}]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var epic := 0
	for i in 2000:
		if AugmentPool.draw(table, {}, 1, rng, {"normal": 60, "rare": 30, "epic": 10})[0]["id"] == "e":
			epic += 1
	expect(epic > 80 and epic < 350, "epic drawn about 1 in 7 (got %d of 2000)" % epic)
