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
	room.player.position = Vector2(600, 300)  # 선반 · 전달구역에서 먼 곳
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory_open(), "E opens the window")
	expect(room.inventory.mode == InventoryMode.Mode.BAG, "bag mode away from shelf")
	expect(not room.inventory.find_child("ShelfPanel", true, false).visible, "no shelf in bag mode")
	expect(not room.player.locked, "player can move in bag mode")
	await _key(KEY_E)
	expect(not room.inventory_open(), "E closes the window")
	room.free()


func test_esc_opens_menu_and_e_closes_window() -> void:
	# ESC 는 메뉴 (창을 닫지 않는다). 창을 닫는 키는 E 뿐
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(600, 300)
	await _frames(2)
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	expect(room.inventory_open(), "ESC keeps the window open")
	expect(tree.paused, "ESC opens the pause menu")
	await _key(KEY_ESCAPE)  # 메뉴를 닫는다 (테스트 뒤에 메뉴가 남지 않게)
	await _frames(2)
	expect(not tree.paused, "ESC closes the menu again")
	await _key(KEY_E)
	expect(not room.inventory_open(), "E closes the window")
	room.free()


func test_bag_slots_show_carried_icons_in_pick_order() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(600, 300)
	ItemManager.bag_size = 4
	var a := _carry(room, "res://data/items/wooden_sword.tres")
	var b := _carry(room, "res://data/items/potion_hp.tres")
	await _frames(1)
	await _key(KEY_E)
	expect(room.inventory.slot_count() == 4, "slots = capacity (got %d)" % room.inventory.slot_count())
	expect(room.inventory.shown_item_ids() == [a.instance_id, b.instance_id], "icons in pick order")
	var first: Control = room.inventory.find_child("BagSlot0", true, false)
	var empty: Control = room.inventory.find_child("BagSlot3", true, false)
	expect(first.tooltip_text == "나무검", "tooltip is item name only (got '%s')" % first.tooltip_text)
	expect(empty.tooltip_text == "", "empty slot has no tooltip")
	room.free()


func test_e_at_shelf_opens_shelf_mode_and_locks() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = _front_of_shelf(room)
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory.mode == InventoryMode.Mode.SHELF, "shelf mode at shelf")
	expect(room.inventory.find_child("ShelfRow0", true, false) != null, "shelf drawn on the right")
	expect(room.player.locked, "player locked in shelf mode")
	room.free()


func test_bag_mode_switches_to_shelf_when_arriving() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(600, 300)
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
	room.player.position = Vector2(600, 300)
	var it = room.add_item(load("res://data/items/herb.tres"), Vector2(560, 505))
	await _frames(2)
	await _key(KEY_E)
	room.player.position = it.world_position
	await _frames(1)
	await _key(KEY_SPACE)
	expect(it.instance_id in ItemManager.carried_ids, "Space picks up while bag window open")
	expect(it.instance_id in room.inventory.shown_item_ids(), "appears in bag slots at once")
	room.free()


func test_zone_mode_on_delivery_zone() -> void:
	var room = _room()
	await _frames(3)
	var ui = room.get_node("DungeonUi")
	ui.set_zone_guide(true)  # 전달구역을 연다
	room.player.position = WorldView.delivery_zone().get_center()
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
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	var before := float(MagicService._active.values()[0]["left"])
	await _frames(10)
	var after := float(MagicService._active.values()[0]["left"])
	expect(after < before, "effect time keeps running with the window open (INV-15)")
	MagicService._active.clear()
	room.free()


## ---- 3단계: 드래그 앤 드롭 공통 (INV-23 ~ 25) ----

## 실제 클릭 (INV-24): 누르고 뗀다. Ctrl 없이 고르기 토글은 뗄 때 한다
func _click(slot: Control) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	slot._gui_input(ev)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	slot._gui_input(up)


## 누른 채 끌기: 누름 → 끌기 시작(_get_drag_data) → 뗌. 뗌은 토글하지 않는다
func _press_and_drag(slot: Control) -> Dictionary:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	slot._gui_input(ev)
	var known := Node.get_orphan_node_ids()
	var data = slot._get_drag_data(Vector2.ZERO)
	# 실제 끌기가 아니라서 미리보기가 어디에도 붙지 않는다: 만든 쪽에서 해제한다
	for id in Node.get_orphan_node_ids():
		if not id in known and is_instance_id_valid(id) and (instance_from_id(id) as Node).name == "DragPreview":
			(instance_from_id(id) as Node).free()
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	slot._gui_input(up)
	return data if data is Dictionary else {}


