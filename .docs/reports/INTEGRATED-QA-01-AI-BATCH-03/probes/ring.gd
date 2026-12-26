extends "lib.gd"
func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room); current_scene = room
	await wait(8.0)
	var v: bool = room._target_ring.visible
	var item = room.tutorial_items[0]
	room.player.position = item.world_position + Vector2(0, 24)
	await frames(10)
	await key(KEY_SPACE)
	await wait(0.6)
	await shot("0064_picked")
	check("0064-pickup", v and au("ItemManager").carried_ids.size() == 1 and not room._target_ring.visible, "ring before=%s, after pickup visible=%s" % [v, room._target_ring.visible])
	var s = room.shelves[0]
	room.player.position = Vector2(s.bounds().get_center().x, s.bounds().end.y + 14)
	await wait(0.4)
	await key(KEY_E)
	await wait(0.6)
	room._show_target(item.data.item_id, false)
	var slot: Rect2
	for i in 20:
		var b = room.inventory.bag_slot(i)
		if b != null and b.item_id == item.instance_id:
			slot = b.get_global_rect()
	await frames(2)
	var c: Vector2 = room._target_ring.get_global_rect().get_center()
	await shot("0064_bag")
	check("0064-bag", room.locate(item.data.item_id)["where"] == "carried" and not room._target_ring.visible, "where=%s ring=%s slot=%s visible=%s" % [room.locate(item.data.item_id)["where"], c, slot, room._target_ring.visible])
	var id: int = item.instance_id
	var slot_i := 0
	while slot_i < 12 and not au("ItemManager").place_carried(id, s.state, slot_i).get("ok", item.state == ItemInstance.State.STORED):
		slot_i += 1
	room.refresh()
	await wait(0.4)
	var loc: Dictionary = room.locate(item.data.item_id)
	room._show_target(item.data.item_id, false)
	var vis: bool = room._target_ring.visible
	c = room._target_ring.get_global_rect().get_center()
	await shot("0064_shelf")
	check("0064-shelf", loc["where"] == "shelf" and vis and c.distance_to(loc["screen"]) < 2.0, "where=%s visible=%s ring=%s cell=%s" % [loc["where"], vis, c, loc["screen"]])
