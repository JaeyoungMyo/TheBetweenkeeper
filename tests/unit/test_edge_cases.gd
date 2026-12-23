# 경계값 · 상태 가드 · 저장 형식 검사 (조사 결과 반영)
extends TestBase



func test_invalid_save_rejected_by_format_check() -> void:
	expect(not SaveData.is_valid({}), "empty rejected")
	expect(not SaveData.is_valid({"version": 9}), "wrong version rejected")
	var d := SaveData.capture([], "dungeon_clear", true, 0)
	d.erase("augments")
	expect(not SaveData.is_valid(d), "missing key rejected")


func test_flow_guards_ignore_calls_in_wrong_state() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var flow := DungeonFlow.new()
	flow.start(1, rng)
	flow.begin_battle()
	var idx := flow.battle_index
	expect(flow.begin_battle() == 0 and flow.battle_index == idx, "begin_battle ignored while fighting")
	flow.finish_battle()
	flow.begin_sleep()
	var before := flow.state
	var r := flow.finish_battle()
	expect(not bool(r["completed"]) and flow.state == before, "finish_battle ignored while sleeping")


func test_spawn_battles_caps_at_battle_count() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var picks := DungeonRules.spawn_battles(3, 6, rng)
	expect(picks.size() == 3, "at most one quest per battle")
	expect(picks == [1, 2, 3], "all battles, sorted, no duplicates")


func test_quest_tick_ignored_when_not_active() -> void:
	var q := Quest.new([{"item_kind": "a", "required": 1}], 30.0, 0)
	expect(not q.tick(100.0) and q.remaining == 0.0, "pending quest does not tick")
	q.start()
	q.status = Quest.Status.SUCCESS
	expect(not q.tick(100.0), "finished quest does not time out")


func test_dungeon_one_fixed_intake_and_quest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var flow := DungeonFlow.new()
	flow.start(1, rng)
	flow.begin_battle()
	var r := flow.finish_battle()
	expect((r["fixed_kinds"] as Array).size() == 5 and r["intake"] == 5, "battle 1 intake is the fixed list")
	expect(flow.quest_spec().has("fixed_lines"), "dungeon 1 quest has fixed lines")
	expect(flow.quest_battles == [2], "fixed quest at battle 2 (0.12.0)")
	var lines: Array = flow.quest_spec()["fixed_lines"]
	expect(lines.map(func(l: Dictionary) -> String: return str(l["item_kind"])) == ["potion_hp", "cat:무기", "cat:방어구"], "the fixed quest asks for potion, any weapon, any armor (category lines)")
	var dagger := load("res://data/items/iron_sword.tres") as ItemData
	var helmet := load("res://data/items/iron_helmet.tres") as ItemData
	var bread := load("res://data/items/traveler_bread.tres") as ItemData
	expect(QuestRules.line_matches("cat:무기", dagger) and not QuestRules.line_matches("cat:무기", helmet), "weapon line takes a dagger, not armor")
	expect(QuestRules.line_matches("cat:방어구", helmet) and not QuestRules.line_matches("cat:방어구", bread), "armor line takes helmet, not food")



func test_legacy_v1_shop_save_migrates_to_village_keys() -> void:
	# 버전 1 저장 (shop_visits, shop_clear) 은 새 형식 (village_visits, village_clear) 으로 옮겨져 이어할 수 있다
	var d := SaveData.capture([], "village_clear", true, 2)
	d["version"] = 1
	d["shop_visits"] = d["village_visits"]
	d.erase("village_visits")
	d["point"] = "shop_clear"
	var m := SaveData.migrate(d)
	expect(SaveData.is_valid(m), "migrated legacy save is valid")
	expect(m["point"] == "village_clear", "point renamed to village_clear")
	expect(int(m["village_visits"]) == 2 and not m.has("shop_visits"), "visit count moved to village_visits")
	expect(SaveData.migrate(SaveData.capture([], "dungeon_clear", true, 0)).get("point") == "dungeon_clear", "current saves pass through unchanged")


func test_intake_kinds_grow_one_per_dungeon() -> void:
	# 입고 종류 = 던전마다 정한 후보 목록 전체 (ITEM-ASSET-01-STEP05, 6 ~ 15종). dungeons.json 의 intake_kinds 를 그대로 따르고 (주문서는 풀에서 뺐다), 그 뒤는 10 던전 값에서 멈춘다
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kinds := [6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
	for no in range(1, 13):
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		var expected: int = kinds[mini(no, 10) - 1]
		expect(flow.intake_pool().size() == expected, "dungeon %d has %d intake kinds (got %d)" % [no, expected, flow.intake_pool().size()])
	var f1 := DungeonFlow.new()
	f1.start(1, rng)
	expect(f1.intake_pool() == ["wooden_sword", "leather_armor", "traveler_bread", "potion_hp", "herb", "slime_gel"], "dungeon 1 kinds are exactly its six candidates")
	f1.begin_battle()
	var r := f1.finish_battle()
	expect(r["fixed_kinds"].all(func(k: String) -> bool: return f1.intake_pool().has(k)), "dungeon 1 fixed intake stays inside its kinds")
