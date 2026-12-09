# 회복약 3단계 (0.6.0): 던전 1 ~ 3 소, 4 ~ 6 중, 7 ~ 10 대. 입고 보장 · 긴급 요청은 그 던전 회복약만 쓰고,
# 지난 단계 회복약은 요청에 나오지 않고 마을에서 따로 묶여 (남기지 않고) 모두 팔린다
extends TestBase


func _item(id: int, path: String) -> ItemInstance:
	return ItemInstance.new(id, load("res://data/items/%s.tres" % path), 0)


func test_potion_changes_by_dungeon() -> void:
	expect(DungeonRules.potion_for(0) == "potion_hp" and DungeonRules.potion_for(1) == "potion_hp" and DungeonRules.potion_for(3) == "potion_hp", "dungeons 1-3 (and tutorial) use the small potion")
	expect(DungeonRules.potion_for(4) == "potion_hp_m" and DungeonRules.potion_for(6) == "potion_hp_m", "dungeons 4-6 use the medium potion")
	expect(DungeonRules.potion_for(7) == "potion_hp_l" and DungeonRules.potion_for(10) == "potion_hp_l" and DungeonRules.potion_for(12) == "potion_hp_l", "dungeons 7+ use the large potion")
	var names := [load("res://data/items/potion_hp.tres").display_name, load("res://data/items/potion_hp_m.tres").display_name, load("res://data/items/potion_hp_l.tres").display_name]
	expect(names == ["회복약 (소)", "회복약 (중)", "회복약 (대)"], "names: %s" % str(names))
	for no in range(1, 11):
		var pool: Array = DungeonTable.items_for(no)
		var potions := pool.filter(func(id: String) -> bool: return id.begins_with("potion"))
		expect(potions == [DungeonRules.potion_for(no)], "dungeon %d intake pool has only its potion: %s" % [no, str(potions)])


func test_intake_guarantees_the_dungeon_potion() -> void:
	var ids := DungeonRules.ensure_potion(["potion_hp", "sword"], "potion_hp_m")
	expect(ids == ["potion_hp_m", "sword"], "an old potion does not count, the medium one is put in (%s)" % str(ids))
	expect(DungeonRules.ensure_potion(["sword", "potion_hp_l"], "potion_hp_l") == ["sword", "potion_hp_l"], "current potion is kept")


func test_quest_uses_only_the_current_potion() -> void:
	var rng := RandomNumberGenerator.new()
	var items: Array = [_item(1, "potion_hp"), _item(2, "potion_hp"), _item(3, "potion_hp_m"), _item(4, "sword"), _item(5, "helmet"), _item(6, "bow")]
	for trial in 30:
		rng.seed = trial
		var lines := QuestRules.build_lines_from_items(items, 3, rng, "potion_hp_m")
		var kinds := lines.map(func(l: Dictionary) -> String: return str(l["item_kind"]))
		expect(kinds.has("potion_hp_m") and not kinds.has("potion_hp"), "medium potion requested, small never (%s)" % str(kinds))
	var only_old: Array = [_item(1, "potion_hp"), _item(4, "sword"), _item(5, "helmet")]
	expect(QuestRules.build_lines_from_items(only_old, 2, rng, "potion_hp_m").is_empty(), "no current potion yet: the quest waits")


func test_village_sells_every_old_potion_separately() -> void:
	var cfg := VillageRules.load_config(4)
	var small := _item(1, "potion_hp")
	var medium := _item(2, "potion_hp_m")
	expect(VillageRules.sell_key(cfg, small) == "회복약 (소)" and VillageRules.reserve_for(cfg, small) == 0, "old small potion: own group, nothing kept")
	expect(VillageRules.sell_key(cfg, medium) == "물약" and VillageRules.reserve_for(cfg, medium) == 3, "current potion keeps the 물약 reserve")
	var cfg1 := VillageRules.load_config(1)
	expect(VillageRules.sell_key(cfg1, small) == "물약", "in dungeons 1-3 the small potion is the current one")


func test_junk_comes_only_from_its_own_dungeon() -> void:
	# 던전별 잡템 (0.7.0): 잡템 (재료 · 장신구) 은 그 던전 목록 (junk) 과 앞 던전에서 이어지는 목록 (carry, 0.7.1) 만 입고 풀에 들어온다
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dungeons/dungeon_items.json"))
	var seen := {}
	for dg: Dictionary in table["dungeons"]:
		var no := int(dg["no"])
		var junk: Array = dg["junk"]
		var carry: Array = dg.get("carry", [])
		var pool: Array = DungeonTable.items_for(no)
		var pool_junk := pool.filter(func(id: String) -> bool:
			var c: String = load("res://data/items/%s.tres" % id).category
			return c == "재료" or c == "장신구")
		expect(pool_junk == junk + carry, "dungeon %d junk = its own + carried: %s" % [no, str(pool_junk)])
		for id in carry:
			expect(seen.has(id) and int(seen[id]) < no, "%s is carried from an earlier dungeon into %d" % [id, no])
		for id in junk:
			expect(not seen.has(id), "%s belongs to one dungeon only" % id)
			seen[id] = no
		expect(int(DungeonTable.get_config(no)["intake_kinds"]) == pool.size(), "dungeon %d intake_kinds matches its list" % no)
	expect(seen.size() == 56, "56 junk kinds over 10 dungeons (got %d)" % seen.size())
	var old_curve := [3, 5, 8, 11, 14, 17, 20, 23, 26, 29]
	for no in range(1, 11):
		expect(DungeonTable.items_for(no).size() >= old_curve[no - 1], "dungeon %d keeps at least %d intake kinds" % [no, old_curve[no - 1]])
