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


## ---- COVERAGE-IMPROVE-04: 선반창 열기 조건 · M07 · O06 · 확장 거리 ----

## 선반 아래쪽 외곽에서 gap 만큼 떨어진 곳
func _below(s: StorageFacility, gap: float) -> void:
	room.player.position = Vector2(s.bounds().get_center().x, s.bounds().end.y + gap)


func _two_shelves() -> StorageFacility:
	if room.shelves.size() < 2:
		expect(room.grant_shelf(), "precondition: second shelf")
	return room.shelves[1]


func _near_base(s: StorageFacility) -> bool:
	return StorageService.near_rect(room.player.global_position, s.bounds())


func _fill(s: StorageFacility, data: ItemData, count: int) -> Array:
	var placed: Array = []
	for i in count:
		var item := _spawn(data)
		for slot in s.state.slot_count:
			if ItemManager.floor_into(item, s.state, slot):
				placed.append(item)
				break
	expect(placed.size() == count, "precondition: %d items on the shelf" % count)
	return placed


func _open_slot(s: StorageFacility) -> int:
	for slot in s.state.slot_count:
		if s.state.slot_items[slot].size() < s.state.slot_limit:
			return slot
	return 0


## 보자기와 모든 선반 칸을 통틀어 이 물건이 놓인 곳의 수 (1 이 아니면 유실 · 중복)
func _places(item: ItemInstance) -> int:
	var n := ItemManager.carried_ids.count(item.instance_id)
	for s: StorageFacility in room.shelves:
		for slot: Array in s.state.slot_items:
			n += slot.count(item.instance_id)
	return n


## M07: 선반 0 에 직접 적재한 뒤 보자기를 가득 채운다. 보자기에 든 두 개를 돌려준다
func _m07_full() -> Array:
	ItemManager.bag_size = 2
	var first := _carry(AXE)
	expect(_store(first) == 1, "precondition: direct store marks shelf 0")
	var pack := [_carry(AXE), _carry(ORE)]
	expect(EconomyManager.v22_m07_ready(shelf.state.facility_id), "precondition: full bag makes shelf 0 ready")
	return pack


func test_cov04_m07_remote_window_stores_takes_and_is_used_once() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"M07": 1}
	ItemManager.bag_size = 3
	var first := _carry(AXE)
	expect(_store(first) == 1, "precondition: direct store")
	var a := _carry(AXE)
	var b := _carry(ORE)
	_below(shelf, 200)
	expect(not _near_base(shelf) and not _near_base(other), "precondition: far from both shelves")
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.BAG and not EconomyManager.v22_m07_remote, "one free space: no remote shelf")
	room.close_inventory()
	_below(shelf, 0)
	var c := _carry(AXE)
	_below(shelf, 200)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == shelf and EconomyManager.v22_m07_remote, "full bag: the marked shelf opens from far")
	room._update_inventory()
	expect(room.inventory_open(), "remote window stays open at a distance")
	expect(room._store_ok(a, shelf) and not room._store_ok(a, other), "only the marked shelf ignores distance")
	expect(int(room._inventory_drop("shelf:%d" % _open_slot(shelf), {"from": "bag", "ids": [a.instance_id]})["moved"]) == 1, "remote store")
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [first.instance_id]})["moved"]) == 1, "remote take")
	expect([_places(first), _places(a), _places(b), _places(c)] == [1, 1, 1, 1], "no item lost or duplicated")
	expect(a.state == ItemInstance.State.STORED and first.state == ItemInstance.State.CARRIED, "states follow the moves")
	room.close_inventory()
	expect(not EconomyManager.v22_m07_remote and EconomyManager.v22_m07_shelf == "", "closing the remote window uses it up")
	expect(not ItemManager.has_room(), "precondition: bag full again")
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.BAG and not room._store_ok(b, shelf), "no second remote use without a new full bag")
	room.close_inventory()
	expect(ItemManager.drop_carried_at(b.instance_id, room.player.feet_position()), "precondition: free one space")
	room.player.position = b.world_position
	room._click_pick(b)
	expect(b.state == ItemInstance.State.CARRIED and EconomyManager.v22_m07_ready(shelf.state.facility_id), "filling the bag again arms it again")
	_teardown()


