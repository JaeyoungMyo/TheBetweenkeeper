extends SceneTree

const OUT := "/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/playtest_block/"
const SLOT_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
var room
var held := {}
var t0 := 0
var lines: Array = []
var user_log_start := 0
var IM
var EM


func _initialize() -> void:
	t0 = Time.get_ticks_msec()
	run()


func elapsed() -> String:
	return "%.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0)


func L(s: String) -> void:
	var line := "[%s] %s" % [elapsed(), s]
	print("[PLAY] " + line)
	lines.append(line)
	var f := FileAccess.open(OUT + "driver.log", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\n")
		f.close()


func key_name(k: int) -> String:
	return OS.get_keycode_string(k)


func send(k: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = pressed
	Input.parse_input_event(ev)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func tap(k: int, n := 8) -> void:
	send(k, true)
	await frames(n)
	send(k, false)
	await frames(4)


func hold_set(k: int, on: bool) -> void:
	if on and not held.get(k, false):
		send(k, true)
		held[k] = true
	elif not on and held.get(k, false):
		send(k, false)
		held[k] = false


func release_all() -> void:
	for k in held.keys():
		hold_set(k, false)


func walk_until(cond: Callable, target: Vector2, max_frames: int, label := "") -> bool:
	var last: Vector2 = room.player.position
	var still := 0
	for i in max_frames:
		if cond.call():
			release_all()
			return true
		var p: Vector2 = room.player.position
		var d := target - p
		hold_set(KEY_RIGHT, d.x > 6.0)
		hold_set(KEY_LEFT, d.x < -6.0)
		hold_set(KEY_DOWN, d.y > 6.0)
		hold_set(KEY_UP, d.y < -6.0)
		await process_frame
		if p.distance_to(last) < 0.5:
			still += 1
		else:
			still = 0
			last = p
		if still > 90:
			L("  STUCK (%s) at %s target %s" % [label, str(p), str(target)])
			release_all()
			return cond.call()
	release_all()
	var ok: bool = cond.call()
	if not ok:
		L("  walk timeout (%s) at %s" % [label, str(room.player.position)])
	return ok


func tap_until(k: int, cond: Callable, tries: int, label: String, n := 8) -> int:
	for t in tries:
		tap(k, n)
		await frames(10)
		if cond.call():
			L("  [%s] key %s ok on try %d" % [label, key_name(k), t + 1])
			return t + 1
	L("  [%s] FAILED: key %s x%d had no effect" % [label, key_name(k), tries])
	return -1


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT + name + ".png")


func strip(t: String) -> String:
	return t.replace("[b]", "").replace("[/b]", "").replace("\n", " ")


func show_step() -> void:
	if room._step < room._steps.size():
		L("SHOWN step=%d: %s" % [room._step, strip(room._guide_label.text)])


func state() -> String:
	return "step=%d carried=%s panel=%s" % [room._step, str(IM.carried_ids), str(room.shelf_panel.visible)]


func wait_pass(idx: int, max_frames := 900) -> bool:
	for i in max_frames:
		if room._step > idx:
			L("  PASS step idx %d after %d frames" % [idx, i])
			return true
		await process_frame
	L("  NO PASS for step idx %d within %d frames; %s" % [idx, max_frames, state()])
	return false


func carrying(kind: String) -> bool:
	for id in IM.carried_ids:
		if IM.items.has(id) and IM.items[id].data.item_id == kind:
			return true
	return false


func carry_count() -> int:
	return IM.carried_ids.size()


func take_kind(kind: String, nav_max := 40) -> bool:
	var sp = room.shelf_panel
	for slot_i in range(sp._slot_ids.size()):
		var guard_s := 0
		while sp.selected_slot() != slot_i and guard_s < 6:
			tap(KEY_DOWN)
			L("    dbgdown slot=%d vis=%s" % [sp.selected_slot(), str(sp.visible)])
			guard_s += 1
		L("  dbg slot_i=%d now slot=%d sel=%d" % [slot_i, sp.selected_slot(), sp.selected_id()])
		for j in range(sp._slot_ids[slot_i].size()):
			var id: int = sp.selected_id()
			if id >= 0 and IM.items.has(id) and IM.items[id].data.item_id == kind:
				tap(KEY_X, 8)
				await frames(10)
				if carrying(kind):
					L("  took %s from shelf (slot %d)" % [kind, slot_i + 1])
					return true
			tap(KEY_RIGHT)
			L("    dbg slot=%d sel=%d" % [sp.selected_slot(), sp.selected_id()])
	L("  could not find/take %s from shelf; slots=%s" % [kind, str(sp._slot_ids)])
	return false


func find_buttons(node: Node, prefix: String) -> Array:
	var out := []
	if node is Button and str(node.text).begins_with(prefix):
		out.append(node)
	for c in node.get_children():
		out += find_buttons(c, prefix)
	return out


func click_global(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.global_position = pos
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(3)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = pos
	up.global_position = pos
	up.pressed = false
	Input.parse_input_event(up)
	await frames(6)


func fail_out(why: String) -> void:
	L("STOP: %s" % why)
	finish_report()


func finish_report() -> void:
	release_all()
	var txt := FileAccess.get_file_as_string("user://tutorial_log.txt")
	var all := txt.split("\n")
	L("---- user://tutorial_log.txt new lines ----")
	for i in range(user_log_start, all.size()):
		if all[i] != "":
			L(all[i])
	var cp := FileAccess.open(OUT + "tutorial_log_copy.txt", FileAccess.WRITE)
	if cp:
		cp.store_string(txt)
		cp.close()
	L("FINAL completed=%s step=%d" % [str(room.completed), room._step])
	quit()


func run() -> void:
	var before := FileAccess.get_file_as_string("user://tutorial_log.txt").split("\n")
	user_log_start = before.size()
	var packed: PackedScene = load("res://scenes/storage/tutorial_storage.tscn")
	room = packed.instantiate()
	get_root().add_child(room)
	await frames(90)
	IM = get_root().get_node_or_null("ItemManager")
	EM = get_root().get_node_or_null("EconomyManager")
	L("autoloads IM=%s EM=%s" % [str(IM != null), str(EM != null)])
	room.auto_return = false
	L("LAUNCHED, shelves=%d items=%d" % [room.shelves.size(), room.tutorial_items.size()])
	await shot("00_start")

	# ---- step 0: walk to an item
	show_step()
	var item0: ItemInstance = room.tutorial_items[0]
	await walk_until(func() -> bool: return room._near_any_item(), item0.world_position, 1500, "to item")
	if not await wait_pass(0, 120):
		fail_out("step 0")
		return
	# ---- step 1: X to pick up
	show_step()
	if await tap_until(KEY_X, func() -> bool: return carry_count() > 0, 3, "pick") < 0:
		L("  guess: X failed at dist %.0f; walking closer to item (pickup range is 48, step passes at 60)" % room.player.position.distance_to(item0.world_position))
		await walk_until(func() -> bool: return room.player.position.distance_to(item0.world_position) < 30.0, item0.world_position, 300, "closer")
		await tap_until(KEY_X, func() -> bool: return carry_count() > 0, 3, "pick closer")
	if carry_count() == 0:
		fail_out("step 1 pick")
		return
	await wait_pass(1, 120)
	# ---- step 2: walk to shelf
	show_step()
	var shelf_c: Vector2 = room.shelves[0].bounds().get_center()
	L("  shelf0 bounds=%s" % str(room.shelves[0].bounds()))
	await walk_until(func() -> bool: return room._near_shelf0(), shelf_c, 1500, "to shelf")
	if not await wait_pass(2, 120):
		fail_out("step 2")
		return
	# ---- step 3: E to open shelf
	show_step()
	await tap_until(KEY_E, func() -> bool: return room.room_panel_visible(), 3, "open shelf")
	if not await wait_pass(3, 120):
		fail_out("step 3")
		return
	await shot("01_shelf_open")
	# ---- step 4: 1 to store
	show_step()
	await tap_until(KEY_1, func() -> bool: return room._stored_count() >= 1, 3, "store slot1")
	if not await wait_pass(4, 120):
		fail_out("step 4")
		return
	# ---- step 5: E to close
	show_step()
	await tap_until(KEY_E, func() -> bool: return not room.room_panel_visible(), 3, "close shelf")
	if not await wait_pass(5, 120):
		fail_out("step 5")
		return
	# ---- step 6: store the rest
	show_step()
	var guard := 0
	while not room._all_stored() and guard < 8:
		guard += 1
		var target: ItemInstance = null
		for it in room.tutorial_items:
			if it.state == ItemInstance.State.INCOMING:
				target = it
				break
		if target == null:
			break
		var kind: String = target.data.item_id
		L("  next item %s at %s" % [kind, str(target.world_position)])
		await walk_until(func() -> bool: return room.player.position.distance_to(target.world_position) < 30.0, target.world_position, 900, "to " + kind)
		await tap_until(KEY_X, func() -> bool: return carry_count() > 0, 3, "pick " + kind)
		await walk_until(func() -> bool: return room._near_shelf0(), shelf_c, 900, "to shelf2")
		await tap_until(KEY_E, func() -> bool: return room.room_panel_visible(), 3, "open " + kind)
		var stored := false
		for i in range(6):
			tap(SLOT_KEYS[i])
			await frames(6)
			if target.state == ItemInstance.State.STORED:
				L("  %s stored in slot key %d" % [kind, i + 1])
				stored = true
				break
		if not stored:
			L("  %s NOT stored (carried=%s)" % [kind, str(IM.carried_ids)])
		await tap_until(KEY_E, func() -> bool: return not room.room_panel_visible(), 3, "close " + kind)
	if not await wait_pass(6, 300):
		fail_out("step 6")
		return
	await shot("02_all_stored")

	# ---- step 7: drop on floor
	show_step()
	var fi: ItemInstance = room._floor_item
	if fi == null:
		fail_out("floor item missing")
		return
	await walk_until(func() -> bool: return room.player.position.distance_to(fi.world_position) < 30.0, fi.world_position, 900, "to axe")
	await tap_until(KEY_X, func() -> bool: return IM.carried_ids.has(fi.instance_id), 3, "pick axe")
	await walk_until(func() -> bool: return false, Vector2(700, 480), 120, "away")
	await tap_until(KEY_Z, func() -> bool: return room._dropped_on_floor(), 3, "drop axe")
	if not await wait_pass(7, 120):
		fail_out("step 7")
		return

	# ---- step 8: potion quest
	show_step()
	await walk_until(func() -> bool: return room._near_shelf0(), shelf_c, 1500, "to shelf quest")
	await tap_until(KEY_E, func() -> bool: return room.room_panel_visible(), 3, "open shelf quest")
	await shot("03_quest_shelf")
	if not await take_kind("potion_hp"):
		fail_out("could not take potion")
		return
	L("  probe: try walking toward delivery while shelf panel still open")
	await walk_until(func() -> bool: return false, Vector2(700, 300), 120, "probe-locked")
	if room.room_panel_visible():
		L("  guess: shelf still open, pressing E to close it")
		await tap_until(KEY_E, func() -> bool: return not room.room_panel_visible(), 3, "close after take")
	var deliv: Vector2 = Rect2(860, 420, 80, 90).get_center()
	await walk_until(func() -> bool: return StorageService.near_rect(room.player.position, Rect2(860, 420, 80, 90)), deliv, 1500, "to delivery")
	await shot("04_delivery_near")
	await tap_until(KEY_Z, func() -> bool: return room._quest_done(), 3, "deliver potion")
	if not await wait_pass(9, 600):
		fail_out("step 8")
		return

	# ---- step 9: augment shop
	show_step()
	var growth = room.find_child("GrowthUi", true, false)
	await tap_until(KEY_B, func() -> bool: return growth.get("_open") == true, 3, "open shop")
	await shot("05_shop")
	var fo = get_root().gui_get_focus_owner()
	L("  focus owner in shop: %s" % (str(fo.text) if fo is Button else str(fo)))
	await tap_until(KEY_R, func() -> bool: return true, 1, "reroll R")
	L("  shop msg after R: %s" % str(growth.get("_message")))
	var b_ok := await tap_until(KEY_ENTER, func() -> bool: return EM.bought_count() >= 1, 2, "buy via Enter")
	if b_ok < 0:
		b_ok = await tap_until(KEY_SPACE, func() -> bool: return EM.bought_count() >= 1, 2, "buy via Space")
	if b_ok < 0:
		L("  keyboard buy failed; trying mouse click on first 구매 button")
		var btns := find_buttons(growth, "구매")
		if not btns.is_empty():
			var b: Button = btns[0]
			await click_global(b.get_global_rect().get_center())
		L("  bought_count after mouse=%d" % EM.bought_count())
	if not await wait_pass(10, 300):
		fail_out("step 9")
		return

	# ---- step 10: sleep, B during sleep
	show_step()
	await frames(30)
	if growth.get("_open") != true:
		await tap_until(KEY_B, func() -> bool: return growth.get("_open") == true, 2, "B during sleep")
		await tap_until(KEY_B, func() -> bool: return growth.get("_open") != true, 2, "B close during sleep")
	if not await wait_pass(11, 900):
		fail_out("step 10")
		return

	# ---- step 11: village, deliver sword and helmet
	show_step()
	await walk_until(func() -> bool: return room._near_shelf0(), shelf_c, 1500, "to shelf village")
	for kind in ["sword", "helmet"]:
		await tap_until(KEY_E, func() -> bool: return room.room_panel_visible(), 3, "open village shelf")
		if not await take_kind(kind):
			fail_out("village take " + kind)
			return
		if room.room_panel_visible():
			L("  guess: shelf still open, pressing E")
			await tap_until(KEY_E, func() -> bool: return not room.room_panel_visible(), 3, "close village")
		await walk_until(func() -> bool: return StorageService.near_rect(room.player.position, Rect2(860, 420, 80, 90)), deliv, 1500, "to delivery village")
		await tap_until(KEY_Z, func() -> bool: return not carrying(kind), 3, "deliver " + kind)
		await walk_until(func() -> bool: return room._near_shelf0(), shelf_c, 1500, "back to shelf")
	await shot("06_village_done_deliver")
	if not await wait_pass(12, 900):
		fail_out("step 11")
		return

	# ---- info steps 12..18: press next
	for idx in range(room._step, room._steps.size()):
		show_step()
		var ok := await tap_until(KEY_ENTER, func() -> bool: return room._step > idx, 2, "next via Enter")
		if ok < 0:
			ok = await tap_until(KEY_SPACE, func() -> bool: return room._step > idx, 2, "next via Space")
		if ok < 0:
			L("  keyboard next failed; trying mouse click")
			await click_global(room._guide_button.get_global_rect().get_center())
		if room._step <= idx:
			fail_out("info step %d" % idx)
			return

	await frames(200)
	L("COMPLETED=%s" % str(room.completed))
	await shot("99_end")
	finish_report()
