extends TestBase

const AXE := preload("res://data/items/battle_hammer.tres")
const ORE := preload("res://data/items/copper_ore.tres")
var tree: SceneTree
var room: StorageRoom
var ui: DungeonUi
var shelf: StorageFacility


func _setup() -> void:
	room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	ui = room.find_child("DungeonUi", true, false)
	shelf = room.shelves[0]
	ui.set_process(false)
	DungeonManager.set_process(false)
	for view in room.views.values():
		view.free()
	room.views.clear()
	var blocked := ItemManager.floor_blocked.duplicate()
	ItemManager.reset_run()
	ItemManager.floor_blocked = blocked
	ItemManager.bag_size = 24
	room.player.position = Vector2(260, 300)


func _resume() -> void:
	room.free()
	# Simulate a clean process rather than inheriting the previous scene’s open request.
	DungeonManager.reset_run()
	GameSession.continue_requested = true
	room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	GameSession.continue_requested = false
	ui = room.find_child("DungeonUi", true, false)
	shelf = room.shelves[0]


func _teardown() -> void:
	room.free()
	DungeonManager.set_process(true)


func _spawn(data: ItemData = AXE, offset := Vector2.ZERO) -> ItemInstance:
	return room.add_item(data, room.player.position + offset)


func _carry(data: ItemData = AXE) -> ItemInstance:
	var item := _spawn(data)
	room._click_pick(item)
	return item


func _quest(data: ItemData = AXE, limit := 20.0) -> void:
	DungeonManager.spawn_quest_now({
		"fixed_lines": [{"item_kind": QuestRules.line_kind(data), "required": 1}],
		"time_limit": limit, "sp": 3,
	})


func _deliver(item: ItemInstance) -> int:
	room.player.position = WorldView.delivery_zone().get_center()
	room.open_inventory()
	return int(room._inventory_drop("zone", {"from": "bag", "ids": [item.instance_id]})["moved"])


func _pick_batch(count: int, mouse := true) -> int:
	var before := ItemManager.carried_ids.size()
	for index in count:
		_spawn()
	if mouse:
		room._click_pick(_spawn())
	else:
		room._pick_nearest()
	return ItemManager.carried_ids.size() - before


func _store(item: ItemInstance, slot := 0) -> int:
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	return int(room._inventory_drop("shelf:%d" % slot, {"from": "bag", "ids": [item.instance_id]})["moved"])


func _tick_player(seconds: float) -> void:
	room.player._physics_process(seconds)


func test_m03_movement_pickup_stop_and_wall() -> void:
	_setup()
	var base_levels := MetaService.levels
	MetaService.levels = {"pickup_skill": 1}
	room.player.position = Vector2(240, 300)
	Input.action_press("move_right")
	var start := room.player.position
	for i in 128:
		await tree.physics_frame
	Input.action_release("move_right")
	expect(room.player.position.distance_to(start) > 100, "real character movement")
	var before := _spawn(AXE, Vector2(40, 0))
	room._click_pick(before)
	expect(before.state == ItemInstance.State.INCOMING, "40px is out of reach with the permanent skill alone")
	EconomyManager.augments = {"M03": 1}
	room._click_pick(before)
	expect(before.state == ItemInstance.State.CARRIED, "real walking unlocks 50% range, stacking with permanent pickup")
	_tick_player(0.26)
	var stopped := _spawn(AXE, Vector2(40, 0))
	room._click_pick(stopped)
	expect(stopped.state == ItemInstance.State.INCOMING, "stopping resets extended range")
	room.player.position = Vector2(25, 300)
	Input.action_press("move_left")
	for i in 128:
		await tree.physics_frame
	Input.action_release("move_left")
	var wall := _spawn(AXE, room.player.position + Vector2(40, 0))
	room._click_pick(wall)
	expect(wall.state == ItemInstance.State.INCOMING, "holding movement against a wall does not build walking time (player %s wall item %s)" % [room.player.position, wall.world_position])
	MetaService.levels = base_levels
	_teardown()


