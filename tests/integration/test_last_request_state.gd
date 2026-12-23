# 진엔딩 5-2 D: 비어 있지 않은 창고 상태가 마지막 요청 모드 전후 · 중간에 변하지 않는다 (실제 창고 씬).
# SaveData.capture 는 파일에 쓰지 않는 순수 스냅샷이다. 사용자 저장 · 메타는 건드리지 않는다.
extends TestBase


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _snap(room) -> Dictionary:
	return SaveData.capture(room.shelves, "village_clear", true, 0)


func test_populated_warehouse_is_unchanged_through_the_mode() -> void:
	var room = _room()
	await _frames(3)
	# 가방: 칼 1개
	var bag_item: ItemInstance = room.add_item(load("res://data/items/wooden_sword.tres"), room.player.position)
	ItemManager.try_pick_up(bag_item, bag_item.world_position)
	# 바닥: 포션 2개 (선반 · 전달 구역 밖)
	room.add_item(load("res://data/items/potion_hp.tres"), Vector2(300, 480))
	room.add_item(load("res://data/items/potion_hp.tres"), Vector2(360, 480))
	# 선반: 포션 1개 (바닥에서 들어 선반 0번 칸에 넣기)
	var shelf_item: ItemInstance = room.add_item(load("res://data/items/potion_hp.tres"), Vector2(200, 300))
	ItemManager.try_pick_up(shelf_item, shelf_item.world_position)
	ItemManager.place_carried(shelf_item.instance_id, room.shelves[0].state, 0)
	# 경제 · 런 상태 (비어 있지 않은 값)
	EconomyManager.run_sp = 7
	EconomyManager.run_id = 555
	EconomyManager.run_stats["probe_kills"] = 3
	await _frames(2)

	var before := _snap(room)
	var states_before := _states(room)
	expect(states_before.get("carried", 0) == 1, "bag holds one item before entry")
	expect(states_before.get("stored", 0) == 1, "shelf holds one item before entry")
	expect(states_before.get("incoming", 0) == 2, "floor holds two items before entry")
	expect(int(before.get("run_sp", -1)) == 7 and int(before.get("run_id", -1)) == 555, "run sp and run id captured")

	var lr = room.enter_last_request()
	await _frames(180)  # 약 3초 경과 (타이머 · 효과 정지 확인용)
	var during := _snap(room)
	expect(during == before, "state identical during the mode after 3 seconds")
	expect(_states(room) == states_before, "item states identical during the mode")

	room.exit_last_request()
	await _frames(5)
	var after := _snap(room)
	expect(after == before, "state identical after exit")
	expect(_states(room) == states_before, "item states identical after exit")
	expect(EconomyManager.run_id == 555 and EconomyManager.run_sp == 7, "economy values unchanged after exit")
	lr = null
	room.queue_free()
	EconomyManager.run_sp = 0
	EconomyManager.run_id = 0
	EconomyManager.run_stats.erase("probe_kills")


func _states(room) -> Dictionary:
	var out := {"carried": 0, "stored": 0, "incoming": 0}
	for id in ItemManager.items:
		var it: ItemInstance = ItemManager.items[id]
		match it.state:
			ItemInstance.State.CARRIED:
				out["carried"] += 1
			ItemInstance.State.STORED:
				out["stored"] += 1
			ItemInstance.State.INCOMING:
				out["incoming"] += 1
	return out
