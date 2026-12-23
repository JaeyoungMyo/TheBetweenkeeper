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
	var ids := DungeonRules.ensure_potion(["potion_hp", "wooden_sword"], "potion_hp_m")
	expect(ids == ["potion_hp_m", "wooden_sword"], "an old potion does not count, the medium one is put in (%s)" % str(ids))
	expect(DungeonRules.ensure_potion(["wooden_sword", "potion_hp_l"], "potion_hp_l") == ["wooden_sword", "potion_hp_l"], "current potion is kept")


func test_quest_uses_only_the_current_potion() -> void:
	var rng := RandomNumberGenerator.new()
	var items: Array = [_item(1, "potion_hp"), _item(2, "potion_hp"), _item(3, "potion_hp_m"), _item(4, "wooden_sword"), _item(5, "iron_helmet"), _item(6, "curved_sword")]
	for trial in 30:
		rng.seed = trial
		var lines := QuestRules.build_lines_from_items(items, 3, rng, "potion_hp_m")
		var kinds := lines.map(func(l: Dictionary) -> String: return str(l["item_kind"]))
		expect(kinds.has("potion_hp_m") and not kinds.has("potion_hp"), "medium potion requested, small never (%s)" % str(kinds))
	var only_old: Array = [_item(1, "potion_hp"), _item(4, "wooden_sword"), _item(5, "iron_helmet")]
	expect(QuestRules.build_lines_from_items(only_old, 2, rng, "potion_hp_m").is_empty(), "no current potion yet: the quest waits")


func test_village_sells_every_old_potion_separately() -> void:
	# 0.12.3: 남기는 회복약은 방금 끝낸 던전 회복약. 단계가 바뀌는 마을 (던전 3 · 6 뒤) 에서는 회복약을 모두 판다.
	# 판매 목록은 회복약 (소) · (중) · (대) 따로
	var small := _item(1, "potion_hp")
	var medium := _item(2, "potion_hp_m")
	var large := _item(3, "potion_hp_l")
	expect(VillageRules.sell_key({}, small) == "회복약 (소)" and VillageRules.sell_key({}, medium) == "회복약 (중)" and VillageRules.sell_key({}, large) == "회복약 (대)", "each potion tier is its own sell line")
	var cfg2 := VillageRules.load_config(2)
	expect(VillageRules.reserve_for(cfg2, small) == 2, "after dungeon 2 the small potion is still kept")
	var cfg3 := VillageRules.load_config(3)
	expect(VillageRules.reserve_for(cfg3, small) == 0, "after dungeon 3 (next uses medium) every small potion is sold")
	var cfg5 := VillageRules.load_config(5)
	expect(VillageRules.reserve_for(cfg5, medium) == 4 and VillageRules.reserve_for(cfg5, small) == 0, "after dungeon 5 medium kept, old small all sold")
	var cfg6 := VillageRules.load_config(6)
	expect(VillageRules.reserve_for(cfg6, medium) == 0 and VillageRules.reserve_for(cfg6, small) == 0, "after dungeon 6 small and medium are all sold")
	var cfg7 := VillageRules.load_config(7)
	expect(VillageRules.reserve_for(cfg7, large) == 5, "after dungeon 7 large is kept")
	expect(VillageRules.keep_text(cfg2).begins_with("회복약 (소) 2개") and not VillageRules.keep_text(cfg3).contains("회복약"), "keep text: %s / %s" % [VillageRules.keep_text(cfg2), VillageRules.keep_text(cfg3)])


func test_dungeon_pools_match_the_approved_lists() -> void:
	# ITEM-ASSET-01-STEP05 P02: 던전별 입고 후보 전체 (승인 목록 원문, 이름 기준)
	var approved := [
		"나무검, 가죽 갑옷, 여행용 빵, 회복약 (소), 약초, 슬라임 점액",
		"철검, 가죽 갑옷, 여행용 빵, 회복약 (소), 약초, 구리 광석, 멧돼지 가죽",
		"철검, 가죽 갑옷, 버섯 구이, 회복약 (소), 구리 광석, 약초, 늑대 송곳니, 독 슬라임 점액",
		"전투 망치, 철제 투구, 구리 반지, 여행용 빵, 회복약 (중), 구리 광석, 철광석, 약초, 박쥐 날개",
		"전투 망치, 털가죽 갑옷, 구리 반지, 따뜻한 스튜, 회복약 (중), 철광석, 얼음 결정, 약초, 예티 털, 멧돼지 가죽",
		"곡검, 철제 투구, 구리 반지, 말린 고기, 회복약 (중), 구리 광석, 철광석, 선인장, 약초, 전갈 꼬리, 슬라임 점액",
		"곡검, 철제 갑옷, 루비 반지, 말린 고기, 회복약 (대), 철광석, 루비, 구리 광석, 선인장, 약초, 전갈 꼬리, 샌드웜 외피",
		"화염 대검, 철제 갑옷, 철제 투구, 루비 반지, 말린 고기, 회복약 (대), 철광석, 루비, 화염 결정, 약초, 불꽃꽃, 전갈 꼬리, 화염 슬라임 점액",
		"화염 대검, 흑철검, 철제 갑옷, 흑철 갑옷, 루비 반지, 말린 고기, 회복약 (대), 철광석, 루비, 암흑 결정, 약초, 불꽃꽃, 암흑 슬라임 점액, 임프의 뿔",
		"흑철검, 성검, 흑철 갑옷, 왕가의 투구, 루비 반지, 마왕의 왕관, 말린 고기, 회복약 (대), 루비, 화염 결정, 암흑 결정, 약초, 암흑 슬라임 점액, 가고일의 날개, 용의 비늘",
	]
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dungeons/dungeon_items.json"))
	for no in range(1, 11):
		var flow := DungeonFlow.new()
		flow.start(no, RandomNumberGenerator.new())
		var pool: Array = flow.intake_pool()  # 실제 입고가 뽑는 목록
		var names := ", ".join(PackedStringArray(pool.map(func(id: String) -> String: return load("res://data/items/%s.tres" % id).display_name)))
		expect(names == approved[no - 1], "dungeon %d pool: %s" % [no, names])
		var junk := pool.filter(func(id: String) -> bool: return load("res://data/items/%s.tres" % id).category in QuestRules.JUNK_CATEGORIES)
		expect(junk == table["dungeons"][no - 1]["junk"], "dungeon %d junk list matches categories" % no)