func test_d01_starts_with_real_request_and_combines_with_swift_delivery() -> void:
	_setup()
	var base_levels := MetaService.levels
	MetaService.levels = {"swift_delivery": 1}
	_carry()
	_quest()
	var without := room.player.current_speed()
	Input.action_press("move_right")
	await tree.physics_frame
	await tree.physics_frame
	var base_velocity := room.player.get_real_velocity().x
	Input.action_release("move_right")
	DungeonManager._process(20.1)
	EconomyManager.augments = {"D01": 1}
	_quest()
	var baseline := room.player.move_speed
	expect(is_equal_approx(room.player.current_speed() - without, baseline * 0.35), "quest start adds 35% above swift delivery")
	Input.action_press("move_right")
	await tree.physics_frame
	await tree.physics_frame
	var accelerated_velocity := room.player.get_real_velocity().x
	expect(absf(accelerated_velocity - base_velocity - baseline * 0.35) < 0.5, "D01 real movement: %.2f -> %.2f" % [base_velocity, accelerated_velocity])
	Input.action_release("move_right")
	_tick_player(3.8)
	expect(room.player.current_speed() > without, "boost remains just before 4 seconds")
	_tick_player(0.21)
	expect(is_equal_approx(room.player.current_speed(), without), "D01 ends after four seconds while request remains active")
	DungeonManager._process(20.1)
	expect(is_equal_approx(room.player.current_speed(), baseline), "permanent request bonus ends on timeout")
	MetaService.levels = base_levels
	_teardown()


func test_d02_d03_real_deliveries_consumption_and_failure() -> void:
	_setup()
	EconomyManager.augments = {"D02": 1, "D03": 1}
	var first := _carry()
	var second := _carry()
	var sp := EconomyManager.run_sp
	_quest()
	expect(first.state == ItemInstance.State.SOLD and second.state == ItemInstance.State.CARRIED and EconomyManager.run_sp == sp + 3, "D02 delivers exactly one pre-carried item and the request pays once")
	expect(EconomyManager.v22_d03_ready, "a request finished by D02 prepares D03")
	ItemManager.bag_size = 4
	var far: Array[ItemInstance] = []
	for index in 3:
		far.append(_spawn(AXE, Vector2(-60 - index * 40, 0)))
	room._click_pick(_spawn())
	expect(far[0].state == ItemInstance.State.CARRIED and far[1].state == ItemInstance.State.CARRIED and far[2].state == ItemInstance.State.INCOMING, "D03 takes the nearest far items first and stops at the bag capacity")
	expect(ItemManager.carried_ids.size() == 4 and not EconomyManager.v22_d03_ready, "a successful fill consumes D03")
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	expect(_pick_batch(2) == 1, "the next pick is a plain one again")
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	_quest()
	var late := _carry()
	expect(late.state == ItemInstance.State.CARRIED and DungeonManager.quests.is_active(), "carrying after the request starts does not give D02")
	expect(_deliver(late) == 1 and EconomyManager.v22_d03_ready, "a manual delivery prepares D03 again")
	_quest()
	DungeonManager._process(20.1)
	expect(EconomyManager.v22_d03_ready, "a timed out request does not cancel a prepared D03")
	_teardown()