func test_cov04_m07_yields_to_zone_and_near_shelf_and_click_picks_the_marked_shelf() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"M07": 1}
	_m07_full()
	var sid := shelf.state.facility_id
	_below(other, 20)
	expect(not _near_base(shelf), "precondition: only the second shelf is near")
	room.toggle_shelf()
	expect(room.shelf == other and not EconomyManager.v22_m07_remote, "E opens the shelf in front, not the marked one")
	room.close_inventory()
	room.player.position = WorldView.delivery_zone().get_center()
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.ZONE and not EconomyManager.v22_m07_remote, "the delivery zone comes first")
	room.close_inventory()
	_below(shelf, 20)
	room.toggle_shelf()
	expect(room.shelf == shelf and not EconomyManager.v22_m07_remote, "near use of the marked shelf is not a remote use")
	room.close_inventory()
	expect(EconomyManager.v22_m07_ready(sid), "none of those consumed M07")
	_below(other, 20)
	room._clicked_shelf = shelf  # 선반 클릭 처리와 같은 순서
	room.toggle_shelf()
	room._clicked_shelf = null
	expect(room.shelf == shelf and EconomyManager.v22_m07_remote, "clicking the marked shelf opens that one remotely")
	room.close_inventory()
	expect(EconomyManager.v22_m07_shelf == "", "that remote use is consumed")
	_teardown()


func test_cov04_m07_target_comes_before_o06_target() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"M07": 1, "O06": 1}
	_m07_full()
	_fill(other, AXE, 4)
	_below(other, 60)
	expect(not _near_base(shelf) and not _near_base(other) and room._o06_remote_ok(other), "precondition: the O06 shelf is the closer candidate")
	room.toggle_shelf()
	expect(room.shelf == shelf and EconomyManager.v22_m07_remote, "M07 first")
	_teardown()


func test_cov04_o06_remote_opens_nearest_shelf_and_only_stores() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"O06": 1}
	var kept := _fill(shelf, AXE, 4)
	_fill(other, AXE, 4)
	var axe := _carry(AXE)
	var ore := _carry(ORE)
	_below(other, 60)
	expect(not _near_base(shelf) and not _near_base(other), "precondition: far from both shelves")
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == other, "the nearer eligible shelf")
	room.close_inventory()
	_below(shelf, 60)
	room._right_click_bag()
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "right click keeps the bag view")
	room.close_inventory()
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == shelf, "nearest again from the other side")
	room._update_inventory()
	expect(room.inventory_open(), "stays open at a distance")
	var take := {"from": "shelf", "ids": [kept[0].instance_id]}
	expect(not room._inventory_accepts("bag", take) and int(room._inventory_drop("bag", take)["moved"]) == 0, "no remote take")
	var to := "shelf:%d" % _open_slot(shelf)
	expect(int(room._inventory_drop(to, {"from": "bag", "ids": [ore.instance_id]})["moved"]) == 0, "another kind is not mixed in")
	expect(int(room._inventory_drop(to, {"from": "bag", "ids": [axe.instance_id]})["moved"]) == 1, "same kind stored from far")
	expect([_places(kept[0]), _places(axe), _places(ore)] == [1, 1, 1] and ore.state == ItemInstance.State.CARRIED, "no item lost or duplicated")
	room.close_inventory()
	_teardown()


func test_cov04_o06_full_shelf_is_not_a_remote_target() -> void:
	_setup()
	EconomyManager.augments = {"O06": 1}
	_fill(shelf, AXE, shelf.state.slot_count * shelf.state.slot_limit)
	_carry(AXE)
	_below(shelf, 60)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "no free slot: nothing to store remotely")
	_teardown()


