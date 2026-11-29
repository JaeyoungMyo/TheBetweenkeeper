# 경계값 · 상태 가드 · 저장 형식 검사 (조사 결과 반영)
extends TestBase


func test_sell_price_falls_back_to_weight_when_no_base() -> void:
	var d := ItemData.new()
	d.weight = 4
	d.base_price = 0
	expect(EconomyManager.sell_price(d) == 40, "weight x 10 when base_price is 0")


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
	expect(flow.quest_battles == [2], "fixed quest at battle 2")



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
	# 던전 1 = 3종류, 던전마다 1종류씩 늘고, 10종류에서 멈춘다
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for no in range(1, 13):
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		var expected := mini(2 + no, 10)
		expect(flow.intake_pool().size() == expected, "dungeon %d has %d intake kinds (got %d)" % [no, expected, flow.intake_pool().size()])
	var f1 := DungeonFlow.new()
	f1.start(1, rng)
	expect(f1.intake_pool() == ["potion_hp", "scroll", "sword"], "dungeon 1 kinds are the first three")
	f1.begin_battle()
	var r := f1.finish_battle()
	expect(r["fixed_kinds"].all(func(k: String) -> bool: return f1.intake_pool().has(k)), "dungeon 1 fixed intake stays inside its kinds")
