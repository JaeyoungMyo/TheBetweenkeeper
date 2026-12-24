# PLAY-FIX-07: P01 (OBS-06) 끌기 도중 던전 클리어 시 끌기 그림 잔류 · P04 다른 선반 앞 E 입력 시 보자기 창 한 프레임 열림
extends TestBase

var tree: SceneTree


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func _start_drag(room) -> void:
	var src := Panel.new()
	src.custom_minimum_size = Vector2(40, 40)
	room.add_child(src)
	src.force_drag({"ids": [], "from": "bag:0"}, Panel.new())
	await tree.process_frame


func _game_room():
	EconomyManager.reset_run()
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	DungeonManager.set_process(false)
	await tree.process_frame
	await tree.process_frame
	return room


func test_clear_during_drag_cancels_the_drag_before_the_offer() -> void:
	var room = await _game_room()
	var ui = room.find_child("DungeonUi", true, false)
	await _start_drag(room)
	expect(tree.root.get_viewport().gui_is_dragging(), "precondition: a drag is in progress")
	EconomyManager.v22_mode = false
	EconomyManager.augments = {}
	for a: Dictionary in EconomyManager.augment_table:
		EconomyManager.augments[a["id"]] = int(a["max"])
	EconomyManager.augments.erase("speed")
	EconomyManager.run_sp = 50
	ui._on_dungeon_completed(1)
	await tree.process_frame
	expect(room.growth._open, "the run-end offer opened")
	expect(not tree.root.get_viewport().gui_is_dragging(), "the drag is cancelled when the offer opens (OBS-06)")
	room.free()
	tree.paused = false


func test_e_at_another_shelf_opens_the_shelf_window_without_a_bag_frame() -> void:
	var room = await _game_room()
	room.player.position = room.shelves[0].global_position
	await _key(KEY_E)
	await _key(KEY_E)
	expect(not room.inventory.visible, "precondition: the shelf window is closed")
	room.player.position = room.shelves[1].global_position
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.physical_keycode = KEY_E
	ev.pressed = true
	Input.parse_input_event(ev)
	var bag_frames := 0
	var shelf_frames := 0
	for i in 4:
		await tree.process_frame
		if room.inventory.visible:
			if room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == room.shelves[1]:
				shelf_frames += 1
			else:
				bag_frames += 1
	expect(shelf_frames >= 3 and bag_frames == 0, "every frame the window is open shows the nearby shelf, never the bag (P04): shelf %d, bag %d" % [shelf_frames, bag_frames])
	Input.parse_input_event(_release())
	await tree.process_frame
	room.free()
	tree.paused = false


func _release() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.physical_keycode = KEY_E
	ev.pressed = false
	return ev
