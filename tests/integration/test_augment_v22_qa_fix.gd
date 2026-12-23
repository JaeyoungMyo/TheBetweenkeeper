extends TestBase

var tree: SceneTree
const ITEM := preload("res://data/items/battle_hammer.tres")


func _game() -> Node:
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	GameSession.continue_requested = false
	return room


func _clear_floor(room: Node) -> void:
	for view in room.views.values():
		view.free()
	room.views.clear()
	ItemManager.reset_run()


func _shelf_drop(room: Node, item: ItemInstance) -> Dictionary:
	return room._inventory_drop("shelf:0", {"from": "bag", "ids": [item.instance_id]})


func test_fresh_game_and_legacy_save_keep_their_own_rules() -> void:
	var room = _game()
	expect(EconomyManager.v22_mode, "fresh game starts V2.2 without a test flag")
	DungeonManager.flow.battle_index = DungeonManager.flow.battle_total
	DungeonManager.finish_battle()
	expect(room.growth.panel.visible and EconomyManager.v22.offer_ids.size() == 3, "normal game opens a V2.2 offer")
	var save := SaveService.load_save()
	expect(not save.is_empty() and EconomyManager.v22_mode, "V2.2 save keeps its mode")
	save.erase("v22_mode")
	save.erase("v22")
	save["augments"] = {"swift": 1}
	SaveData.restore(save)
	expect(not EconomyManager.v22_mode and EconomyManager.augments == {"swift": 1}, "legacy saves keep legacy mode and augments")
	room.free()


func test_direct_mouse_and_space_apply_the_same_effects() -> void:
	for mouse in [true, false]:
		var room = _game()
		_clear_floor(room)
		ItemManager.bag_size = 12
		EconomyManager.augments = {"C01": 1, "A02": 1, "O02": 1}
		EconomyManager.v22_a02_arm()
		EconomyManager.v22_on_shelves_full()
		var item: ItemInstance
		for index in 8:
			var spawned: ItemInstance = room.add_item(ITEM, room.player.position)
			if index == 0:
				item = spawned
		if mouse:
			room._click_pick(item)
		else:
			room._pick_nearest()
		expect(ItemManager.carried_ids.size() == 7 and EconomyManager.v22_counts["pick"] == 1, "direct pick and its six bonus pickups, mouse=%s" % mouse)
		expect(ItemManager.action_source == "direct" and EconomyManager.v22_o02_pending() == 0 and EconomyManager.v22_a02_pending() == 0, "source and consumed charges, mouse=%s" % mouse)
		room.free()


func test_failed_cast_leaves_augment_state_untouched() -> void:
	var room = _game()
	_clear_floor(room)
	var levels := MetaService.levels
	MetaService.levels = {"find_same": 1, "auto_pick": 1}
	EconomyManager.augments = {"A02": 1, "A04": 1}
	var held = room.add_item(ITEM, room.player.position)  # P22: 빈손 발동은 금지되므로 아이템을 든 상태에서 쓴다
	room.get_tree().root.get_node("ItemManager").try_pick_up(held, held.world_position)
	room.use_active_skill("find_same")
	var cooldown: float = room._find_cd
	expect(cooldown > 0 and EconomyManager.v22_a02_pending() == 3, "successful cast arms A02")
	EconomyManager.v22_a02_done()
	for index in 4:
		room.use_active_skill("find_same")
		room.use_active_skill("auto_pick")
		room.use_active_skill("time_stop")
	expect(EconomyManager.v22_a02_pending() == 0 and EconomyManager.v22_a04_last == "find_same" and room._find_cd == cooldown, "cooldown, empty and locked casts do not trigger any effect")
	room.add_item(ITEM, room.player.position)
	room.use_active_skill("auto_pick")
	expect(room._auto_cd > 0 and is_equal_approx(room._find_cd, cooldown * 0.8), "second successful spell applies A04 to the prior one")
	MetaService.levels = levels
	room.free()


func test_a06_auxiliary_pickups_do_not_charge_a03() -> void:
	var room = _game()
	_clear_floor(room)
	ItemManager.bag_size = 12
	EconomyManager.augments = {"A03": 1, "A06": 1}
	EconomyManager.v22_timers["A06"] = 5.0
	var first: ItemInstance = room.add_item(ITEM, room.player.position + Vector2(140, 0))
	for index in 7:
		room.add_item(ITEM, first.world_position)
	room._click_pick(first)
	expect(ItemManager.carried_ids.size() == 1 and EconomyManager.v22_counts["pick"] == 1, "A06 picks only the clicked item")
	expect(not EconomyManager.v22_timers.has("A03") and ItemManager.action_source == "direct", "one new pickup does not start A03 or leak the source")
	room.free()