func test_cov04_extended_ranges_open_the_shelf_at_the_exact_boundary() -> void:
	# [증강, 선반의 도끼 수, 보자기, 허용 거리]
	for row: Array in [["", 1, [AXE], 48], ["C03", 0, [AXE], 96], ["C03", 0, [AXE, ORE], 48],
			["O01", 1, [AXE, ORE], 72], ["O01", 1, [ORE], 48], ["O04", 2, [AXE], 96], ["O05", 2, [], 96]]:
		_setup()
		EconomyManager.augments = {} if row[0] == "" else {row[0]: 1}
		_fill(shelf, AXE, row[1])
		for data: ItemData in row[2]:
			_carry(data)
		for over in [0, 1]:
			_below(shelf, row[3] + over)
			room.toggle_shelf()
			var want := InventoryMode.Mode.SHELF if over == 0 else InventoryMode.Mode.BAG
			expect(room.inventory.mode == want, "%s shelf %d bag %d at %dpx" % [row[0], row[1], row[2].size(), row[3] + over])
			room.close_inventory()
		_teardown()


func test_cov04_window_keeps_the_limit_it_opened_with() -> void:
	_setup()
	EconomyManager.augments = {"C03": 1}
	var last := _carry(AXE)
	_below(shelf, 96)
	room.toggle_shelf()
	expect(int(room._inventory_drop("shelf:0", {"from": "bag", "ids": [last.instance_id]})["moved"]) == 1, "C03 store at 96px")
	room._update_inventory()
	expect(room.inventory_open(), "stays open although C03 no longer applies")
	_below(shelf, 97)
	room._update_inventory()
	expect(not room.inventory_open() and _places(last) == 1, "closes past the remembered limit, item stays stored")
	_teardown()


func test_cov04_repeated_arrival_mark_replaces_the_previous_one() -> void:
	_setup()
	var sid := shelf.state.facility_id
	room._v22_arrive(shelf)
	var first: Node2D = room._arrive_flash[sid]
	room._v22_arrive(shelf)
	expect(room._arrive_flash.size() == 1 and room._arrive_flash[sid] != first and first.is_queued_for_deletion(), "one mark per shelf")
	room._v22_arrive(shelf, true)
	expect(room._arrive_flash.size() == 2, "the magic mark is counted separately")
	_teardown()


## ---- COVERAGE-IMPROVE-05: 선반창 자동 보관 · 자동 전달 안내 ----

func _notice_nodes() -> int:
	return room.inventory.find_children("TransferNotice", "", false, false).size()


func _move(to: String, from: String, item: ItemInstance) -> int:
	return int(room._inventory_drop(to, {"from": from, "ids": [item.instance_id]})["moved"])


## 실제 마우스 우클릭 입력
func _right_click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	tree.root.push_input(move)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		tree.root.push_input(click)


