extends TestBase

const ITEM := preload("res://data/items/battle_hammer.tres")
var tree: SceneTree
var room: StorageRoom


func _room() -> void:
	GameSession.continue_requested = false
	room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	for view in room.views.values():
		view.free()
	room.views.clear()
	var blocked := ItemManager.floor_blocked.duplicate()
	ItemManager.reset_run()
	ItemManager.floor_blocked = blocked
	room.player.position = Vector2(260, 300)


func _key(code: Key, type := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = type
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_key(code)
	await tree.process_frame
	await tree.process_frame
	_key(code, false)
	await tree.process_frame


func _offer() -> void:
	EconomyManager.run_id = 919
	DungeonManager.flow.battle_index = DungeonManager.flow.battle_total
	DungeonManager.finish_battle()


func _store_unique(count: int) -> void:
	room.player.position = room.shelves[0].bounds().get_center() + Vector2(0, 60)
	for index in count:
		var item := room.add_item(ITEM, room.player.position)
		room._click_pick(item)
		var moved: Dictionary = room._inventory_drop("shelf:%d" % (index % 2), {"from": "bag", "ids": [item.instance_id]})
		expect(moved["moved"] == 1, "direct deposit succeeds at index %d" % index)


func test_space_capacity_boundary_and_release() -> void:
	var levels := MetaService.levels
	MetaService.levels = {}
	_room()
	var items: Array[ItemInstance] = []
	for index in 3:
		items.append(room.add_item(ITEM, room.player.position))
	for index in 3:
		await _tap(KEY_SPACE)
	expect(ItemManager.carried_ids.size() == 2 and DungeonManager.floor_count() == 1, "third pressed Space leaves one item on floor")
	expect(items.filter(func(item): return item.state == ItemInstance.State.INCOMING).size() == 1, "no pickup lost or copied")
	room.free()
	MetaService.levels = levels


func test_a05_triggers_on_eighth_direct_deposit() -> void:
	_room()
	EconomyManager.augments = {"A05": 1}
	_store_unique(7)
	var shelf: StorageFacility = room.shelves[0]
	var at := Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y)
	var candidates: Array[ItemInstance] = []
	for index in 4:
		candidates.append(room.add_item(ITEM, at + Vector2(index * 5, 23)))
	expect(shelf.state.total_items() == 7 and EconomyManager.v22_a05_progress == 7, "seven deposits never trigger A05")
	_store_unique(1)
	var stored := candidates.filter(func(item): return item.state == ItemInstance.State.STORED)
	expect(stored.size() == 4 and shelf.state.total_items() == 12, "eighth deposit moves every matching floor item that fits")
	expect(EconomyManager.v22_counts["store"] == 8 and EconomyManager.v22_a05_progress == 0, "auxiliary deposits are not direct and the count restarts")
	room.free()


func test_a06_tenth_deposit_starts_the_timed_remote_pick() -> void:
	_room()
	ItemManager.bag_size = 12
	EconomyManager.augments = {"A06": 1, "A03": 1}
	_store_unique(9)
	var far := room.add_item(ITEM, room.player.position + Vector2(130, 0))
	room._click_pick(far)
	expect(far.state == ItemInstance.State.INCOMING, "nine deposits do not allow remote pickup")
	_store_unique(1)
	for index in 6:
		room.add_item(ITEM, far.world_position)
	var before: int = EconomyManager.v22_counts["pick"]
	room._click_pick(far)
	expect(ItemManager.carried_ids.size() == 1, "tenth deposit enables a remote click that takes only the clicked item")
	expect(EconomyManager.v22_counts["pick"] == before + 1 and EconomyManager.v22_timers.has("A06"), "one direct action and the timed effect stays on")
	room.free()


func test_offer_reroll_keyboard_free_paid_limit_and_resume() -> void:
	var levels := MetaService.levels
	MetaService.levels = {"reroll_free": 1}
	_room()
	EconomyManager.set_run_sp(30)
	_offer()
	var initial := EconomyManager.v22.offer_ids.duplicate()
	var points := EconomyManager.run_sp
	await _tap(KEY_R)
	expect(EconomyManager.v22.rerolls_used == 1 and EconomyManager.free_rerolls == 0 and EconomyManager.run_sp == points, "earned free reroll consumes only its charge")
	expect(EconomyManager.v22.offer_ids != initial, "free reroll replaces candidates")
	room.growth.close()
	room.free()
	GameSession.continue_requested = true
	room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	GameSession.continue_requested = false
	expect(EconomyManager.v22.rerolls_used == 1 and EconomyManager.free_rerolls == 0 and EconomyManager.reroll_price() == 3, "checkpoint retains charge count and price")
	await _tap(KEY_R)
	expect(EconomyManager.run_sp == points - 3 and EconomyManager.v22.rerolls_used == 2, "paid reroll charges displayed price")
	var button := room.growth.find_child("reroll-button", true, false) as BaseButton
	expect(button != null and button.disabled, "exhausted action is disabled")
	var exhausted := EconomyManager.v22.offer_ids.duplicate()
	await _tap(KEY_R)
	expect(EconomyManager.v22.offer_ids == exhausted and EconomyManager.run_sp == points - 3, "third R has no effect")
	room.growth.close()
	room.free()
	MetaService.levels = levels