func test_plain_click_toggles() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	expect(win.selected_ids() == [its[0].instance_id], "plain click A selects A")
	_click(win.bag_slot(1))
	expect(win.selected_ids() == [its[0].instance_id, its[1].instance_id], "plain click B adds B (A/B)")
	_click(win.bag_slot(0))
	expect(win.selected_ids() == [its[1].instance_id], "plain click A again deselects A (only B)")
	room.free()


func test_drag_of_selected_group_does_not_toggle_on_release() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(2))
	var data := _press_and_drag(win.bag_slot(2))
	expect(data.get("ids", []).size() == 2, "dragging selected B moves the whole group")
	expect(win.selected_ids() == [its[0].instance_id, its[2].instance_id], "release after drag keeps selection (no toggle)")
	room.free()


func test_drag_of_unselected_item_moves_only_it_and_clears_others() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	var data := _press_and_drag(win.bag_slot(1))
	expect(data.get("ids", []) == [its[1].instance_id], "unselected drag moves only that item")
	expect(win.selected_ids().is_empty(), "unselected drag releases the old selection")
	room.free()


func test_click_on_empty_space_keeps_selection() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(4))
	expect(win.selected_ids() == [its[0].instance_id], "plain click on empty slot keeps selection (miss-click safe)")
	room.free()


func _open_bag_with(room, paths: Array) -> Array:
	room.player.position = Vector2(600, 300)
	ItemManager.bag_size = 5
	var out := []
	for p in paths:
		out.append(_carry(room, p))
	await _frames(1)
	room.open_inventory()
	await _frames(1)
	return out


func test_drag_one_slot_carries_that_item() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var data: Dictionary = room.inventory.bag_slot(1).make_drag_data()
	expect(data["from"] == "bag" and data["ids"] == [its[1].instance_id], "drag data is that one item (got %s)" % str(data))
	expect(room.inventory.bag_slot(3).make_drag_data().is_empty(), "empty slot cannot be dragged")
	room.free()


func test_click_selects_many_and_drags_all() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(2))
	expect(win.selected_ids() == [its[0].instance_id, its[2].instance_id], "click selects two")
	var data: Dictionary = win.bag_slot(2).make_drag_data()
	expect(data["ids"].size() == 2, "dragging a selected slot drags all selected")
	expect(win.bag_slot(1).make_drag_data()["ids"] == [its[1].instance_id], "dragging an unselected slot drags only it")
	_click(win.bag_slot(0))
	expect(win.selected_ids() == [its[2].instance_id], "click again unselects")
	_click(win.bag_slot(4))
	expect(win.selected_ids() == [its[2].instance_id], "plain click on empty slot keeps selection")
	room.free()


func test_drop_on_map_puts_items_at_feet() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(1))
	var data: Dictionary = win.bag_slot(0).make_drag_data()
	expect(win.can_drop("map", data), "map accepts bag items in bag mode")
	expect(not win.can_drop("bag", data), "bag does not accept its own items (no reorder)")
	win.drop("map", data)
	await _frames(1)
	expect(ItemManager.carried_ids.is_empty(), "both left the bag")
	for it: ItemInstance in its:
		expect(it.state == ItemInstance.State.INCOMING, "%s is on the floor" % it.data.item_id)
		expect(it.world_position.distance_to(room.player.feet_position()) < 40.0, "%s dropped near feet (item %s feet %s d=%.1f)" % [it.data.item_id, it.world_position, room.player.feet_position(), it.world_position.distance_to(room.player.feet_position())])
	expect(win.shown_item_ids().is_empty(), "bag slots refreshed")
	expect(win.selected_ids().is_empty(), "selection cleared after drop")
	room.free()