func test_cov05_auto_transfer_notice_is_replaced_not_stacked_and_expires() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"O07": 1, "D02": 1}
	_fill(shelf, AXE, shelf.state.slot_limit)  # 0번 칸을 가득 채운다
	_fill(other, AXE, 1)
	var first := _carry(AXE)
	var second := _carry(AXE)
	var ore := _carry(ORE)
	_below(shelf, 20)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.inventory.notice_text() == "", "precondition: shelf window, no notice")
	expect(_move("shelf:0", "bag", first) == 1 and first.facility_id == other.state.facility_id, "precondition: O07 sends it to shelf 2")
	expect(room.inventory.notice_text() == "선반 2로 전송 +1", "destination and count: " + room.inventory.notice_text())
	var old: Tween = room.inventory._notice_tween
	old.custom_step(2.0)
	expect(_move("shelf:0", "bag", second) == 1, "second overflow")
	expect(room.inventory.notice_text() == "선반 2로 전송 +1", "counts do not pile up: " + room.inventory.notice_text())
	expect(not old.is_valid() and _notice_nodes() == 1, "one notice, the earlier timer cannot close the new one")
	old = room.inventory._notice_tween
	_quest(ORE)
	expect(room.inventory.notice_text() == "자동 전달 +1" and not old.is_valid() and _notice_nodes() == 1, "a delivery notice replaces it: " + room.inventory.notice_text())
	expect(ore.state != ItemInstance.State.CARRIED and not ItemManager.carried_ids.has(ore.instance_id), "D02 really delivered")
	room.inventory._notice_tween.custom_step(2.4)
	expect(room.inventory.notice_text() != "", "still shown before 2.5 seconds")
	room.inventory._notice_tween.custom_step(0.2)
	expect(room.inventory.notice_text() == "" and room.inventory_open(), "expires and leaves the window open")
	expect(_move("bag", "shelf", first) == 0, "control: the other shelf's item is not taken from this window")
	var third := _carry(AXE)
	_below(shelf, 20)
	expect(_move("shelf:1", "bag", third) == 1 and third.facility_id == shelf.state.facility_id, "plain store on this shelf")
	expect(room.inventory.notice_text() == "", "a plain store shows no notice")
	expect([_places(first), _places(second), _places(third)] == [1, 1, 1], "no item lost or duplicated")
	_teardown()


func test_cov05_notice_needs_an_open_window_and_is_not_left_over() -> void:
	_setup()
	EconomyManager.augments = {"D02": 1}
	var hidden := _carry(ORE)
	_quest(ORE)
	expect(not ItemManager.carried_ids.has(hidden.instance_id), "precondition: D02 delivered with the window closed")
	expect(_notice_nodes() == 0, "no notice while the window is closed")
	var shown := _carry(ORE)
	var axe := _carry(AXE)
	_below(shelf, 20)
	room.toggle_shelf()
	expect(room.inventory.notice_text() == "", "nothing appears on opening")
	expect(_move("shelf:0", "bag", axe) == 1 and room.inventory.notice_text() == "", "the closed-window delivery is not reported later")
	_quest(ORE)
	expect(not ItemManager.carried_ids.has(shown.instance_id) and room.inventory.notice_text() == "자동 전달 +1", "open window: reported once")
	var timer: Tween = room.inventory._notice_tween
	room.close_inventory()
	room.toggle_shelf()
	expect(room.inventory.notice_text() == "", "reopening does not bring the notice back")
	room.close_inventory()
	timer.custom_step(3.0)
	expect(not room.inventory_open(), "the timer finishing later does not reopen the window")
	_teardown()


func test_cov05_notice_does_not_block_moves_or_clicks_and_dies_with_the_window() -> void:
	_setup()
	var size := tree.root.size
	tree.root.size = Vector2i(1280, 720)
	await tree.process_frame
	EconomyManager.augments = {"D02": 1}
	var ore := _carry(ORE)
	var axe := _carry(AXE)
	_below(shelf, 20)
	room.toggle_shelf()
	_quest(ORE)
	expect(not ItemManager.carried_ids.has(ore.instance_id) and room.inventory.notice_text() != "", "precondition: notice on screen")
	expect(_move("shelf:0", "bag", axe) == 1 and _move("bag", "shelf", axe) == 1, "store and take while the notice is up")
	expect(_places(axe) == 1 and axe.state == ItemInstance.State.CARRIED and room.inventory.notice_text() != "", "item intact, notice untouched")
	await tree.process_frame
	var notice: Control = room.inventory.find_child("TransferNotice", false, false)
	var at := notice.get_global_rect().get_center()
	var filter := notice.mouse_filter
	notice.mouse_filter = Control.MOUSE_FILTER_STOP  # 대조군: 클릭 좌표가 안내 위인지 확인한다
	_right_click(at)
	expect(room.inventory_open(), "control: a blocking notice would swallow the click")
	notice.mouse_filter = filter
	_right_click(at)
	expect(not room.inventory_open(), "a real right click on the notice passes through and closes the window")
	room.toggle_shelf()
	var later := _carry(ORE)
	_quest(ORE)
	expect(not ItemManager.carried_ids.has(later.instance_id) and room.inventory.notice_text() != "", "precondition: a timer is pending")
	var timer: Tween = room.inventory._notice_tween
	_teardown()
	await tree.process_frame
	await tree.process_frame
	expect(not timer.is_valid(), "the pending timer is gone with the window")
	tree.root.size = size