func test_shelf_edge_pickup_and_single_shelf_completion() -> void:
	var room = _game()
	var shelf: StorageFacility = room.shelves[0]
	var state := shelf.state
	room.player.position = shelf.global_position
	EconomyManager.augments = {"A05": 1, "O02": 1}
	EconomyManager.v22_a05_progress = 7
	var bounds := shelf.bounds()
	var edge := Vector2(bounds.get_center().x, bounds.end.y)
	var near: ItemInstance = room.add_item(ITEM, edge + Vector2(-12, 23))
	var exact: ItemInstance = room.add_item(ITEM, edge + Vector2(0, 24))
	var far: ItemInstance = room.add_item(ITEM, edge + Vector2(12, 25))
	expect(near.world_position.y == edge.y + 23 and exact.world_position.y == edge.y + 24 and far.world_position.y == edge.y + 25, "floor placement preserves boundary test coordinates")
	var direct: ItemInstance = room.add_item(ITEM, room.player.position)
	ItemManager.try_pick_up(direct, direct.world_position)
	expect(_shelf_drop(room, direct)["moved"] == 1, "direct shelf placement succeeds")
	expect(near.state == ItemInstance.State.STORED and exact.state == ItemInstance.State.STORED and far.state == ItemInstance.State.STORED, "A05 has no distance limit")
	far = room.add_item(ITEM, edge + Vector2(12, 25))
	for slot in state.slot_count:
		while state.slot_items[slot].size() < state.slot_limit - 1 or (slot > 0 and state.slot_items[slot].size() < state.slot_limit):
			var filler: ItemInstance = room.add_item(ITEM, edge + Vector2(0, 40))
			ItemManager.floor_into(filler, state, slot)
	var last: ItemInstance = room.add_item(ITEM, edge + Vector2(0, 40))
	ItemManager.try_pick_up(last, last.world_position)
	EconomyManager.v22_a05_progress = 7
	expect(_shelf_drop(room, last)["moved"] == 1 and EconomyManager.v22_o02_pending() == 2, "O02 fires when only the destination shelf fills")
	expect(far.state == ItemInstance.State.INCOMING and EconomyManager.v22_a05_progress == 8, "no overflow, and a full shelf keeps the A05 count (DEC-16)")
	EconomyManager.v22_o02_done()
	EconomyManager.v22_timers.erase("O02")
	ItemManager.take_out(last, state)
	_shelf_drop(room, last)
	expect(EconomyManager.v22_o02_pending() == 0, "re-storing a previously placed UID does not recharge O02")
	room.free()


func test_sold_uid_high_watermark_survives_repeated_resume() -> void:
	var room = _game()
	var shelf: StorageFacility = room.shelves[0]
	room.player.position = shelf.global_position
	var item: ItemInstance = room.add_item(ITEM, shelf.bounds().get_center() + Vector2(0, 46))
	var sold_id := item.instance_id
	expect(ItemManager.try_pick_up(item, item.world_position), "highest UID picked through ItemManager")
	_shelf_drop(room, item)
	expect(EconomyManager.v22_first_pick.has(sold_id) and EconomyManager.v22_first_store.has(sold_id), "first UID was picked and placed")
	expect(ItemManager.mark_sold(item, shelf.state), "highest UID actually sold")
	for old_format in [true, false, false]:
		var checkpoint := SaveData.capture([], "village_clear", true, 0)
		if old_format:
			checkpoint.erase("next_item_id")
		SaveData.restore(checkpoint)
		item = room.add_item(ITEM, shelf.bounds().get_center() + Vector2(0, 46))
		expect(item.instance_id > sold_id, "sold IDs are not reused after restore")
		sold_id = item.instance_id
		expect(ItemManager.try_pick_up(item, item.world_position), "restored run can pick the new UID")
		_shelf_drop(room, item)
		expect(EconomyManager.v22_first_pick.has(sold_id) and EconomyManager.v22_first_store.has(sold_id), "new item gets distinct first action entries")
		ItemManager.mark_sold(item, shelf.state)
	room.free()


func test_offer_and_sleep_checkpoints() -> void:
	for outcome in ["pick", "skip"]:
		var room = _game()
		DungeonManager.flow.battle_index = DungeonManager.flow.battle_total
		DungeonManager.finish_battle()
		EconomyManager.set_run_sp(50)
		SaveService.save_point("dungeon_clear")
		room.growth._reroll()
		var shown := EconomyManager.v22.offer_ids.duplicate()
		expect(EconomyManager.v22.rerolls_used == 1, "reroll committed")
		room.free()
		tree.paused = false
		GameSession.continue_requested = true
		room = _game()
		var ui = room.find_child("DungeonUi", true, false)
		expect(room.growth.panel.visible and EconomyManager.v22.offer_ids == shown and EconomyManager.v22.rerolls_used == 1, "offer survives reload including reroll")
		if outcome == "pick":
			room.growth._buy(0)
		else:
			room.growth._request_skip()
			room.growth._request_skip()
		expect(not room.growth.panel.visible and ui._village_pending == 0.0 and DungeonManager.flow.state == DungeonFlow.State.SLEEP, "offer ends in sleep, not village, after " + outcome)
		room.free()
		GameSession.continue_requested = true
		room = _game()
		expect(not room.growth.panel.visible and DungeonManager.flow.state == DungeonFlow.State.SLEEP, "closed offer does not reopen")
		DungeonManager.flow.sleep_left = 2.25
		SaveService.save_v22_sleep()
		room.free()
		GameSession.continue_requested = true
		room = _game()
		expect(is_equal_approx(DungeonManager.flow.sleep_left, 2.25), "remaining sleep time survives resume")
		ui = room.find_child("DungeonUi", true, false)
		DungeonManager.no_failures = true
		DungeonManager._process(2.3)
		expect(is_equal_approx(ui._village_pending, 2.5), "exactly one handoff after finishing sleep")
		DungeonManager._process(3.0)
		expect(is_equal_approx(ui._village_pending, 2.5), "sleep is not replayed")
		room.free()
	GameSession.continue_requested = false


