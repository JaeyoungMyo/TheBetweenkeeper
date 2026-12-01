# 선반에서 Space 로 여러 개 표시하고 X 로 한 번에 꺼낸다 (손 용량 안에서)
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


func test_marked_items_taken_out_together() -> void:
	SaveService.delete_save()
	ItemManager.reset_run()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui._running = false
	var im = room.get_node("/root/ItemManager")
	im.upgrade_bag(1)  # 기본 1칸에 두 개를 든다 (RQ1)
	# 아이템 두 개를 선반 1번 칸에 넣는다
	for k in 2:
		var it = im.create_item(load("res://data/items/potion_hp.tres"), 0)
		im.try_pick_up(it, it.world_position)
		im.place_carried(it.instance_id, room.shelves[0].state, 0)
	expect(im.carried_ids.is_empty(), "both items stored, hands empty")
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].position + Vector2(0, 60)  # 선반 앞에 서 있어야 패널이 유지된다
	room.shelf_panel.show_for(room.shelf.state, im.items, "선반 1")
	room.shelf_panel.show()
	room.shelf_panel.reset_selection()
	await _key(KEY_SPACE)
	room.shelf_panel.move_selection(1)
	await _key(KEY_SPACE)
	expect(room.shelf_panel._marked.size() == 2, "Space marks two items")
	await _key(KEY_X)
	await tree.process_frame
	expect(im.carried_ids.size() == 2, "X takes out both marked items (got %d)" % im.carried_ids.size())
	expect(not room.shelf_panel.visible, "panel closes after taking out")
	room.free()
	tree.paused = false


func test_delivered_item_can_be_taken_back_from_zone() -> void:
	SaveService.delete_save()
	ItemManager.reset_run()
	DungeonManager.delivery.items.clear()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui._running = false
	var im = room.get_node("/root/ItemManager")
	var it = room.add_item(load("res://data/items/potion_hp.tres"), Vector2(500, 400))
	im.try_pick_up(it, it.world_position)
	room.player.position = Vector2(305, 465)  # 전달 영역 안 (방 안)
	ui._deliver_item(it.instance_id)
	expect(DungeonManager.delivery.items.size() == 1 and im.carried_ids.is_empty(), "delivered into the zone")
	room.player.position = Vector2(305, 465)  # 전달 영역 안
	expect(ui._take_from_zone(), "X at the zone takes the item back")
	expect(im.carried_ids.size() == 1 and DungeonManager.delivery.items.is_empty(), "item is in hand again")
	room.free()
	tree.paused = false