func test_map_drop_only_in_bag_mode() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = _front_of_shelf(room)
	var it := _carry(room, "res://data/items/wooden_sword.tres")
	await _frames(1)
	room.open_inventory()
	await _frames(1)
	expect(room.inventory.mode == InventoryMode.Mode.SHELF, "shelf mode")
	expect(not room.inventory.can_drop("map", {"kind": "items", "from": "bag", "ids": [it.instance_id]}), "no map drop in shelf mode")
	room.free()


func test_partial_drop_shows_reason_and_blocked_slots_turn_red() -> void:
	# 규칙은 방이 정하므로 창만 따로 만들어 확인한다: 일부만 옮겨지면 이유 문구, 못 넣는 칸은 빨간색
	var holder := Control.new()
	tree.root.add_child(holder)
	var win := InventoryWindow.new()
	holder.add_child(win)
	var msgs: Array = []
	win.accept_check = func(target: String, _d: Dictionary) -> bool: return target != "shelf:1"
	win.drop_handler = func(_t: String, d: Dictionary) -> Dictionary: return {"moved": d["ids"].size() - 1, "reason": "칸이 가득 찼어요"}
	win.message_handler = func(t: String) -> void: msgs.append(t)
	var d1 := ItemData.new()
	d1.item_id = "a"
	var a := ItemInstance.new(901, d1, 0)
	var b := ItemInstance.new(902, d1, 0)
	win.refresh([a, b], 3)
	var s0 := ItemSlot.new()
	var s1 := ItemSlot.new()
	win.add_child(s0)
	win.add_child(s1)
	s0.setup(win, "shelf:0", null, 0)
	s1.setup(win, "shelf:1", null, 1)
	var data := {"kind": "items", "from": "bag", "ids": [901, 902]}
	win.begin_drag_highlight(data)
	expect(s1._style.bg_color == ItemSlot.COLOR_BLOCKED, "slot that cannot take the items is red")
	expect(s0._style.bg_color == ItemSlot.COLOR_NORMAL, "slot that can take them stays normal")
	expect(win.bag_slot(0)._style.bg_color == Color(0, 0, 0, 0), "source (bag) slots are not painted (bare, no border)")
	win.end_drag_highlight()
	expect(s1._style.bg_color == ItemSlot.COLOR_NORMAL, "colors reset after drag")
	win.drop("shelf:0", data)
	expect(win.last_drop["moved"] == 1 and msgs == ["칸이 가득 찼어요"], "partial drop moves what fits and shows reason (%s)" % str(msgs))
	holder.free()


## ---- 4단계: 선반 모드 (INV-06, 20, 21) ----

func _open_shelf_with(room, paths: Array, cap := 8) -> Array:
	room.player.position = _front_of_shelf(room)
	room.shelf = room.shelves[0]
	ItemManager.bag_size = cap
	var out := []
	for p in paths:
		out.append(_carry(room, p))
	await _frames(1)
	room.open_inventory()
	await _frames(1)
	return out


func test_shelf_shows_six_rows_with_clutter() -> void:
	var room = _room()
	await _frames(3)
	await _open_shelf_with(room, [])
	var win = room.inventory
	expect(win.mode == InventoryMode.Mode.SHELF, "shelf mode")
	var state: FacilityState = room.shelves[0].state
	for k in 6:
		expect(win.has_clutter(k) == (k >= state.slot_count), "row %d clutter = %s" % [k + 1, str(k >= state.slot_count)])
	expect(not win.can_drop("shelf:%d" % state.slot_count, {"kind": "items", "from": "bag", "ids": [1]}), "clutter row does not accept")
	room.shelves[0].state.add_slot()
	room._refresh()
	await _frames(1)
	expect(not win.has_clutter(state.slot_count - 1), "after slot expansion only that row is cleared")
	expect(win.has_clutter(state.slot_count), "next row still has clutter")
	room.free()


func test_drag_bag_items_into_shelf_slot() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_shelf_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(1))
	var data: Dictionary = win.bag_slot(0).make_drag_data()
	expect(win.can_drop("shelf:1", data), "shelf slot accepts bag items")
	win.drop("shelf:1", data)
	await _frames(1)
	expect(ItemManager.carried_ids.is_empty(), "bag emptied")
	expect(win.shelf_row_ids(1) == [its[0].instance_id, its[1].instance_id], "both in row 2 (got %s)" % str(win.shelf_row_ids(1)))
	expect(room.inventory_open(), "window stays open after bag becomes empty by mouse")
	room.free()


