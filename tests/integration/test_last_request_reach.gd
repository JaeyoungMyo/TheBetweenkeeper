# 진엔딩 5-2 E: 황금빛 배달구 (마지막 요청 포탈) 도달 가능성. 실제 이동 입력으로 걸어서 확인한다.
# 좌표를 강제로 배달구 안에 넣지 않는다. 막히면 막힌 것으로 보고한다 (테스트를 완화하지 않는다).
extends TestBase

const MAX_FRAMES := 1500


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


## 목표 (배달구 중심) 까지 이동 입력으로 걷는다. 도착 · 완료 · 시간 초과 중 하나에서 멈춘다
func _walk_to_pod(room) -> bool:
	var lr = room.last_request
	var target: Vector2 = lr.pod_rect().get_center()
	for i in MAX_FRAMES:
		if lr.is_completed():
			break
		var d: Vector2 = target - room.player.feet_position()
		Input.action_press("move_right", 1.0 if d.x > 6.0 else 0.0)
		Input.action_press("move_left", 1.0 if d.x < -6.0 else 0.0)
		Input.action_press("move_down", 1.0 if d.y > 6.0 else 0.0)
		Input.action_press("move_up", 1.0 if d.y < -6.0 else 0.0)
		await (Engine.get_main_loop() as SceneTree).process_frame
	for a in ["move_right", "move_left", "move_down", "move_up"]:
		Input.action_release(a)
	return lr.is_completed()


func _fill_bag(room) -> int:
	var n := 0
	for i in 40:
		if not ItemManager.has_room():
			break
		var it: ItemInstance = room.add_item(load("res://data/items/potion_hp.tres"), Vector2(120 + 20 * i, 560))
		if ItemManager.try_pick_up(it, it.world_position):
			n += 1
	return n


func _scatter_floor(room, count: int) -> void:
	for i in count:
		room.add_item(load("res://data/items/potion_hp.tres"), Vector2(470 + 30 * (i % 8), 420 + 40 * (i / 8)))


func test_minimum_warehouse_farthest_start_reaches_pod() -> void:
	var room = _room()
	await _frames(3)
	var lr = room.enter_last_request()
	room.player.position = WorldView.room().position + Vector2(40, 40) - (room.player.feet_position() - room.player.position)
	await _frames(2)
	expect(await _walk_to_pod(room), "minimum warehouse: farthest corner start reaches the pod by walking")
	room.exit_last_request()
	room.queue_free()


func test_maximum_shelves_and_full_bag_still_reach_pod() -> void:
	var room = _room()
	await _frames(3)
	for i in 3:
		room.add_shelf()
	var filled := _fill_bag(room)
	expect(filled > 0 and not ItemManager.has_room(), "bag is full before walking (%d items)" % filled)
	_scatter_floor(room, 16)
	var lr = room.enter_last_request()
	room.player.position = WorldView.room().position + Vector2(40, 40) - (room.player.feet_position() - room.player.position)
	await _frames(2)
	expect(room.shelves.size() >= 5, "maximum-ish shelves present (%d)" % room.shelves.size())
	expect(await _walk_to_pod(room), "max shelves + full bag + floor items: farthest start reaches the pod")
	room.exit_last_request()
	room.queue_free()


func test_dense_shelves_do_not_block_the_walk() -> void:
	var room = _room()
	await _frames(3)
	for i in 3:
		room.add_shelf()
	var stored := 0
	for sh in room.shelves:
		for slot in 18:
			if stored >= 30:
				break
			var it: ItemInstance = room.add_item(load("res://data/items/potion_hp.tres"), Vector2(200, 300))
			if not ItemManager.try_pick_up(it, it.world_position):
				break
			var r: Dictionary = ItemManager.place_carried(it.instance_id, sh.state, slot)
			if bool(r.get("ok", false)):
				stored += 1
			else:
				ItemManager.drop_carried_at(it.instance_id, Vector2(200, 300))
	expect(stored >= 6, "shelves got dense (stored %d)" % stored)
	var lr = room.enter_last_request()
	room.player.position = WorldView.room().position + Vector2(40, 40) - (room.player.feet_position() - room.player.position)
	await _frames(2)
	expect(await _walk_to_pod(room), "dense shelves: farthest start still reaches the pod")
	room.exit_last_request()
	room.queue_free()


func test_start_inside_pod_does_not_complete_until_reentry() -> void:
	var room = _room()
	await _frames(3)
	var center: Vector2 = WorldView.delivery_zone().get_center()
	room.player.position = center - (room.player.feet_position() - room.player.position)  # 모드 진입 전부터 배달구 안
	await _frames(2)
	var lr = room.enter_last_request()
	await _frames(20)
	expect(not lr.is_completed(), "standing inside at start does not complete")
	expect(not await _walk_to_pod(room), "already inside: no completion without leaving first")
	room.exit_last_request()
	room.queue_free()