func test_r06_holds_and_delivers_one_intake() -> void:
	var room = _game()
	var ui = room.find_child("DungeonUi", true, false)
	var flow := DungeonManager.flow
	DungeonManager.no_failures = false
	var shelf: StorageFacility = room.shelves[0]
	room.player.position = shelf.global_position
	EconomyManager.augments = {"R06": 1}
	ui._battle_timer = 0.25
	while DungeonManager.floor_count() <= DungeonManager.floor_limit():
		room.add_item(ITEM, room.player.position)
	var added: Array[int] = []
	DungeonManager.intake_ready.connect(func(count, _kinds): added.append(count), CONNECT_ONE_SHOT)
	DungeonManager._process(0.1)
	var before := ItemManager.items.size()
	ui._process(1.0)
	expect(EconomyManager.v22_r06_active and ui._battle_timer == 0.25 and added.is_empty() and ItemManager.items.size() == before, "R06 freezes battle timer and intake")
	var item: ItemInstance = room.add_item(ITEM, room.player.position)
	ItemManager.try_pick_up(item, item.world_position)
	expect(_shelf_drop(room, item)["moved"] == 1, "shelf drop still works during R06")
	for floor_item: ItemInstance in ItemManager.items.values():
		if DungeonManager.floor_count() <= DungeonManager.floor_limit():
			break
		if floor_item.state == ItemInstance.State.INCOMING:
			ItemManager.mark_sold(floor_item)
	DungeonManager._process(0.1)
	expect(EconomyManager.v22_r06_active, "R06 keeps its full time after the floor is cleared")
	DungeonManager._process(15.0)
	expect(not EconomyManager.v22_r06_active, "R06 survival resumes the same battle")
	before = ItemManager.items.size()
	ui._process(0.3)
	expect(added.size() == 1 and added[0] > 0 and ItemManager.items.size() == before + added[0], "intake resumes with its exact item quantity")
	before = ItemManager.items.size()
	ui._process(0.05)
	expect(ItemManager.items.size() == before and flow.state != DungeonFlow.State.IN_BATTLE, "no duplicate intake on the next update")
	room.free()


func test_debug_catalog_f1_escape_and_close() -> void:
	var room = _game()
	var debug = DebugHub.menu
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F1
	event.pressed = true
	debug._shortcut_input(event)
	expect(debug.panel.visible and not debug._v22_panel.visible, "F1 opens the base panel")
	debug._v22_toggle()
	expect(not debug.panel.visible and debug._v22_panel.visible, "catalog hides the base panel")
	event.physical_keycode = 0
	event.keycode = KEY_ESCAPE
	debug._shortcut_input(event)
	expect(debug.panel.visible and not debug._v22_panel.visible, "ESC returns from the catalog to the base panel")
	debug._v22_toggle()
	event.physical_keycode = KEY_F1
	debug._shortcut_input(event)
	expect(not debug.panel.visible and not debug._v22_panel.visible, "F1 from catalog closes the complete debug UI")
	room.free()


func test_c04_applies_only_to_matching_direct_pickups() -> void:
	for mouse in [true, false]:
		var room = _game()
		_clear_floor(room)
		ItemManager.bag_size = 12
		EconomyManager.augments = {"C04": 1}
		var first: ItemInstance = room.add_item(ITEM, room.player.position)
		room._click_pick(first)
		var match_item: ItemInstance = room.add_item(ITEM, room.player.position + Vector2(0, -45))
		var other: ItemInstance = room.add_item(load("res://data/items/copper_ore.tres"), room.player.position + Vector2(0, -40))
		ItemManager.action_source = "augment"
		expect(not ItemManager.try_pick_up(match_item, room.player.position), "auxiliary pickup does not borrow C04 range")
		ItemManager.action_source = "direct"
		if mouse:
			room._click_pick(other)
			room._click_pick(match_item)
		else:
			room._pick_nearest()
		expect(other.state == ItemInstance.State.INCOMING and match_item.state == ItemInstance.State.CARRIED, "only matching item within extended range, mouse=%s" % mouse)
		room.free()