func test_drop_into_nearly_full_slot_moves_what_fits() -> void:
	var room = _room()
	await _frames(3)
	var paths := []
	for i in 7:
		paths.append("res://data/items/herb.tres")
	var its: Array = await _open_shelf_with(room, paths)
	var state: FacilityState = room.shelves[0].state
	for i in 5:
		ItemManager.place_carried(its[i].instance_id, state, 0)
	room._refresh()
	await _frames(1)
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(1))
	win.drop("shelf:0", win.bag_slot(0).make_drag_data())
	await _frames(1)
	expect(state.slot_items[0].size() == 6, "slot filled to 6")
	expect(ItemManager.carried_ids.size() == 1, "one left in bag")
	expect(win.last_drop["moved"] == 1 and win.last_drop["reason"] == "칸이 가득 찼어요", "partial with reason (%s)" % str(win.last_drop))
	expect(not win.can_drop("shelf:0", win.bag_slot(0).make_drag_data()), "full slot no longer accepts (red)")
	room.free()


func test_drag_shelf_items_to_bag_until_full() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_shelf_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"], 3)
	var state: FacilityState = room.shelves[0].state
	for it: ItemInstance in its:
		ItemManager.place_carried(it.instance_id, state, 2)
	var keep := _carry(room, "res://data/items/potion_hp.tres")
	ItemManager.bag_size = 2  # 보자기에 한 자리만 남는다
	room._refresh()
	await _frames(1)
	var win = room.inventory
	_click(win.shelf_cell(2, 0))
	_click(win.shelf_cell(2, 2))
	var data: Dictionary = win.shelf_cell(2, 0).make_drag_data()
	expect(data["from"] == "shelf:2" and data["ids"].size() == 2, "drag two shelf items (%s)" % str(data))
	expect(win.can_drop("bag", data), "bag accepts shelf items while it has room")
	win.drop("bag", data)
	await _frames(1)
	expect(ItemManager.carried_ids == [keep.instance_id, its[0].instance_id], "one taken out, bag full (%s)" % str(ItemManager.carried_ids))
	expect(win.last_drop["reason"] == "보자기가 가득 찼어요", "reason shown")
	expect(not win.can_drop("bag", win.shelf_cell(2, 0).make_drag_data()), "full bag does not accept")
	room.free()


func test_move_items_between_shelf_slots() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_shelf_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var state: FacilityState = room.shelves[0].state
	ItemManager.place_carried(its[0].instance_id, state, 0)
	ItemManager.place_carried(its[1].instance_id, state, 0)
	room._refresh()
	await _frames(1)
	var win = room.inventory
	var data: Dictionary = win.shelf_cell(0, 1).make_drag_data()
	expect(not win.can_drop("shelf:0", data), "same slot is not a target")
	expect(win.can_drop("shelf:2", data), "other slot accepts")
	win.drop("shelf:2", data)
	await _frames(1)
	expect(state.slot_items[0] == [its[0].instance_id] and state.slot_items[2] == [its[1].instance_id], "egg moved to row 3")
	expect(its[1].slot_index == 2 and its[1].state == ItemInstance.State.STORED, "item slot index updated")
	room.free()


func test_drag_preview_shows_every_item() -> void:
	# 여러 개를 끌면 "x2" 대신 옮기는 아이템 아이콘을 모두 보여 준다 (서로 다른 아이템 구분)
	var room = _room()
	await _frames(3)
	var its: Array = await _open_bag_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var ids: Array = its.map(func(it: ItemInstance) -> int: return it.instance_id)
	var preview: Control = room.inventory.make_drag_preview(ids)
	var icons: Array = preview.find_children("*", "TextureRect", true, false)
	expect(icons.size() == 3, "3 icons in preview (got %d)" % icons.size())
	expect(icons[0].texture != null and icons[1].texture != null, "icons have textures")
	expect(preview.find_children("*", "Label", true, false).is_empty(), "no count label")
	preview.free()
	room.free()


## ---- 5단계: 전달 모드 (INV-22, 26) ----

