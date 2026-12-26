# INTEGRATED-QA-01-DEC-FIX-01: 대표 결정 DEC-01 · 04 · 05 승인 사양을 실제 장면에서 고정한다
extends TestBase

var tree: SceneTree


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func test_one_real_delivery_completes_the_sale_and_keeps_the_rest_of_the_list() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._ui._open_village()
	var village = room._ui.village
	var wanted: int = village.sell_list.size()
	for item: ItemInstance in ItemManager.items.values():
		if item.data.category == "무기" and item.state == ItemInstance.State.STORED:
			expect(StorageService.prepare_for_sale(item, room.shelf_of(item)), "weapon can be taken for sale")
			DungeonManager.put_in_delivery(item)
			break
	village.on_output_changed()
	expect(village.sold == 1 and not village.sell_list.is_empty(), "one item sold, the list still has items (%d of %d kinds left)" % [village.sell_list.size(), wanted])
	village.finish_now()
	expect(room._sell_ok, "the sale lesson is complete after one real sale")
	room.free()


func test_tutorial_sleep_ends_without_input() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._start_sleep()
	DungeonManager._process(room.TUT_REST_SEC + 1.0)
	for i in 10:
		room._ui._process(0.5)  # 마을 방문 전 2.5초 대기
	expect(DungeonManager.flow.state != DungeonFlow.State.SLEEP and room._ui._village_active, "the village opens after sleeping with no input")
	room.free()


func test_escape_pauses_an_urgent_request_and_resumes_from_the_same_time() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}], "time_limit": 30.0, "sp": 2})
	await _frames(10)
	var q: Quest = DungeonManager.quests.quest
	await _key(KEY_ESCAPE)
	expect(tree.paused, "ESC opens the menu during an urgent request")
	var held := q.remaining
	await _frames(60)
	expect(is_equal_approx(q.remaining, held) and not DungeonManager.flow.state == DungeonFlow.State.GAME_OVER, "time does not run while paused (%f -> %f)" % [held, q.remaining])
	await _key(KEY_ESCAPE)
	expect(not tree.paused, "ESC resumes")
	await _frames(30)
	expect(DungeonManager.quests.quest == q and q.remaining < held and held - q.remaining < 5.0 and q.time_limit == 30.0, "continues from the held time without reset or bonus (%f -> %f)" % [held, q.remaining])
	room.free()


func test_controls_tab_is_read_only() -> void:
	var panel := SettingsPanel.new()
	tree.root.add_child(panel)
	panel.show_panel()
	panel._select_tab(SettingsPanel.TAB_CONTROLS)
	await tree.process_frame
	var page: Control = panel._keyboard.get_parent()
	expect(page.find_children("*", "BaseButton", true, false).is_empty(), "no rebinding button on the controls tab")
	var before := str(panel._draft["keys"])
	for k in [KEY_P, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]:
		await _key(k)
	expect(str(panel._draft["keys"]) == before, "P and 1-6 do not change any binding")
	panel.free()
