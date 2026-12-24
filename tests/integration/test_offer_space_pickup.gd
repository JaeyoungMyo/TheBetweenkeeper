# BUG-OFFER-INPUT-01: 증강 제안을 Space 로 확정해도 발밑 바닥 아이템을 줍지 않는다. 평소 Space 줍기는 그대로 동작한다
extends TestBase

const ITEM := preload("res://data/items/battle_hammer.tres")

var tree: SceneTree


func _press(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_space_on_offer_does_not_pick_floor_item() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	EconomyManager.run_sp = 50
	growth.open_run_end(func() -> void: pass)
	var item: ItemInstance = room.add_item(ITEM, room.player.position)
	var carried_before := ItemManager.carried_ids.size()
	await _press(KEY_SPACE)
	expect(not growth._open, "Space confirms the augment offer")
	expect(ItemManager.carried_ids.size() == carried_before and item.state == ItemInstance.State.INCOMING, "the same Space does not pick the floor item")
	room.free()
	tree.paused = false


func test_space_without_offer_still_picks_floor_item() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var item: ItemInstance = room.add_item(ITEM, room.player.position)
	await _press(KEY_SPACE)
	expect(item.instance_id in ItemManager.carried_ids, "normal Space pickup still works")
	room.free()
	tree.paused = false