## open 이면 검 · 달걀 · 도끼를 2개씩 원하는 긴급 요청을 띄운다 (요청 중에만 포탈이 열린다)
func _open_zone_with(room, paths: Array, open := true) -> Array:
	if open:
		DungeonManager.spawn_quest_now({"quantity": 6, "line_max": 3, "time_limit": 99.0, "sp": 1, "fixed_lines": [
			{"item_kind": "wooden_sword", "required": 2}, {"item_kind": "herb", "required": 2}, {"item_kind": "battle_hammer", "required": 2}]})
	room.player.position = WorldView.delivery_zone().get_center()
	ItemManager.bag_size = 6
	var out := []
	for p in paths:
		out.append(_carry(room, p))
	await _frames(1)
	room.player.position = WorldView.delivery_zone().get_center()
	room.open_inventory()
	await _frames(1)
	return out


func test_drag_bag_items_into_portal() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var win = room.inventory
	expect(win.mode == InventoryMode.Mode.ZONE, "zone mode")
	_click(win.bag_slot(0))
	_click(win.bag_slot(2))
	var data: Dictionary = win.bag_slot(0).make_drag_data()
	expect(win.can_drop("zone", data), "open portal accepts bag items")
	win.drop("zone", data)
	await _frames(1)
	expect(ItemManager.carried_ids == [its[1].instance_id], "two left the bag (%s)" % str(ItemManager.carried_ids))
	var delivered: Array = DungeonManager.delivery.items.map(func(it: ItemInstance) -> int: return it.instance_id)
	expect(delivered == [its[0].instance_id, its[2].instance_id], "both delivered in order (%s)" % str(delivered))
	expect(win.zone_item_ids() == delivered, "portal shows delivered items")
	expect(win.last_drop["sucked"] == delivered and win.last_drop["spat"].is_empty(), "wanted items are sucked in")
	expect(win.find_child("Fx%d" % its[0].instance_id, false, false) != null, "suck animation plays")
	room.free()


func test_unwanted_item_is_spat_onto_the_map() -> void:
	# 요청에 없는 아이템 (회복약) 은 포탈이 뱉어 맵으로 날아간다. 땅에 닿으면 바닥 아이템이 보인다
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, ["res://data/items/potion_hp.tres", "res://data/items/wooden_sword.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(1))
	win.drop("zone", win.bag_slot(0).make_drag_data())
	var potion: ItemInstance = its[0]
	expect(potion.state == ItemInstance.State.INCOMING and not (potion.instance_id in ItemManager.carried_ids), "potion back on the floor")
	expect(not DungeonManager.delivery.items.has(potion), "potion not in the portal")
	expect(win.last_drop["sucked"] == [its[1].instance_id], "sword still sucked in")
	expect(win.last_drop["spat"].size() == 1 and win.last_drop["spat"][0]["id"] == potion.instance_id, "potion spat")
	expect(win.last_drop["reason"] == "" and win.last_drop["spat"].size() == 1, "spit back shows no message (%s)" % win.last_drop["reason"])
	expect(not room.views[potion.instance_id].visible, "floor item hidden while flying")
	await tree.create_timer(InventoryWindow.SPIT_SECONDS + 0.3).timeout
	expect(room.views[potion.instance_id].visible, "floor item visible after landing")
	room.free()


func test_take_back_from_portal_until_bag_full() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var win = room.inventory
	_click(win.bag_slot(0))
	_click(win.bag_slot(1))
	_click(win.bag_slot(2))
	win.drop("zone", win.bag_slot(0).make_drag_data())
	await _frames(1)
	# 보자기가 비어서 창이 자동으로 닫혔다 (전달 후 자동 닫기). 다시 연다
	room.open_inventory()
	await _frames(1)
	ItemManager.bag_size = 2
	_click(win.zone_cell(0))
	_click(win.zone_cell(1))
	_click(win.zone_cell(2))
	var data: Dictionary = win.zone_cell(0).make_drag_data()
	expect(data["from"] == "zone" and data["ids"].size() == 3, "drag three from portal")
	expect(win.can_drop("bag", data), "bag accepts portal items")
	win.drop("bag", data)
	await _frames(1)
	expect(ItemManager.carried_ids == [its[0].instance_id, its[1].instance_id], "took back until full (%s)" % str(ItemManager.carried_ids))
	expect(win.last_drop["reason"] == "보자기가 가득 찼어요", "reason for the rest")
	expect(win.zone_item_ids() == [its[2].instance_id], "one stays in the portal")
	room.free()


func test_closed_portal_rejects() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, ["res://data/items/wooden_sword.tres"], false)
	var win = room.inventory
	room.player.position = WorldView.delivery_zone().get_center()  # 닫히면 밀려나므로 다시 세운다
	var data: Dictionary = win.bag_slot(0).make_drag_data()
	expect(not win.can_drop("zone", data), "closed portal does not accept")
	expect(its[0].instance_id in ItemManager.carried_ids, "item stays in bag")
	room.free()


