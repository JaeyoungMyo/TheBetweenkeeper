# 보자기 창 2단계 (INV-03 ~ 05, 10 ~ 16): E 로 여닫기, 모드 판정, 보자기 칸, 이동 잠금, 마우스 허용, 효과 시간
extends TestBase

var tree: SceneTree


func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	return room


## 선반 0 바로 앞 (아래쪽) 자리
func _front_of_shelf(room) -> Vector2:
	var b: Rect2 = room.shelves[0].bounds()
	return Vector2(b.get_center().x, b.end.y + 20)


func _carry(room, path: String) -> ItemInstance:
	var it: ItemInstance = room.add_item(load(path), room.player.position)
	ItemManager.try_pick_up(it, it.world_position)
	return it


func test_pick_mode_rules() -> void:
	expect(InventoryMode.pick(false, false) == InventoryMode.Mode.BAG, "nothing near -> bag")
	expect(InventoryMode.pick(true, false) == InventoryMode.Mode.SHELF, "at shelf -> shelf")
	expect(InventoryMode.pick(false, true) == InventoryMode.Mode.ZONE, "on zone -> zone")
	expect(InventoryMode.pick(true, true) == InventoryMode.Mode.ZONE, "standing on zone wins")
	expect(not InventoryMode.locks_player(InventoryMode.Mode.BAG), "bag mode can move")
	expect(InventoryMode.locks_player(InventoryMode.Mode.SHELF) and InventoryMode.locks_player(InventoryMode.Mode.ZONE), "shelf / zone lock")


func test_e_opens_bag_mode_away_from_shelf_and_closes() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(560, 500)  # 선반 · 전달구역에서 먼 곳
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory_open(), "E opens the window")
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "bag mode away from shelf")
	expect(not room.shelf_panel.visible, "no shelf panel in bag mode")
	expect(KeyboardOnly.inventory_open, "mouse allowed while open")
	expect(not room.player.locked, "player can move in bag mode")
	await _key(KEY_E)
	expect(not room.inventory_open(), "E closes the window")
	expect(not KeyboardOnly.inventory_open, "mouse blocked again after close")
	room.free()


func test_esc_closes_window_without_pause_menu() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(560, 500)
	await _frames(2)
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	expect(not room.inventory_open(), "ESC closes the window")
	expect(not tree.paused, "ESC on the window does not open the pause menu")
	room.free()


func test_bag_slots_show_carried_icons_in_pick_order() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(560, 500)
	ItemManager.bag_size = 4
	var a := _carry(room, "res://data/items/sword.tres")
	var b := _carry(room, "res://data/items/potion_hp.tres")
	await _frames(1)
	await _key(KEY_E)
	expect(room.inventory.slot_count() == 4, "slots = capacity (got %d)" % room.inventory.slot_count())
	expect(room.inventory.shown_item_ids() == [a.instance_id, b.instance_id], "icons in pick order")
	var first: Control = room.inventory.find_child("BagSlot0", true, false)
	var empty: Control = room.inventory.find_child("BagSlot3", true, false)
	expect(first.tooltip_text == "검", "tooltip is item name only (got '%s')" % first.tooltip_text)
	expect(empty.tooltip_text == "", "empty slot has no tooltip")
	room.free()


func test_e_at_shelf_opens_shelf_mode_and_locks() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = _front_of_shelf(room)
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory.mode == InventoryMode.Mode.SHELF, "shelf mode at shelf")
	expect(room.shelf_panel.visible, "shelf shown on the right (old panel until step 4)")
	expect(room.player.locked, "player locked in shelf mode")
	room.free()


func test_bag_mode_switches_to_shelf_when_arriving() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(560, 500)
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "starts in bag mode")
	room.player.position = _front_of_shelf(room)
	await _frames(2)
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.SHELF, "auto switch to shelf mode on arrival")
	expect(room.player.locked, "locked after switching")
	room.free()


func test_bag_mode_can_pick_up() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(560, 500)
	var it = room.add_item(load("res://data/items/egg.tres"), Vector2(560, 505))
	await _frames(2)
	await _key(KEY_E)
	room.player.position = it.world_position
	await _frames(1)
	await _key(KEY_X)
	expect(it.instance_id in ItemManager.carried_ids, "picked up while bag window open")
	expect(it.instance_id in room.inventory.shown_item_ids(), "appears in bag slots at once")
	room.free()


func test_zone_mode_on_delivery_zone() -> void:
	var room = _room()
	await _frames(3)
	var ui = room.get_node("DungeonUi")
	ui.set_zone_guide(true)  # 전달구역을 연다
	room.player.position = DungeonUi.DELIVERY_SHELF.get_center()
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory.mode == InventoryMode.Mode.ZONE, "zone mode on delivery zone")
	expect(room.player.locked, "locked in zone mode")
	ui.set_zone_guide(false)
	room.free()


func test_scroll_timer_runs_while_window_open() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = _front_of_shelf(room)
	await _frames(2)
	await _key(KEY_E)
	await _frames(2)
	expect(not MagicService.frozen, "effect time keeps running with the window open (INV-15)")
	room.free()