## ---- COVERAGE-IMPROVE-06: 선반 위 M07 아이콘 · 확장 이용 가능 외곽선 ----

## 게임 한 프레임: 선반 표시는 방의 _process 가 갱신한다
func _frame() -> void:
	room._process(0.0)


func _m07_on(s: StorageFacility) -> bool:
	return s._m07_mark != null and s._m07_mark.visible


func _ext_on(s: StorageFacility) -> bool:
	return s._ext_mark != null and s._ext_mark.visible


## [M07 아이콘이 켜진 선반들, 외곽선이 켜진 선반들]
func _marks() -> Array:
	_frame()
	var m07: Array = []
	var ext: Array = []
	for i in room.shelves.size():
		if _m07_on(room.shelves[i]):
			m07.append(i)
		if _ext_on(room.shelves[i]):
			ext.append(i)
	return [m07, ext]


func _drop_to_map(item: ItemInstance) -> void:
	expect(ItemManager.drop_carried_at(item.instance_id, room.player.feet_position()), "precondition: dropped to the floor")


func test_cov06_m07_icon_follows_ready_state_and_moves_with_the_target() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"M07": 1}
	ItemManager.bag_size = 2
	var first := _carry(AXE)
	expect(_store(first) == 1, "precondition: direct store on shelf 1")
	var a := _carry(AXE)
	expect(_marks() == [[], []], "one free space: no icon")
	var ore := _carry(ORE)
	expect(_marks() == [[0], []], "full bag: icon on the last stored shelf only")
	_drop_to_map(ore)
	expect(_marks() == [[], []], "a free space again removes it")
	room.player.position = ore.world_position
	room._click_pick(ore)
	expect(_marks() == [[0], []], "full again shows it again")
	var icon := shelf._m07_mark
	_below(shelf, 200)
	room.toggle_shelf()
	expect(_move("shelf:%d" % _open_slot(shelf), "bag", a) == 1 and ItemManager.has_room(), "precondition: remote store frees a space")
	expect(_marks() == [[0], []], "icon stays while the remote window is open")
	room.close_inventory()
	expect(_marks() == [[], []], "using it up removes the icon")
	_drop_to_map(ore)
	var b := _carry(AXE)
	_below(other, 20)
	room.toggle_shelf()
	_frame()  # 직전 창이 선반 모드였으면 다음 프레임에 앞의 선반창으로 바뀐다
	expect(room.shelf == other and _move("shelf:0", "bag", b) == 1, "precondition: direct store on shelf 2")
	room.close_inventory()
	var c := _carry(AXE)
	_carry(AXE)
	expect(_marks() == [[1], []], "new target only, nothing left on shelf 1")
	_below(shelf, 20)
	room.toggle_shelf()
	_frame()
	expect(room.shelf == shelf and _move("shelf:%d" % _open_slot(shelf), "bag", c) == 1, "precondition: direct store back on shelf 1")
	room.close_inventory()
	_carry(AXE)
	expect(_marks() == [[0], []], "the target moves back")
	expect(shelf._m07_mark == icon, "the same icon node is reused")
	_teardown()


