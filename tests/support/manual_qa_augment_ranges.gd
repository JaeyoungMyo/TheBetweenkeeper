extends SceneTree

var room: Node
var e: Node
var i: Node
var d: Node
var origin: Vector2
var shelf: Node
const AXE := preload("res://data/items/axe.tres")

func _initialize() -> void:
	var profile := OS.get_environment("XDG_DATA_HOME")
	var user_path := ProjectSettings.globalize_path("user://")
	if not profile.begins_with("/tmp/manual019/") or not user_path.begins_with(profile + "/"):
		push_error("Use a fresh XDG_DATA_HOME directory under /tmp/manual019/ for QA.")
		quit(2)
		return
	call_deferred("_run")

func _fresh(card: String) -> void:
	if room != null:
		room.free()
	i.reset_run()
	d.reset_run()
	room = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(room)
	for v in room.views.values():
		v.free()
	room.views.clear()
	i.reset_run()
	i.bag_size = 20
	e.augments = {card: 1}
	shelf = room.shelves[0]
	origin = Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y)
	room.player.position = origin + Vector2(0, 60)

func _spawn(offset := 0.0) -> ItemInstance:
	return room.add_item(AXE, room.player.position + Vector2(0, offset))

func _drop(item: ItemInstance) -> bool:
	return room._inventory_drop("shelf:0", {"from": "bag", "ids": [item.instance_id]})["moved"] == 1

func _take(item: ItemInstance) -> bool:
	return room._inventory_drop("bag", {"from": "shelf:0", "ids": [item.instance_id]})["moved"] == 1

var failures := 0


func _write(card: String, pass_check: bool, note := "") -> void:
	failures += int(not pass_check)
	print("EFFECT ", card, " ", "PASS" if pass_check else "FAIL", " ", note)

func _run() -> void:
	e = root.get_node("EconomyManager")
	i = root.get_node("ItemManager")
	d = root.get_node("DungeonManager")
	for card in ["C03", "O01", "O04", "O05"]:
		_fresh(card)
		if card != "C03":
			i.floor_into(_spawn(), shelf.state, 0)
			i.floor_into(_spawn(), shelf.state, 0)
		var regular: ItemInstance = _spawn()
		if card == "O05":
			i.floor_into(regular, shelf.state, 0)
			room.player.position = origin + Vector2(0, 96)
			_write(card, _take(regular))
		else:
			i.try_pick_up(regular, regular.world_position)
			room.player.position = origin + Vector2(0, 72 if card == "O01" else 96)
			_write(card, _drop(regular))
	_fresh("A03")
	for n in 6:
		room._click_pick(_spawn())
	var armed: bool = e.v22_timers.has("A03")
	var target := _spawn(72)
	room._click_pick(target)
	_write("A03", armed and target.state == ItemInstance.State.CARRIED and e.v22_timers.get("A03", 0.0) == 3.0)
	_fresh("C04")
	room._click_pick(_spawn())
	target = _spawn(45)
	room._click_pick(target)
	_write("C04_MOUSE", target.state == ItemInstance.State.CARRIED, "same kind at 45px")
	target = _spawn(45)
	_write("C04_SPACE", room._pick_nearest(), "same kind at 45px")
	_fresh("D04")
	i.floor_into(_spawn(), shelf.state, 1)
	var bag: Array[ItemInstance] = []
	room.player.position = origin + Vector2(0, 32)
	for n in 6:
		var item := _spawn()
		i.try_pick_up(item, item.world_position)
		bag.append(item)
	room.v22_sort_bag()
	_write("D04", shelf.state.total_items() == 7 and i.carried_ids.is_empty(), "whole bag sorted into the matching shelf")
	_fresh("A07")
	i.floor_into(_spawn(), shelf.state, 1)
	e.v22_on_delivery_success()
	bag.clear()
	room.player.position = origin + Vector2(0, 32)
	for n in 8:
		var item := _spawn()
		i.try_pick_up(item, item.world_position)
		bag.append(item)
	_write("A07", _drop(bag[0]) and shelf.state.total_items() == 8 and not e.v22_a07_charge, "delivery hook and actual bonus store")
	room.free()
	quit(0 if failures == 0 else 1)