## 7단계 (INV-01 ~ 03): 맵이 화면 전체이고 좌우 열이 없다. E 창은 맵 위에 뜨고, 요청 오버레이는 맵 오른쪽 위에 있어 창과 겹치지 않는다
func test_layout_without_side_columns() -> void:
	var room = _room()
	await _frames(3)
	expect(room.find_child("ItemListPanel", true, false) == null, "no item list column")
	expect(not ("list_panel" in room), "room has no list panel")
	var map: Rect2 = WorldView.MAP_SCREEN
	expect(map.size.x >= 1200 and map.size.y >= 480, "map fills the screen: %s" % map)
	expect(map.encloses(InventoryWindow.SHELF_RECT) and map.intersects(InventoryWindow.PANEL_RECT), "windows float over the map")
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})
	await _frames(3)
	var ui = room.get_node("DungeonUi")
	var box: Control = ui._quest_box
	expect(box.visible, "quest overlay visible during a quest")
	var r := Rect2(box.position, box.size)
	expect(map.encloses(r) and r.position.x > map.get_center().x and r.end.y < map.get_center().y, "quest overlay in the top-right corner: %s" % r)
	expect(not r.intersects(InventoryWindow.SHELF_RECT) and not r.intersects(InventoryWindow.ZONE_RECT) and not r.intersects(InventoryWindow.PANEL_RECT), "overlay not hidden by the window")
	room.free()


func test_panels_are_symmetric_and_shelf_zone_blur_the_map() -> void:
	# R01 B-1안 + UI-STORAGE-SIZE-01: 보자기 (454x384) 는 창고 좌측 (40,58) 고정, 선반 (522x454) · 포탈 (384x384) 판은 그 오른쪽 간격 16 에 같은 위쪽 (y 58). 보자기 · 선반 · 전달 모드 모두 맵을 흐린다 (PLAY-FIX-03 P02)
	var bag := InventoryWindow.PANEL_RECT
	var right := InventoryWindow.SHELF_RECT
	expect(bag.size == Vector2(454, 384) and right.size == Vector2(522, 454), "approved panel sizes: %s %s" % [bag.size, right.size])
	expect(InventoryWindow.ZONE_RECT == Rect2(right.position, Vector2(384, 384)), "zone panel keeps its size at the shelf position")
	expect(right.end.x <= 1032.0 and right.end.y <= 528.0, "shelf stops before the request overlay and the hero panel: %s" % right)
	expect(bag.position.is_equal_approx(Vector2(40, 58)) and is_equal_approx(right.position.x, bag.end.x + InventoryWindow.PANEL_GAP) and is_equal_approx(bag.position.y, right.position.y), "B-1: bag left, shelf/zone right of it, same top")
	var room = _room()
	await _frames(3)
	expect(InventoryWindow.BLUR_AREA == Rect2(0, 0, 1280, WorldView.MAP_SCREEN.end.y), "blur covers the whole storage map (P02)")
	room.open_inventory()
	await _frames(2)
	expect(room.inventory.mode == InventoryMode.Mode.BAG and room.inventory.map_blurred(), "bag mode blurs the whole map (P02)")
	var panel: Control = room.inventory.get_node("BagPanel")
	expect(panel.get_global_rect().position.is_equal_approx(bag.position), "bag panel at the left of centre: %s" % panel.get_global_rect())
	room.close_inventory()
	var b: Rect2 = room.shelves[0].bounds()
	room.player.position = Vector2(b.get_center().x, b.end.y + 20)
	await _frames(3)
	room.open_inventory()
	await _frames(2)
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.inventory.map_blurred(), "shelf mode blurs the map")
	room.close_inventory()
	expect(not room.inventory.map_blurred(), "closed: no blur")
	var ui = room.get_node("DungeonUi")
	ui.set_zone_guide(true)  # 전달구역을 연다 (닫혀 있으면 밖으로 밀려난다)
	room.player.position = WorldView.delivery_zone().get_center()
	await _frames(3)
	room.open_inventory()
	await _frames(2)
	expect(room.inventory.mode == InventoryMode.Mode.ZONE and room.inventory.map_blurred(), "zone mode blurs the map")
	ui.set_zone_guide(false)
	room.free()