func test_offer_selection_keeps_sp_and_releases_hud() -> void:
	_room()
	_offer()
	var points := EconomyManager.run_sp
	var picked: String = EconomyManager.v22.offer_ids[0]
	var dungeon := room.get_node("DungeonUi") as DungeonUi
	expect(tree.paused and not dungeon._progress.visible and not dungeon._stage.visible, "offer pauses the game and hides progress")
	await _tap(KEY_ENTER)
	expect(EconomyManager.augments.has(picked) and EconomyManager.run_sp == points, "new V2.2 selection is free")
	dungeon._process(0.0)
	expect(not tree.paused and dungeon._stage.visible and dungeon._stage.camp == "rest" and DungeonManager.flow.state == DungeonFlow.State.SLEEP, "selection resumes the original phase and HUD (rest shows the camp)")
	room.free()


func test_m01_empty_bag_changes_actual_movement_speed() -> void:
	var levels := MetaService.levels
	MetaService.levels = {}
	_room()
	EconomyManager.augments = {"M01": 1}
	Input.action_press("move_right")
	for index in 5:
		await tree.physics_frame
	var empty_speed := room.player.get_real_velocity().length()
	Input.action_release("move_right")
	room._click_pick(room.add_item(ITEM, room.player.position))
	Input.action_press("move_right")
	for index in 5:
		await tree.physics_frame
	var full_speed := room.player.get_real_velocity().length()
	Input.action_release("move_right")
	expect(absf(full_speed - room.player.move_speed) < 1.0, "moving with an item removes M01")
	expect(absf(empty_speed - full_speed * 1.25) < 1.0, "empty bag physically moves 25 percent faster")
	room.free()
	MetaService.levels = levels


func test_m02_and_m05_store_trigger_and_expire_separately() -> void:
	var levels := MetaService.levels
	var augments_before: Dictionary = EconomyManager.augments.duplicate()
	MetaService.levels = {}
	_room()
	EconomyManager.augments = {"M02": 1, "M05": 1}
	var base := room.player.current_speed()
	_store_unique(1)
	expect(is_equal_approx(room.player.current_speed(), base * 1.2), "first new storage adds only M02")
	EconomyManager.v22_tick(2.01)
	expect(is_equal_approx(room.player.current_speed(), base), "M02 expires after two seconds")
	var next: StorageFacility = room.shelves[1]
	room.player.position = next.bounds().get_center() + Vector2(0, 60)
	room.near_shelf()
	var item := room.add_item(ITEM, room.player.position)
	room._click_pick(item)
	var move_result: Dictionary = room._inventory_drop("shelf:0", {"from": "bag", "ids": [item.instance_id]})
	expect(move_result["moved"] == 1 and item.facility_id == next.state.facility_id, "second storage targets a different shelf")
	expect(is_equal_approx(room.player.current_speed(), base * 1.6), "M02 and M05 stack")
	EconomyManager.v22_tick(2.01)
	expect(is_equal_approx(room.player.current_speed(), base * 1.4), "M05 outlasts M02")
	EconomyManager.v22_tick(2.0)
	expect(is_equal_approx(room.player.current_speed(), base), "M05 ends after four seconds")
	room.free()
	EconomyManager.augments = augments_before  # 2차 QA: 다른 회귀로 증강 상태가 새지 않게 복원
	MetaService.levels = levels


func _debug_card_button(menu: DebugMenu, id: String) -> Button:
	for row in menu._v22_box.get_children():
		if row is HBoxContainer and row.get_child(0).text.contains("(%s)" % id):
			return row.get_child(1)
	return null


func test_catalog_ui_grant_multiple_disable_and_clear() -> void:
	var levels := MetaService.levels
	MetaService.levels = {}
	_room()
	var menu := DebugHub.menu as DebugMenu
	await _tap(KEY_F1)
	menu._v22_toggle()
	await tree.process_frame
	var a01 := _debug_card_button(menu, "A01")
	var a04 := _debug_card_button(menu, "A04")
	expect(a01 != null and a04 != null and a01.disabled and a04.disabled, "unmet skill conditions disable A01 and A04")
	_debug_card_button(menu, "M01").pressed.emit()
	await tree.process_frame
	var m01 := _debug_card_button(menu, "M01")
	expect(m01.disabled and m01.text == "보유", "granted card changes to owned and disabled")
	_debug_card_button(menu, "C01").pressed.emit()
	await tree.process_frame
	expect(EconomyManager.augments.size() == 2 and EconomyManager.augments.has("C01"), "successive grants accumulate")
	var clear_button := menu._v22_panel.get_child(0).get_child(2) as Button
	clear_button.pressed.emit()
	expect(EconomyManager.augments.is_empty() and EconomyManager.v22_move_bonus() == 0.0, "clear removes effects as well as inventory")
	DebugPlay.end()
	room.free()
	MetaService.levels = levels
