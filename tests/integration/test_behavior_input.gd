# 동작 테스트 (헤드리스): 실제 입력 이벤트 (키보드 · 마우스) 를 뷰포트에 넣어 게임 씬을 조작한다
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


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func _room() -> Node:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	return room


func test_space_picks_up_and_e_opens_shelf_mode() -> void:
	# Space 로 주운 아이템이 보자기에 들어가고, 선반 앞에서 E 를 누르면 선반 모드 창이 열린다 (KEY-11, 13)
	var room = _room()
	await _frames(3)
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var target = room.tutorial_items[0]
	room.player.position = target.world_position + Vector2(0, 20)
	await _frames(2)
	await _key(KEY_SPACE)
	await _frames(2)
	expect(ItemManager.carried_ids.has(target.instance_id), "Space picks up nearby item")
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await _frames(2)
	await _key(KEY_E)
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.SHELF, "E in front of shelf opens shelf mode")
	room.free()


func test_removed_keys_do_nothing() -> void:
	# X · Z · Q · 숫자 1 ~ 6 (선반) 은 더 이상 쓰지 않는다 (KEY-10, 14). 방향키는 WASD 와 같은 이동 (PLAY-FIX-01-P20)
	var room = _room()
	await _frames(3)
	room._spawn_rest_items()  # 나머지 아이템 (튜토리얼은 처음에 1개)
	var target = room.tutorial_items[1]
	room.player.position = target.world_position + Vector2(0, 20)
	await _frames(2)
	await _key(KEY_X)
	expect(not ItemManager.carried_ids.has(target.instance_id), "X no longer picks up")
	await _key(KEY_SPACE)
	expect(ItemManager.carried_ids.has(target.instance_id), "Space picks up")
	await _key(KEY_Z)
	expect(ItemManager.carried_ids.has(target.instance_id) and target.state == ItemInstance.State.CARRIED, "Z no longer drops")
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await _frames(2)
	await _key(KEY_E)
	for k in [KEY_1, KEY_2, KEY_3]:
		await _key(k)
	expect(room.shelves[0].state.total_items() == 0, "number keys do not store into the shelf")
	await _key(KEY_E)
	var before: Vector2 = room.player.position
	for k in [KEY_LEFT]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = true
		Input.parse_input_event(ev)
		await _frames(4)
		ev = ev.duplicate()
		ev.pressed = false
		Input.parse_input_event(ev)
		await _frames(1)
	expect(room.player.position != before, "arrow keys move the player like WASD")
	room.free()


func test_wasd_moves_player() -> void:
	# 이동은 WASD (KEY-10)
	var room = _room()
	await _frames(3)
	room.player.position = Vector2(640, 470)
	await _frames(1)
	var start: Vector2 = room.player.position
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_D
	ev.keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(6)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await _frames(1)
	expect(room.player.position.x > start.x, "D moves right (%s -> %s)" % [start, room.player.position])
	room.free()


func test_key_one_finds_same_item() -> void:
	# 같은 아이템 찾기는 숫자 1 (KEY-12, 스킬을 찍었을 때)
	var room = _room()
	await _frames(3)
	MetaService.levels["find_same"] = 1  # 스킬을 찍은 상태
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var a = room.tutorial_items[0]
	ItemManager.try_pick_up(a, a.world_position)
	var twin = room.add_item(load("res://data/items/%s.tres" % a.data.item_id), Vector2(700, 480))
	await _frames(1)
	await _key(KEY_1)
	expect(room._find_views.any(func(v): return v.item == twin), "key 1 highlights the same item on the floor (views %d, msg %s)" % [room._find_views.size(), room.message.text])
	room.free()
	MetaService.reset_all()


func test_menu_keys_open_and_close() -> void:
	# F1 디버그 메뉴, ESC 메뉴 토글
	var room = _room()
	await _frames(3)
	# 앞 테스트가 남긴 방은 치운다 (남은 방의 메뉴가 ESC 를 먼저 받으면 이 방의 메뉴가 열리지 않는다)
	for c in tree.root.get_children():
		if c != room and c.has_node("PauseMenu"):
			c.free()
	var debug = DebugHub.menu
	# 전역 메뉴는 앞선 테스트가 열어 둘 수 있다. 시작 상태를 닫힘으로 맞춘다
	debug.panel.hide()
	debug._v22_panel.hide()
	await _key(KEY_F1)
	await _frames(2)
	expect(debug.panel.visible, "F1 opens debug menu")
	await _key(KEY_F1)
	await _frames(2)
	expect(not debug.panel.visible, "F1 closes debug menu")
	# 설정은 메뉴 (P · ESC) 안에 있다. F2 는 더 이상 쓰지 않는다
	await _key(KEY_ESCAPE)
	await _frames(2)
	expect(room.get_node("PauseMenu")._overlay.visible, "ESC opens the menu")
	await _key(KEY_ESCAPE)
	await _frames(2)
	expect(not room.get_node("PauseMenu")._overlay.visible, "ESC closes the menu")
	room.free()


func test_only_e_closes_shelf() -> void:
	# 창 닫기는 E (또는 ESC) 로 한다. Space 는 열린 선반 모드 창을 닫지 않는다
	var room = _room()
	await _frames(3)
	var shelf = room.shelves[0]
	room.player.position = shelf.position + Vector2(0, 60)
	room.shelf = shelf
	room.open_inventory()
	await _frames(1)
	await _key(KEY_SPACE)
	await _frames(1)
	expect(room.room_panel_visible(), "Space does not close the shelf")
	await _key(KEY_E)
	await _frames(1)
	expect(not room.room_panel_visible(), "E closes the shelf")
	room.free()


func test_delivery_zone_has_no_wall_when_closed() -> void:
	# 전달 영역은 열림 · 닫힘과 상관없이 캐릭터가 지나갈 수 있다 (물리 벽이 없다)
	var room = _room()
	await _frames(3)
	var ui = room.find_child("DungeonUi", true, false)
	var walls := 0
	for c in room.get_children():
		if c is StaticBody2D and c.position.distance_to(WorldView.delivery_zone().get_center()) < 1.0:
			walls += 1
	expect(walls == 0, "no body blocks the delivery zone (got %d)" % walls)
	room.free()