func test_d04_sorts_at_half_time_and_delivery_does_not_trigger_a07() -> void:
	_setup()
	var base_levels := MetaService.levels
	MetaService.levels = {"auto_pick": 1, "find_same": 1}
	EconomyManager.augments = {"D04": 1, "A07": 1, "A02": 1, "A04": 1}
	room.use_active_skill("auto_pick")
	expect(room._auto_cd == 0.0, "unavailable target makes auto-pick fail")
	var direct := _carry()
	var twin := _spawn()
	room.use_active_skill("find_same")
	expect(room._find_cd > 0.0 and room._find_views.any(func(view): return view.item == twin), "actual spell succeeds and highlights a matching floor item")
	for index in 3:
		_carry()
	expect(_store(direct) == 1 and shelf.state.total_items() == 1, "one successful cast does not trigger A07")
	var correct_shelf: StorageFacility = room.shelves[1]
	ItemManager.floor_into(_spawn(ORE), correct_shelf.state, 0)
	var delivery := _carry()
	_quest()
	DungeonManager._process(10.0)
	var held := ItemManager.carried_ids.size() - 1
	var sorted := shelf.state.total_items() + held
	expect(held > 0 and _deliver(delivery) == 1, "delivery at exact half time")
	expect(shelf.state.total_items() == sorted and ItemManager.carried_ids.is_empty(), "D04 sorts the whole bag into the shelf that already holds the kind")
	room.player.position = Vector2(260, 300)
	var ores: Array[ItemInstance] = []
	for index in 7:
		ores.append(_carry(ORE))
	direct = _carry()
	var count_before := correct_shelf.state.total_items()
	_store(direct)
	expect(shelf.state.total_items() == sorted + 1, "D04 leaves no extra storage charge for the next store")
	expect(correct_shelf.state.total_items() == count_before and EconomyManager.v22_a07_casts == 1, "delivery no longer triggers A07 and only the successful cast counts")
	expect(EconomyManager.v22_counts["store"] == 2, "neither D04 nor A07 counts as a direct store")
	MetaService.levels = base_levels
	_teardown()


func test_d07_streak_break_save_restore_and_shelf_delivery() -> void:
	_setup()
	EconomyManager.augments = {"D07": 1}
	var delivered := _carry()
	_quest()
	_deliver(delivered)
	expect(EconomyManager.v22_d07_streak == 1 and EconomyManager.v22_d07_allowance() == 0, "one delivery gives no automatic delivery")
	_quest()
	DungeonManager._process(20.1)
	expect(EconomyManager.v22_d07_streak == 0, "timeout breaks the streak")
	var sp := EconomyManager.run_sp
	for index in 3:
		room.player.position = Vector2(255, 300)
		delivered = _carry()
		_quest()
		expect(_deliver(delivered) == 1, "consecutive actual deliveries")
	expect(EconomyManager.run_sp == sp + 9, "delivery SP paid exactly three times")
	SaveService.save_point("village_clear")
	_resume()
	expect(EconomyManager.v22_d07_streak == 3, "the streak survives a restore")
	room.player.position = Vector2(255, 300)
	for index in 4:
		ItemManager.floor_into(_spawn(), shelf.state, 0)
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": QuestRules.line_kind(AXE), "required": 4}], "time_limit": 20.0, "sp": 3})
	expect(shelf.state.total_items() == 2 and DungeonManager.delivery.items.size() == 2 and DungeonManager.quests.is_active(), "a streak of three sends two shelf items once")
	expect(_pick_batch(7) == 1, "the old pickup bonus is gone")
	EconomyManager.v22_run_from_dict({"d04_charge": 4, "d07_streak": 1, "d07_pick": 6, "d07_store": 6})
	expect(EconomyManager.v22_d07_streak == 1 and EconomyManager.v22_d07_allowance() == 0, "old D04 and D07 charges are ignored and the streak is kept")
	_teardown()


func test_r03_inventory_entry_and_taking_at_real_range() -> void:
	_setup()
	var requested := _spawn(load("res://data/items/wooden_sword.tres"))
	var other := _spawn(ORE)
	ItemManager.floor_into(requested, shelf.state, 0)
	ItemManager.floor_into(other, shelf.state, 1)
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": "wooden_sword", "required": 1}], "time_limit": 20.0, "sp": 3})
	var edge := Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y)
	room.player.position = edge + Vector2(0, 96)
	var payload := {"from": "shelf", "ids": [requested.instance_id]}
	EconomyManager.augments = {"R03": 1}
	DungeonManager._process(14.99)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "25% not reached: normal inventory at 96px")
	room.close_inventory()
	DungeonManager._process(0.02)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF, "R03 makes the shelf reachable at 96px through actual inventory entry")
	expect(not room._inventory_accepts("bag", {"from": "shelf", "ids": [other.instance_id]}), "unrelated item stays out of range")
	expect(room._inventory_accepts("bag", payload) and room._inventory_drop("bag", payload)["moved"] == 1, "actual requested item transfers at R03 boundary")
	room.close_inventory()
	room.player.position = edge + Vector2(0, 97)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "97px stays outside doubled range")
	room.close_inventory()
	expect(_deliver(requested) == 1, "requested item can be delivered after retrieval")
	var replacement := _spawn(requested.data)
	ItemManager.floor_into(replacement, shelf.state, 0)
	room.player.position = edge + Vector2(0, 96)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "R03 access ends when the request succeeds")
	_teardown()


