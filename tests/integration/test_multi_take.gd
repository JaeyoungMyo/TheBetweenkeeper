# 전달 영역에 넣은 아이템을 Space (줍기) 로 되찾는다. 여러 개 꺼내기는 E 창 끌어 놓기 (test_inventory_window.gd)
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
	room.player.position = WorldView.delivery_zone().get_center()  # 전달 영역 안
	ui._deliver_item(it.instance_id)
	expect(DungeonManager.delivery.items.size() == 1 and im.carried_ids.is_empty(), "delivered into the zone")
	room.player.position = WorldView.delivery_zone().get_center()  # 전달 영역 안
	expect(ui._take_from_zone(), "Space at the zone takes the item back")
	expect(im.carried_ids.size() == 1 and DungeonManager.delivery.items.is_empty(), "item is in hand again")
	room.free()
	tree.paused = false