func test_map_shelf_always_six_tiers_with_clutter() -> void:
	# 맵 선반도 E 창 선반처럼 언제나 6칸 (3단 책장 두 개) 을 그리고, 못 쓰는 칸만 거미줄로 덮는다
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var s: StorageFacility = room.shelves[0]
	var n: int = s.state.slot_count
	expect(n < 6, "starts with fewer than 6 slots (%d)" % n)
	var size_before: Vector2 = s.world_size()
	expect(s.size() == Vector2(96, 85), "body is the new 96x85 art")
	for k in 6:
		expect(s.has_clutter(k) == (k >= n), "slot %d clutter %s (slot_count %d)" % [k, k >= n, n])
	room.add_slot_next()
	await tree.process_frame
	expect(not s.has_clutter(n) and s.has_clutter(5), "adding a slot clears only that clutter")
	expect(s.world_size() == size_before, "shelf size does not change with slots")
	tree.root.remove_child(room)
	room.free()



## 선반창: 원본 전체를 비율 그대로 보여 주고, 6칸 x 6개가 각 보관 영역 안에서 겹치지 않으며 아래 줄은 받침에 닿는다
func test_shelf_cells_follow_the_compartments() -> void:
	var room = _room()
	await _frames(3)
	var state: FacilityState = room.shelves[0].state
	while state.slot_count < 6:
		state.add_slot()
	var arts := ["res://data/items/potion_hp.tres", "res://data/items/potion_hp_l.tres"]
	for k in 6:
		for i in 6:
			var item := ItemManager.create_item(load(arts[i % 2]), 0)
			item.state = ItemInstance.State.INCOMING
			ItemManager.floor_into(item, state, k)
	await _open_shelf_with(room, [])
	var win = room.inventory
	var panel: Rect2 = win.get_node("ShelfPanel").get_global_rect()
	expect(panel == InventoryWindow.SHELF_RECT, "shelf panel keeps the approved rect: %s" % panel)
	var body: Control = win.find_child("ShelfBody", true, false)
	var whole := body.get_global_rect()
	var master := StorageFacility.BODY_MASTER_SIZE
	expect(panel.encloses(whole), "whole shelf art inside the panel: %s" % whole)
	expect(absf(whole.size.x / whole.size.y - master.x / master.y) < 0.005, "original aspect ratio: %s" % whole.size)
	var art: Control = body.get_parent()
	var shown: Array[Rect2] = []
	var clicks: Array[Rect2] = []
	for k in 6:
		var area := InventoryWindow.tier_rect(k)
		area.position += art.global_position
		for i in 6:
			var cell: ItemSlot = win.shelf_cell(k, i)
			if cell == null:
				expect(false, "cell %d of slot %d missing" % [i, k])
				continue
			var r := cell.get_global_rect()
			var icon: TextureRect = cell.get_child(0)
			expect(icon.size == InventoryWindow.SHELF_ICON, "icon 56")
			var used := Rect2(icon.texture.get_image().get_used_rect())
			var s := icon.size / icon.texture.get_size()
			var visible := Rect2(icon.global_position + used.position * s, used.size * s)
			expect(area.grow(0.01).encloses(visible), "drawn item stays in its compartment: %s in %s" % [visible, area])
			expect(r.size.is_equal_approx(InventoryWindow.SHELF_CELL), "click cell 75 x 62: %s" % r.size)
			expect(panel.encloses(r), "click cell inside the panel")
			expect(r.grow(0.01).encloses(visible), "visible art inside its click cell: %s in %s" % [visible, r])
			if i < 3:
				expect(absf(visible.end.y - area.end.y) <= 1.0, "bottom row rests on the board: %.1f vs %.1f" % [visible.end.y, area.end.y])
			for other in clicks:
				expect(not r.intersects(other), "click cells do not overlap: %s %s" % [r, other])
			for other in shown:
				expect(not visible.intersects(other), "drawn items do not overlap")
			clicks.append(r)
			shown.append(visible)
	room.free()


