# BUG-OFFER-D2: 옛 저장 경로 (V2.2 표시 없음) 에서 모든 선반이 6칸이면 칸 증강을 제안하지 않는다. 6칸 미만이면 그대로 제안한다
extends TestBase

var tree: SceneTree


func _game_room():
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	DungeonManager.set_process(false)
	return room


func _only_slot_augment() -> void:
	EconomyManager.augments = {}
	for a: Dictionary in EconomyManager.augment_table:
		if a["id"] != "slot_add":
			EconomyManager.augments[a["id"]] = int(a["max"])


func _offer_ids() -> Array:
	var ids: Array = EconomyManager.offers.map(func(o): return str(o["id"]))
	ids.sort()
	return ids


func test_slot_augment_hidden_when_every_shelf_is_full_size() -> void:
	EconomyManager.reset_run()
	var room = _game_room()
	await tree.process_frame
	EconomyManager.v22_mode = false  # 방을 만든 뒤에 옛 저장 경로로 바꾼다
	_only_slot_augment()
	EconomyManager.run_sp = 200
	while room.grant_shelf():
		pass
	while room.add_slot_next():
		pass
	expect(not EconomyManager.v22_mode and room.shelves.all(func(s): return s.state.slot_count == 6), "precondition: old-save path, every shelf has six slots")
	expect(EconomyManager.slots_full, "the room reports that no slot can be added")
	EconomyManager.refresh_offers()
	expect(not ("slot_add" in _offer_ids()), "no slot offer once every shelf has six slots: %s" % str(_offer_ids()))
	room.free()
	tree.paused = false


func test_slot_augment_offered_while_a_shelf_has_room() -> void:
	EconomyManager.reset_run()
	var room = _game_room()
	await tree.process_frame
	EconomyManager.v22_mode = false  # 방을 만든 뒤에 옛 저장 경로로 바꾼다
	_only_slot_augment()
	EconomyManager.run_sp = 200
	expect(not EconomyManager.slots_full, "a fresh room can still take a slot")
	EconomyManager.refresh_offers()
	expect(_offer_ids() == ["slot_add"], "slot offer shown while a shelf is below six: %s" % str(_offer_ids()))
	room.free()
	tree.paused = false