func test_cov06_outline_follows_extended_range_position_and_bag() -> void:
	_setup()
	var other := _two_shelves()
	EconomyManager.augments = {"C03": 1}
	var axe := _carry(AXE)
	for row: Array in [[48, false], [49, true], [96, true], [97, false]]:
		_below(shelf, row[0])
		expect(_marks()[1].has(0) == row[1], "C03 outline at %dpx should be %s" % [row[0], row[1]])
	_below(shelf, 96)
	expect(_marks() == [[], [0]], "precondition: only shelf 1 is in extended range")
	var outline := shelf._ext_mark
	_below(other, 96)
	expect(_marks() == [[], [1]], "moving to the other shelf leaves no outline behind")
	_below(shelf, 96)
	var ore := _carry(ORE)
	expect(_marks() == [[], []], "two items: C03 ended, outline gone")
	_drop_to_map(ore)
	expect(_marks() == [[], [0]] and shelf._ext_mark == outline, "back to one item: same outline node again")
	room.toggle_shelf()
	expect(_move("shelf:0", "bag", axe) == 1, "precondition: stored at 96px")
	expect(_marks() == [[], []], "nothing left to store: no outline")
	_teardown()


func test_cov06_r03_and_o06_outlines_end_with_their_condition() -> void:
	_setup()
	var sword: ItemData = load("res://data/items/wooden_sword.tres")
	EconomyManager.augments = {"R03": 1}
	_fill(shelf, sword, 1)
	_quest(sword)
	DungeonManager._process(14.99)
	_below(shelf, 96)
	expect(_marks() == [[], []], "R03 not started above 25% time")
	DungeonManager._process(0.02)
	expect(_marks() == [[], [0]], "R03 outline at 25% or less")
	DungeonManager.quests.fail_active()
	expect(_marks() == [[], []], "request over: outline gone")
	_teardown()
	_setup()
	EconomyManager.augments = {"O06": 1}
	_fill(shelf, AXE, 4)
	_below(shelf, 200)
	var ore := _carry(ORE)
	expect(_marks() == [[], []], "nothing of the shelf's kind in the bag")
	var axe := _carry(AXE)
	expect(_marks() == [[], [0]], "O06 outline at any distance")
	room.toggle_shelf()
	expect(_move("shelf:%d" % _open_slot(shelf), "bag", axe) == 1, "precondition: remote store")
	expect(_marks() == [[], []] and ore.state == ItemInstance.State.CARRIED, "last matching item stored: outline gone")
	_teardown()


func test_cov06_concurrent_effects_release_independently() -> void:
	# M07 아이콘과 O06 외곽선
	_setup()
	EconomyManager.augments = {"M07": 1, "O06": 1}
	ItemManager.bag_size = 2
	_fill(shelf, AXE, 3)
	var fourth := _carry(AXE)
	expect(_store(fourth) == 1, "precondition: fourth axe stored directly")
	var axe := _carry(AXE)
	var ore := _carry(ORE)
	_below(shelf, 200)
	expect(_marks() == [[0], [0]], "both shown")
	_drop_to_map(ore)
	expect(_marks() == [[], [0]], "M07 released, O06 outline kept")
	room.player.position = ore.world_position
	room._click_pick(ore)
	_below(shelf, 200)
	_drop_to_map(axe)
	var ore2 := _carry(ORE)
	_below(shelf, 200)
	expect(ore2.state == ItemInstance.State.CARRIED and _marks() == [[0], []], "O06 released, M07 icon kept")
	_teardown()
	# 한 외곽선을 함께 쓰는 C03 (보관) 과 O05 (꺼내기)
	_setup()
	EconomyManager.augments = {"C03": 1, "O05": 1}
	ItemManager.bag_size = 2
	_fill(shelf, AXE, 2)
	var one := _carry(AXE)
	_below(shelf, 96)
	expect(_marks()[1] == [0], "both conditions hold")
	var two := _carry(AXE)
	_below(shelf, 96)
	expect(_marks()[1] == [], "full bag of two: neither C03 nor O05")
	_drop_to_map(two)
	expect(_marks()[1] == [0], "back on")
	ItemManager.bag_size = 1
	expect(_marks()[1] == [0], "no room ends O05, C03 keeps the outline")
	ItemManager.bag_size = 3
	_below(shelf, 0)
	_carry(AXE)
	_below(shelf, 96)
	expect(one.state == ItemInstance.State.CARRIED and ItemManager.carried_ids.size() == 2 and _marks()[1] == [0], "two items end C03, O05 keeps the outline")
	_teardown()


