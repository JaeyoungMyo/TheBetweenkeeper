extends "lib.gd"
var room
var im
var inv
var ui
var t0 := 0

func kev(k: Key, p: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k; e.physical_keycode = k; e.pressed = p
	Input.parse_input_event(e)

func walk_to(p: Vector2, near := 10.0) -> void:
	var held := {}
	for i in 600:
		var d: Vector2 = p - room.player.position
		if d.length() <= near or room.player.locked:
			break
		var want := {KEY_D: d.x > 4, KEY_A: d.x < -4, KEY_S: d.y > 4, KEY_W: d.y < -4}
		for k in want:
			if want[k] != held.get(k, false):
				kev(k, want[k]); held[k] = want[k]
		await frames(1)
	for k in held:
		if held[k]:
			kev(k, false)
	await frames(8)

func wpos(p: Vector2) -> Vector2:
	return room.views.values()[0].get_parent().get_global_transform_with_canvas() * p if not room.views.is_empty() else p

func step_info(tag: String) -> void:
	var s: Dictionary = room._steps[room._step]
	print("STEP %d [%s] goal=%s bottom=%s label=%s sp_vis=%s" % [room._step, tag, s.get("goal", ""), s.get("text_bottom", ""), room._guide_label.get_parsed_text().replace("\n", " / "), str(room._ui.get("_sp_label").visible) if room._ui.get("_sp_label") != null else "?"])
	await shot("t%02d_%s" % [room._step, tag])

func wait_step(n: int, limit := 8.0) -> bool:
	var f := 0
	while is_instance_valid(room) and room._step < n and f < limit * 60:
		await frames(1); f += 1
	return is_instance_valid(room) and room._step >= n

func slot_center(id: int) -> Vector2:
	for i in 20:
		var s = inv.bag_slot(i)
		if s != null and s.item_id == id:
			return s.get_global_rect().get_center()
	return Vector2(-1, -1)

func front_of_shelf(s) -> Vector2:
	return Vector2(s.bounds().get_center().x, s.bounds().end.y + 14)

func cell_center(k: int, i: int) -> Vector2:
	return inv._shelf_row(k).get_global_rect().get_center()

func shelf_item_cell(kind: String):
	for k in 6:
		for i in 6:
			var c = inv.shelf_cell(k, i)
			if c != null and c.item_id >= 0 and str(im.items[c.item_id].data.item_id) == kind and c.is_visible_in_tree():
				return c
	return null

func floor_items() -> Array:
	return im.items.values().filter(func(x): return x.state == ItemInstance.State.INCOMING)

func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	root.add_child(room); current_scene = room
	await frames(5)
	im = au("ItemManager"); inv = room.inventory; ui = room._ui
	await wait(1.5)
	print("INFO steps=%d items=%d floor=%d" % [room._steps.size(), room.tutorial_items.size(), floor_items().size()])
	await step_info("start")
	check("0040-one", floor_items().size() == 1, "floor items at start: %d" % floor_items().size())
	var first = floor_items()[0]
	check("0485", room.views[first.instance_id].find_outline == false, "first item not green outlined")
	await walk_to(first.world_position, 14)
	check("0040-walk", room._step >= 1, "walking next to the item advances: step=%d" % room._step)
	await step_info("space")
	await key(KEY_SPACE)
	check("0040-space", first.state == ItemInstance.State.CARRIED and room._step >= 2, "Space picks into the bag, step=%d" % room._step)
	await step_info("toshelf")
	await walk_to(front_of_shelf(room.shelves[0]), 8)
	check("0041", room._step >= 3, "arriving at the shelf advances: step=%d" % room._step)
	await step_info("open")
	await key(KEY_E)
	await wait(0.3)
	check("0042", room.inventory_open() and inv.mode == InventoryMode.Mode.SHELF and room._step >= 4, "E opens the shelf window, step=%d" % room._step)
	await step_info("drag")
	print("INFO shelf0 slot_count=%d" % room.shelves[0].state.slot_count)
	await drag(slot_center(first.instance_id), cell_center(0, 0))
	await wait(0.6)
	check("0043", first.state == ItemInstance.State.STORED and room._step >= 5, "dragged into the shelf cell: state=%d step=%d" % [first.state, room._step])
	await step_info("close")
	var x0: Vector2 = room.player.position
	kev(KEY_D, true); await frames(20); kev(KEY_D, false); await frames(3)
	var locked_move: bool = room.player.position == x0
	await key(KEY_E)
	await wait(0.3)
	check("0044", locked_move and not room.inventory_open() and room._step >= 6, "cannot move with the window open=%s, E closes, step=%d" % [locked_move, room._step])
	await wait(0.6)
	await step_info("rest")
	var guard := 0
	while not floor_items().is_empty() and guard < 8:
		var it = floor_items()[0]
		await walk_to(it.world_position, 14)
		await key(KEY_SPACE)
		await wait(0.2)
		guard += 1
	check("0045", room._step >= 7 and floor_items().is_empty(), "all remaining picked with Space: carried=%d step=%d" % [im.carried_ids.size(), room._step])
	await wait(0.6)
	await step_info("multi")
	await walk_to(front_of_shelf(room.shelves[0]), 8)
	await key(KEY_E)
	await wait(0.3)
	var ids: Array = im.carried_ids.duplicate()
	await click(slot_center(ids[0]), MOUSE_BUTTON_LEFT, true)
	await click(slot_center(ids[1]), MOUSE_BUTTON_LEFT, true)
	await click(slot_center(ids[2]), MOUSE_BUTTON_LEFT, true)
	await click(slot_center(ids[3]), MOUSE_BUTTON_LEFT, true)
	print("INFO selected=", inv.selected_ids())
	await shot("t07_selected")
	await drag(slot_center(ids[0]), cell_center(mini(1, room.shelves[0].state.slot_count - 1), 0))
	await wait(0.6)
	var stored: int = ids.filter(func(i): return im.items[i].state == ItemInstance.State.STORED).size()
	check("0046-store", stored >= 2 and room._step >= 8, "several selected items moved together: stored=%d step=%d" % [stored, room._step])
	# 0046 꺼내기 방향: 두 개를 골라 보자기로
	await step_info("urgent")
	var cells := []
	for k in 6:
		for i in 6:
			var c = inv.shelf_cell(k, i)
			if c != null and c.item_id >= 0 and c.is_visible_in_tree():
				cells.append(c)
	var potion_cell = shelf_item_cell("potion_hp")
	var other = null
	for c in cells:
		if c != potion_cell:
			other = c
			break
	var pid: int = potion_cell.item_id
	var oid: int = other.item_id
	await click(potion_cell.get_global_rect().get_center(), MOUSE_BUTTON_LEFT, true)
	await click(other.get_global_rect().get_center(), MOUSE_BUTTON_LEFT, true)
	var sel: Array = inv.selected_ids()
	await shot("t08_selected_shelf")
	await drag(potion_cell.get_global_rect().get_center(), slot_center(-1) if false else inv.bag_slot(9).get_global_rect().get_center())
	await wait(0.6)
	check("0046-take", sel.size() == 2 and pid in im.carried_ids and oid in im.carried_ids, "two shelf items selected and taken out together: sel=%s carried=%s" % [sel, im.carried_ids])
	check("0047", room._step >= 9 and au("DungeonManager").quests.is_active(), "urgent request and potion taken from shelf: step=%d" % room._step)
	await key(KEY_E)
	await wait(0.3)
	await step_info("deliver")
	await walk_to(WorldView.delivery_zone().get_center(), 8)
	await key(KEY_E)
	await wait(0.3)
	await shot("t09_zone")
	await drag(slot_center(pid), inv._zone_drop.get_global_rect().get_center())
	await wait(1.5)
	check("0048", room._step >= 10, "potion delivered through the portal: step=%d" % room._step)
	check("0054", room._step >= 10, "request completed although two items were taken out (no forced put back)")
	await step_info("sleep")
	var sleep_from := Engine.get_physics_frames()
	var ids_before: Array = im.items.keys()
	var st0: int = room._step
	while not ui._village_active and Engine.get_physics_frames() - sleep_from < 60 * 45:
		await frames(5)
	var slept := (Engine.get_physics_frames() - sleep_from) / 60.0
	check("0049", ui._village_active and slept > 26.0 and slept < 33.0 and not room.growth._open, "rest lasted %.1f s then village sale, no augment offer" % slept)
	await wait(1.0)
	await step_info("sell")
	var lines: Array = Array(ui.village.list_lines())
	print("INFO all items=", im.items.values().map(func(x): return "%d:%s:state%d" % [x.instance_id, x.data.item_id, x.state]))
	var counts := {}
	for x in im.items.values():
		if x.state in [ItemInstance.State.STORED, ItemInstance.State.CARRIED, ItemInstance.State.INCOMING]:
			counts[str(x.data.item_id)] = counts.get(str(x.data.item_id), 0) + 1
	print("INFO sell list=", lines, " stock=", counts, " sell_list=", ui.village.sell_list)
	var live := {}
	for x in im.items.values():
		if x.state != ItemInstance.State.SOLD:
			live[x.data.category] = live.get(x.data.category, 0) + 1
	print("INFO live stock by category=", live)
	check("0050", live.get("물약", 0) == 3 and live.get("무기", 0) == 2 and live.get("방어구", 0) == 2 and int(ui.village.sell_list.get("회복약 (소)", 0)) >= 1 and int(ui.village.sell_list.get("무기", 0)) >= 1 and int(ui.village.sell_list.get("방어구", 0)) >= 1, "stock 3/2/2 and each category listed: live=%s list=%s" % [live, ui.village.sell_list])
	check("0062-kept", ids_before.all(func(i): return im.items.has(i)), "items owned before the sale are all kept")
	var n_items: int = im.items.size()
	var list0: String = str(ui.village.sell_list)
	# 0063: 판매 없이 시간 초과 → 다시 열린다
	var total: float = ui.village.time_left
	var reopened := false
	var before_t: float = ui.village.time_left
	await wait(2.0)
	var ticking: bool = ui.village.time_left < before_t - 1.0
	ui.village.time_left = 1.0  # 판매 시간을 1초로 줄여 초과를 재현한다 (판정 · 다시 열기 로직은 그대로)
	var f0 := 0
	while f0 < 900 and not reopened:
		await frames(5); f0 += 5
		reopened = ui.village != null and ui.village.time_left > 10.0
	print("INFO sale total=%.0f ticking=%s reopened_left=%.0f" % [total, ticking, ui.village.time_left])
	await wait(1.0)
	check("0063", reopened and room._step == 11 and not room.completed, "zero sales and time over: sale reopened=%s step=%d completed=%s" % [reopened, room._step, room.completed])
	await shot("t11_reopened")
	check("0063-nodup", im.items.size() == n_items and str(ui.village.sell_list) == list0, "reopened sale: items %d -> %d, list %s -> %s" % [n_items, im.items.size(), list0, ui.village.sell_list])
	if room.inventory_open():
		await key(KEY_E)
	await walk_to(front_of_shelf(room.shelves[0]), 8)
	await key(KEY_E)
	await wait(0.3)
	var sid := -1
	for kind in ["wooden_sword", "iron_sword", "iron_helmet"]:
		var c = shelf_item_cell(kind)
		if c != null and ui.village.list_lines().size() > 0 :
			sid = c.item_id
			await click(c.get_global_rect().get_center())
			await drag(c.get_global_rect().get_center(), inv.bag_slot(9).get_global_rect().get_center())
			break
	print("INFO took for sale id=", sid, " carried=", im.carried_ids)
	await wait(0.4)
	await key(KEY_E)
	await wait(0.3)
	await walk_to(WorldView.delivery_zone().get_center(), 8)
	await key(KEY_E)
	await wait(0.3)
	await drag(slot_center(sid), inv._zone_drop.get_global_rect().get_center())
	await wait(2.0)
	var mid: int = room._step
	var btn: Button = ui._village_end_btn
	print("INFO after one sale step=%d button=%s visible=%s left=%.0f list=%s" % [mid, btn.text, btn.is_visible_in_tree(), ui.village.time_left, ui.village.list_lines()])
	await shot("t11_sold_one")
	if room.inventory_open():
		await key(KEY_E)
	await click(btn.get_global_rect().get_center())
	check("0062", await wait_step(12, 4.0), "one sale then end button moves on: step %d -> %d" % [mid, room._step])
	await step_info("appoint")
	check("0067-pose", room._pose != "", "pose=%s" % room._pose)
	var seen := [room._step]
	var f := 0
	var last_at := -1
	var n: int = room._steps.size()
	while is_instance_valid(room) and room._step < n - 1 and f < 4:
		await wait(1.0)
		print("INFO page %d button=%s visible=%s" % [room._step, room._guide_button.text, room._guide_button.visible])
		await click_c(room._guide_button)
		await frames(3)
		f += 1
		seen.append(room._step)
		await step_info("page%d" % room._step)
	check("0051-nobutton", room._step == n - 1 and not room._guide_button.visible, "last page (%d) has no start button" % room._step)
	var t_last := Engine.get_physics_frames()
	while current_scene == room and Engine.get_physics_frames() - t_last < 60 * 8:
		await frames(1)
	f = Engine.get_physics_frames() - t_last
	last_at = 0
	var took := (f - last_at) / 60.0 if last_at >= 0 else -1.0
	await wait(1.0)
	var sc := str(current_scene.scene_file_path) if current_scene != null else ""
	var save = au("SaveService")
	check("0051", sc.ends_with("main_menu.tscn") and save.tutorial_done_saved() and took > 1.0 and took < 2.5, "last page %.2f s -> %s done=%s pages=%s" % [took, sc, save.tutorial_done_saved(), seen])
	await shot("t_menu")
	print("INFO menu=", texts(current_scene).filter(func(t): return "튜토리얼" in t))
