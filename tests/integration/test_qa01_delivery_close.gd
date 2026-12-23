# TUT-PLAY-01-QA-01 (T04): 긴급 요청 전달 성공 시 보자기 닫힘 회귀.
# 마지막 필수 품목 전달로 요청이 성공하면 보자기가 닫히고, 다른 소지품은 그대로 남는다.
# 부분 전달 (성공 없음) 은 열린 채로 둔다. 빈 보자기 닫힘은 기존 동작 그대로.
extends TestBase

var tree: SceneTree


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	return room


func _carry(room, path: String) -> ItemInstance:
	var it: ItemInstance = room.add_item(load(path), room.player.position)
	ItemManager.try_pick_up(it, it.world_position)
	return it


## 요청을 띄우고, 포탈 앞에서 보자기를 연다 (전달 모드)
func _open_zone_with(room, required: int, paths: Array) -> Array:
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1,
		"fixed_lines": [{"item_kind": "wooden_sword", "required": required}]})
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


func test_last_required_item_closes_bag_and_keeps_leftovers() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, 1, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	expect(room.inventory_open(), "bag is open in zone mode before delivery")
	var win = room.inventory
	win.drop("zone", win.bag_slot(0).make_drag_data())
	await _frames(1)
	expect(DungeonManager.quests.quest != null and DungeonManager.quests.quest.status == Quest.Status.SUCCESS, "quest succeeded by the last required item")
	expect(not room.inventory_open(), "bag closes at once when the request succeeds")
	expect(ItemManager.carried_ids == [its[1].instance_id], "leftover item stays carried (%s)" % str(ItemManager.carried_ids))
	room.free()


func test_partial_delivery_keeps_bag_open() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, 2, ["res://data/items/wooden_sword.tres", "res://data/items/herb.tres"])
	var win = room.inventory
	win.drop("zone", win.bag_slot(0).make_drag_data())
	await _frames(1)
	expect(room.inventory_open(), "partial delivery (no success) keeps the bag open")
	expect(ItemManager.carried_ids.has(its[1].instance_id), "leftover still carried after partial delivery")
	room.free()


func test_empty_bag_closes_after_delivery() -> void:
	var room = _room()
	await _frames(3)
	var its: Array = await _open_zone_with(room, 2, ["res://data/items/wooden_sword.tres"])
	var win = room.inventory
	win.drop("zone", win.bag_slot(0).make_drag_data())
	await _frames(1)
	expect(ItemManager.carried_ids.is_empty(), "bag emptied (%s)" % str(ItemManager.carried_ids))
	expect(not room.inventory_open(), "empty bag closes as before")
	room.free()


## R01: 마을 판매 대상 전체를 전달하면 보자기가 닫히고, 목록 밖 소지품은 남는다
func test_full_sale_closes_bag_and_keeps_leftovers() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	var room = _room()
	await _frames(3)
	var ui = room.find_child("DungeonUi", true, false)
	_carry(room, "res://data/items/wooden_sword.tres")
	_carry(room, "res://data/items/herb.tres")
	ui._open_village()
	await _frames(1)
	var village = ui.village
	var sale_ids := []
	var leftover = null
	for id in ItemManager.carried_ids.duplicate():
		var it: ItemInstance = ItemManager.items[id]
		if village.sell_list.has(VillageRules.sell_key(village.config, it)):
			sale_ids.append(id)
		elif leftover == null:
			leftover = it
	expect(not sale_ids.is_empty() and leftover != null, "fixture: one sale item and one leftover (%s)" % str(village.sell_list))
	room.player.position = WorldView.delivery_zone().get_center()
	room.open_inventory()
	await _frames(1)
	ui.deliver_ids(sale_ids)
	await _frames(1)
	expect(village.sell_list.is_empty(), "sale list emptied by the full delivery")
	expect(not room.inventory_open(), "bag closes when the whole sale list is delivered")
	expect(leftover != null and ItemManager.carried_ids.has(leftover.instance_id), "leftover item stays carried")
	room.free()