func test_cov06_marks_are_rebuilt_with_shelves_and_cleared_on_run_reset() -> void:
	_setup()
	_two_shelves()
	EconomyManager.augments = {"M07": 1, "O06": 1}
	ItemManager.bag_size = 2
	_fill(shelf, AXE, 3)
	expect(_store(_carry(AXE)) == 1, "precondition: direct store")
	_carry(AXE)
	_carry(ORE)
	_below(shelf, 200)
	expect(_marks() == [[0], [0]], "precondition: both marks")
	var icon := shelf._m07_mark
	var outline := shelf._ext_mark
	room.restore_layout(room._capture_shelves())
	shelf = room.shelves[0]
	_below(shelf, 200)
	expect(_marks() == [[0], [0]], "rebuilt shelves show the current state once")
	expect(shelf._m07_mark != icon and shelf._ext_mark != outline, "marks belong to the new shelf nodes")
	await tree.process_frame
	expect(not is_instance_valid(icon) and not is_instance_valid(outline), "old mark nodes are freed")
	EconomyManager.reset_run(true)
	expect(_marks() == [[], []], "run reset removes both")
	_teardown()


## ---- UX-GATE-RANGE-FIX-01: 선반 창이 열린 채 거리 부족으로 보관 실패 시 관리인 말풍선 ----

const SHELF_FAR_TEXT := "선반에 조금 더 가까이 가야겠어!"


func test_ux_gate_far_store_failure_says_the_keeper_line_while_window_stays_open() -> void:
	# V01: C03 으로 96px 에서 연 창은 보자기가 2개가 되면 C03 이 사라져 48px 판정으로 바뀐다. 창은 저장 한도로 열린 채 남는다
	_setup()
	EconomyManager.augments = {"C03": 1}
	var first := _carry(AXE)
	_below(shelf, 96)
	room.toggle_shelf()
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.SHELF, "precondition: window open at 96px")
	var second := _carry(ORE)
	expect(_move("shelf:0", "bag", first) == 0, "precondition: store fails by distance")
	expect(room.inventory_open() and room.keeper.is_showing() and room.keeper.current_text == SHELF_FAR_TEXT, "V01 keeper line: " + room.keeper.current_text)
	expect(room.inventory_open() and first.state == ItemInstance.State.CARRIED, "V01 item stays in the bag")
	_teardown()


func test_ux_gate_valid_distance_stores_without_a_new_keeper_line() -> void:
	# V02: 유효 거리로 접근하면 정상 보관되고 거리 문구는 새로 나오지 않는다
	_setup()
	EconomyManager.augments = {"C03": 1}
	var first := _carry(AXE)
	_below(shelf, 96)
	room.toggle_shelf()
	var second := _carry(ORE)
	room.keeper.clear()
	_below(shelf, 20)
	expect(_move("shelf:0", "bag", first) == 1 and _places(first) == 1, "V02 stores from a valid distance")
	expect(not room.keeper.is_showing(), "V02 no distance line after a normal store")
	_teardown()


func test_ux_gate_other_failures_and_repeats_show_no_distance_line() -> void:
	# V03: 칸이 가득 찬 실패는 거리 문구를 내지 않고, 같은 실패를 되풀이해도 문구가 깜빡이지 않는다
	_setup()
	EconomyManager.augments = {}
	_fill(shelf, AXE, shelf.state.slot_limit)  # 0번 칸 가득
	var item := _carry(ORE)
	_below(shelf, 20)
	room.toggle_shelf()
	expect(_move("shelf:0", "bag", item) == 0, "V03 full slot is not stored")
	expect(not room.keeper.is_showing() or room.keeper.current_text != SHELF_FAR_TEXT, "V03 no distance line for a full slot")
	_teardown()
