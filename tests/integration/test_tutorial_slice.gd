# 튜토리얼 (US-01, 5개): 아이템 위치 · 선반 거리, E 창으로 넣기와 꺼내기, 단계 안내 구성
extends TestBase

var tree: SceneTree


func test_tutorial_pieces() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	expect(room.tutorial_items.size() == 5, "tutorial has 5 items")
	var shelf_center: Vector2 = room.shelves[0].position
	for it in room.tutorial_items:
		expect(it.world_position.distance_to(shelf_center) < 260.0, "item placed near the shelf")
	var im = room.get_node("/root/ItemManager")
	var slots := [0, 0, 0, 1, 1]
	for i in room.tutorial_items.size():
		var it = room.tutorial_items[i]
		im.try_pick_up(it, it.world_position)
		expect(im.place_carried(it.instance_id, room.shelves[0].state, slots[i])["ok"], "store %s" % it.data.item_id)
	expect(room._all_stored(), "all five stored")
	# 꺼내기는 E 창 (선반 모드) 에서 선반 → 보자기로 끌어 놓는다
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await tree.process_frame
	room.open_inventory()
	var first: ItemInstance = room.tutorial_items[0]
	room.inventory.drop("bag", {"kind": "items", "from": "shelf:0", "ids": [first.instance_id]})
	expect(room.take_out_count == 1 and im.carried_ids.size() == 1, "dragged item taken out")
	room.inventory.drop("shelf:0", {"kind": "items", "from": "bag", "ids": [first.instance_id]})
	expect(room.take_out_count == 1 and room.tutorial_items.all(func(it): return it.state == ItemInstance.State.STORED), "dragging back stores it")
	expect(room._steps.size() >= 12, "step-by-step guide is built")
	room.free()


func test_tutorial_refills_missing_shelf_item() -> void:
	# 선반에 회복약이 없어도 긴급 퀘스트 단계에서 바닥의 회복약을 선반에 넣어 채운다 (새로 만들지 않는다)
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var im = room.get_node("/root/ItemManager")
	expect(not room._stored_kind("potion_hp"), "potion starts off the shelf")
	room._ensure_on_shelf("potion_hp")
	expect(room._stored_kind("potion_hp"), "missing potion is put on the shelf")
	var total := 0
	for id in im.items:
		if im.items[id].data.item_id == "potion_hp":
			total += 1
	expect(total == 1, "no duplicate potion created (total %d)" % total)
	room._ensure_on_shelf("potion_hp")
	expect(im.carried_ids.is_empty(), "already on shelf: nothing happens")
	room.free()


func test_tutorial_shelf_close_step_waits_for_close() -> void:
	# 손이 비면 선반이 자동으로 닫히는 단계: 열려 있으면 통과하지 않고, 닫혀 있어도 넣은 물건이 없으면 통과하지 않는다
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	room._guide_running = true
	room._steps = room._build_steps()
	var idx := -1
	for i in room._steps.size():
		if "손에 든 게 없으면" in room._steps[i]["text"]:
			idx = i
	expect(idx >= 0, "auto-close step exists")
	room._step = idx
	room._show_step()
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await tree.process_frame
	room.open_inventory()
	expect(not room._steps[idx]["check"].call(), "open shelf does not pass the auto-close step")
	room.close_inventory()
	expect(not room._steps[idx]["check"].call(), "closed shelf without a stored item does not pass")
	room.free()


func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


## 증강 상점이 열려 있으면 닫는다
func _resolve_levelups(room) -> void:
	var growth = room.get_node("GrowthUi")
	if growth._open:
		growth.close()
	await tree.process_frame


func test_tutorial_lesson_one_with_keys_then_finish_marks_done() -> void:
	# 1단계 (적재) 를 실제 키 입력 (Space · E) 과 창 끌어 놓기로 끝낸다. 튜토리얼 완료 표시는 설정 파일에 남는다
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var shelf = room.shelves[0]
	var front: Vector2 = shelf.position + Vector2(0, 60)
	for i in room.tutorial_items.size():
		var it = room.tutorial_items[i]
		room.player.position = it.world_position + Vector2(0, 8)
		await tree.process_frame
		await _key(KEY_SPACE)
		room.player.position = front
		await tree.process_frame
		if not room.room_panel_visible():
			await _key(KEY_E)
		room.inventory.drop("shelf:%d" % (0 if i < 4 else 1), {"kind": "items", "from": "bag", "ids": [it.instance_id]})
		await _key(KEY_E)  # 창 닫기 (E)
	expect(room._all_stored(), "all five stored by Space + E window")
	await tree.process_frame
	expect(room._step >= 6, "lesson 1 done, lesson 2 started (step %d)" % room._step)
	expect(not tree.paused, "no shop open during lesson 1")
	room._finish_tutorial()
	expect(SaveService.tutorial_done_saved(), "tutorial completion is saved")
	room.free()


func test_tutorial_quest_panel_shows_when_quest_starts() -> void:
	# 튜토리얼 중 긴급 퀘스트가 나오면 패널이 바로 보인다
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var it = room.tutorial_items[0]
	ItemManager.try_pick_up(it, it.world_position)
	ItemManager.place_carried(it.instance_id, room.shelves[0].state, 0)
	room._spawn_potion_quest()
	expect(room.tutorial_items[0].data.item_id == "potion_hp", "tutorial quest needs the potion")
	var ui = room.find_child("DungeonUi", true, false)
	ui._process(0.1)
	expect(ui._quest_box.visible, "quest panel visible during the tutorial")
	DungeonManager.quests.quest = null
	room.free()
