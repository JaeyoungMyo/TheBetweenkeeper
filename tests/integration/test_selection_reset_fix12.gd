# PLAY-FIX-12: 선반 · 보자기 창을 닫으면 다중 선택 상태를 초기화한다 (재열기 시 이전 선택이 남지 않는다)
extends TestBase

const ITEM := preload("res://data/items/battle_hammer.tres")

var tree: SceneTree


func _room():
	EconomyManager.reset_run()
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	DungeonManager.set_process(false)
	return room


func test_bag_selection_is_cleared_on_close() -> void:
	var room = _room()
	await tree.process_frame
	var a: ItemInstance = room.add_item(ITEM, room.player.position)
	var b: ItemInstance = room.add_item(ITEM, room.player.position)
	ItemManager.try_pick_up(a, a.world_position)
	ItemManager.try_pick_up(b, b.world_position)
	room.open_inventory(false)
	await tree.process_frame
	room.inventory.toggle_select(a.instance_id)
	room.inventory.toggle_select(b.instance_id)
	expect(room.inventory.selected_ids().size() == 2, "precondition: two bag items selected")
	room.close_inventory()
	room.open_inventory(false)
	await tree.process_frame
	expect(room.inventory.selected_ids().is_empty(), "bag selection cleared after close and reopen (P02)")
	expect(a.instance_id in ItemManager.carried_ids and b.instance_id in ItemManager.carried_ids, "bag items kept in place (P04)")
	room.close_inventory()
	room.free()
	tree.paused = false


func test_shelf_selection_is_cleared_on_close() -> void:
	var room = _room()
	await tree.process_frame
	var shelf = room.shelves[0]
	var a: ItemInstance = room.add_item(ITEM, room.player.position)
	var b: ItemInstance = room.add_item(ITEM, room.player.position)
	ItemManager.try_pick_up(a, a.world_position)
	ItemManager.try_pick_up(b, b.world_position)
	ItemManager.place_carried(a.instance_id, shelf.state, 0)
	ItemManager.place_carried(b.instance_id, shelf.state, 1)
	room.shelf = shelf
	room.open_inventory(true)
	await tree.process_frame
	room.inventory.toggle_select(a.instance_id)
	room.inventory.toggle_select(b.instance_id)
	expect(room.inventory.selected_ids().size() == 2, "precondition: two shelf items selected")
	room.close_inventory()
	room.open_inventory(true)
	await tree.process_frame
	expect(room.inventory.selected_ids().is_empty(), "shelf selection cleared after close and reopen (P01)")
	expect(shelf.state.slot_items[0].has(a.instance_id) and shelf.state.slot_items[1].has(b.instance_id), "shelf items kept in their slots (P04)")
	room.close_inventory()
	room.free()
	tree.paused = false