func test_fixed_normal_request_and_queued_timeout_with_delivery_cards() -> void:
	_setup()
	EconomyManager.augments = {"D01": 1, "D02": 1, "D03": 1, "D04": 1, "D07": 1}
	var potion := _carry(load("res://data/items/potion_hp.tres"))
	var sword := _carry(load("res://data/items/wooden_sword.tres"))
	var armor := _carry(load("res://data/items/leather_armor.tres"))
	DungeonManager.finish_battle()
	DungeonManager.start_battle()
	DungeonManager.battle_tick(DungeonFlow.ENCOUNTER_SECONDS)  # ADD01: 몬스터와 마주친 뒤에 요청이 나온다
	expect(DungeonManager.quests.is_active(), "D1 battle starts the actual fixed-ID normal request")
	var sp := EconomyManager.run_sp
	_deliver(potion)
	_deliver(sword)
	_deliver(armor)
	expect(sword.state == ItemInstance.State.SOLD and armor.state == ItemInstance.State.SOLD and EconomyManager.run_sp == sp + 2, "fixed-ID request settles once")
	room.player.position = Vector2(255, 300)
	expect(_pick_batch(5, false) >= 5 and not EconomyManager.v22_d03_ready, "the finished fixed-ID request gives D03 via the real next Space pickup")
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	_quest()
	DungeonManager.spawn_quest_now({"quantity": 99, "time_limit": 20, "sp": 3, "potion": "potion_hp"})
	_quest()
	DungeonManager._process(20.1)
	expect(DungeonManager.quests.is_active(), "queued request activates after timeout and unavailable request")
	var item := _carry()
	expect(_deliver(item) == 1, "queued request actually completes")
	room.player.position = Vector2(255, 300)
	expect(EconomyManager.v22_d07_streak == 1 and _pick_batch(6) >= 7, "previous failed requests break the D07 streak but do not block the new D03")
	_teardown()


func test_boss_and_midboss_use_real_portal_and_simultaneous_rewards() -> void:
	_setup()
	EconomyManager.augments = {"D01": 1, "D02": 1, "D03": 1, "D04": 1, "D07": 1}
	DungeonManager.start_dungeon(7)
	var flow := DungeonManager.flow
	expect(not flow.midboss_battles.is_empty(), "dungeon has a midboss")
	if flow.midboss_battles.is_empty():
		_teardown()
		return
	var potion: ItemData = load("res://data/items/%s.tres" % DungeonRules.potion_for(7))
	var sp := EconomyManager.run_sp
	for battle in [flow.midboss_battles[0], flow.battle_total]:
		flow.state = DungeonFlow.State.READY
		room.player.position = Vector2(255, 300)
		for index in 8:
			_carry(potion)
		flow.battle_index = int(battle) - 1
		DungeonManager.start_battle()
		var last := DungeonManager.quests.quest
		DungeonManager.boss_tick(2.0)
		var quest := DungeonManager.quests.quest
		expect(quest != null and quest != last and flow.is_any_boss_battle(), "scheduled boss-class request")
		if quest == null or quest == last:
			_teardown()
			return
		var ids := ItemManager.carried_ids.duplicate()
		for index in quest.total_quantity() - 1:  # D02 가 시작할 때 1개를 전달했다
			_deliver(ItemManager.items[ids[index]])
		expect(quest.status == Quest.Status.SUCCESS, "actual boss-class request is fulfilled using the portal")
		sp += quest.reward_sp
		expect(EconomyManager.run_sp == sp, "one SP settlement per boss request")
	room.player.position = Vector2(255, 300)
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	var before_pick: int = EconomyManager.v22_counts["pick"]
	var collected := _pick_batch(12)
	expect(collected == mini(13, ItemManager.capacity()), "D03 fills the bag, took %d" % collected)
	expect(EconomyManager.v22_counts["pick"] == before_pick + 1 and EconomyManager.v22_d07_streak == 2 and _pick_batch(1) == 1, "auxiliary pickups are not direct picks and D07 no longer adds pickups")
	_teardown()