## 일시 추가 용량 (18칸): 판만 선반 높이까지 늘고 닫기 버튼과 겹치지 않으며, 용량이 돌아오면 원래 높이
func test_bag_grows_for_temporary_capacity() -> void:
	var room = _room()
	await _frames(3)
	room.open_inventory()
	var win = room.inventory
	win.refresh([], 18)
	await _frames(2)
	var panel: Control = win.get_node("BagPanel")
	var close: Control = win.get_node("BagCloseFrame/CloseButton")
	expect(panel.get_global_rect().size == Vector2(454, 454), "four rows use the tall panel: %s" % panel.get_global_rect())
	for i in 18:
		var r: Rect2 = win.bag_slot(i).get_global_rect()
		expect(panel.get_global_rect().encloses(r) and not r.intersects(close.get_global_rect()), "slot %d inside, clear of the close button: %s" % [i, r])
	win.refresh([], 15)
	await _frames(2)
	expect(panel.get_global_rect().size == Vector2(454, 384), "three rows: back to the normal height: %s" % panel.get_global_rect())
	expect(close.get_global_rect().end.y == panel.get_global_rect().end.y, "close button follows the panel bottom")
	room.free()


## 자동 전달 안내는 선반창 · 보자기 · 증강 HUD · 스킬 칸을 가리지 않는다 (R01 I-01: 오른쪽 열 아래. 긴급 요청 패널과의 비겹침은 test_augment_hud)
func test_transfer_notice_stays_clear_of_the_request_overlay() -> void:
	var room = _room()
	await _frames(3)
	await _open_shelf_with(room, [])
	var win = room.inventory
	win.show_notice("자동 전달 +2\n선반 1로 전송 +12\n선반 6으로 전송 +12")
	await _frames(2)
	var r: Rect2 = win.get_node("TransferNotice").get_global_rect()
	var bag_tall := Rect2(InventoryWindow.PANEL_RECT.position, Vector2(InventoryWindow.PANEL_RECT.size.x, InventoryWindow.PANEL_TALL))
	expect(r.position.x > InventoryWindow.SHELF_RECT.end.x and r.end.x <= 1280.0 and r.end.y <= 464.0 and r.position.y >= InventoryWindow.SHELF_RECT.position.y, "notice in the right column, above the skill slots: %s" % r)
	expect(not r.intersects(bag_tall) and not r.intersects(Rect2(40, 458, 392, 52)), "clear of the tall bag and the augment HUD: %s" % r)
	room.free()


## 선반 아이템 개별 Ctrl + 클릭: 누른 아이템만 고르고, 오버 표시는 그 칸에만 보인다
func test_shelf_each_item_click_selects_only_that_item() -> void:
	var room = _room()
	await _frames(3)
	await _open_shelf_with(room, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres", "res://data/items/wooden_sword.tres", "res://data/items/herb.tres", "res://data/items/battle_hammer.tres"])
	var win = room.inventory
	for n in 6:
		var bag = win.bag_slot(0)
		win.drop("shelf:0", bag.make_drag_data())
		await _frames(1)
	expect(win.shelf_row_ids(0).size() == 6, "six items in shelf slot 0 (got %d)" % win.shelf_row_ids(0).size())
	for i in 6:
		var cell = win.shelf_cell(0, i)
		expect(cell != null, "shelf item %d has its own cell" % i)
		if cell == null:
			continue
		cell._on_hover_changed(true)
		expect(cell._style.border_width_left == 2, "hovered item %d shows outline" % i)
		_click(cell)
		expect(win.selected_ids() == [cell.item_id], "click on item %d selects only it" % i)
		win.clear_selection()
		cell._on_hover_changed(false)
		expect(cell._style.border_width_left == 0, "outline gone after leaving item %d" % i)
	room.free()