func test_d03_ready_persists_through_sleep_resume() -> void:
	_setup()
	EconomyManager.augments = {"D03": 1}
	var item := _carry()
	_quest()
	_deliver(item)
	DungeonManager.flow.battle_index = DungeonManager.flow.battle_total
	DungeonManager.finish_battle()
	room.growth._request_skip()
	room.growth._request_skip()
	_resume()
	expect(DungeonManager.flow.state == DungeonFlow.State.SLEEP, "actual sleep checkpoint restored")
	expect(EconomyManager.v22_d03_ready, "a prepared D03 survives the sleep checkpoint")
	room.player.position = Vector2(255, 300)
	_spawn(AXE, Vector2(-60, 0))
	room._click_pick(_spawn())
	expect(ItemManager.carried_ids.size() > 1 and not EconomyManager.v22_d03_ready, "the restored D03 fills once")
	EconomyManager.v22_run_from_dict({"d02_charge": 3, "d02_pending": true, "d03_left": 4.0})
	expect(not EconomyManager.v22_d03_ready and EconomyManager.v22_timers.is_empty(), "old D02 and D03 save values do not trigger the new effects")
	_teardown()

func test_late_delivery_gives_no_d04_sort_and_no_a07_store() -> void:
	_setup()
	EconomyManager.augments = {"D04": 1, "A07": 1}
	var delivered := _carry()
	_quest()
	DungeonManager._process(10.01)
	_deliver(delivered)
	SaveService.save_point("village_clear")
	_resume()
	room.player.position = Vector2(255, 300)
	var other_shelf: StorageFacility = room.shelves[1]
	ItemManager.floor_into(_spawn(ORE), other_shelf.state, 0)
	ItemManager.floor_into(_spawn(ORE), other_shelf.state, 1)
	var direct := _carry()
	for i in 8:
		_carry(ORE)
	expect(_store(direct) == 1 and shelf.state.total_items() == 1, "late delivery does not give D04")
	expect(other_shelf.state.total_items() == 2 and ItemManager.carried_ids.size() == 8, "delivery no longer gives A07 a bonus store")
	direct = ItemManager.items[ItemManager.carried_ids[0]]
	expect(_store(direct, 1) == 1 and other_shelf.state.total_items() == 2, "later stores get no A07 add-on either")
	_teardown()


func test_debug_request_grants_d01_until_elapsed_or_new_run() -> void:
	_setup()
	EconomyManager.augments = {"D01": 1}
	var baseline := room.player.current_speed()
	DungeonManager.debug_spawn_quest()
	expect(DungeonManager.quests.is_active() and room.player.current_speed() > baseline, "debug-spawned request invokes the same start effects")
	_tick_player(1.0)
	SaveService.save_point("village_clear")
	_resume()
	expect(room.player.current_speed() > baseline, "remaining D01 yields actual speed after checkpoint restoration")
	_tick_player(2.99)
	expect(room.player.current_speed() > baseline, "D01 did not expire before its restored remainder")
	_tick_player(0.02)
	expect(is_equal_approx(room.player.current_speed(), baseline), "D01 ends according to remaining time")
	if DungeonManager.quests.is_active():
		DungeonManager._process(DungeonManager.quests.quest.remaining + 0.01)
	_quest()
	expect(room.player.current_speed() > baseline, "next request starts a new boost")
	room.free()
	_setup()
	expect(is_equal_approx(room.player.current_speed(), baseline), "new game has no lingering augment speed")
	_teardown()
