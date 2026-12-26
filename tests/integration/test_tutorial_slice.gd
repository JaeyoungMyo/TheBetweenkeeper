# 튜토리얼 (US-01, 5개): 아이템 위치 · 선반 거리, E 창으로 넣기와 꺼내기, 단계 안내 구성
extends TestBase

var tree: SceneTree


func test_tutorial_pieces() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	expect(room.tutorial_items.is_empty(), "CH00: no item before the first intake")
	await tree.create_timer(0.9).timeout
	expect(room.tutorial_items.size() == 1, "tutorial first potion lands about 0.8s in (got %d)" % room.tutorial_items.size())
	room._spawn_rest_items()
	expect(room.tutorial_items.size() == 5, "tutorial has 5 items after the rest drop")
	var shelf_center: Vector2 = room.shelves[0].position
	for it in room.tutorial_items:
		var screen_d: float = it.world_position.distance_to(shelf_center) * WorldView.zoom()  # 화면 px 기준 (150% 260 논리 = 390 px)
		expect(screen_d < 260.0 * WorldView.REF_ZOOM, "item placed near the shelf (item %s shelf %s d=%.1f px)" % [it.world_position, shelf_center, screen_d])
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
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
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
	# E 로 창을 닫는 단계: 열려 있으면 통과하지 않고, 닫혀 있어도 넣은 물건이 없으면 통과하지 않는다
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	room._guide_running = true
	room._steps = room._build_steps()
	var idx := -1
	for i in room._steps.size():
		if "창을 닫아 보자냥" in room._steps[i]["text"]:
			idx = i
	expect(idx >= 0, "close-window step exists")
	room._step = idx
	room._show_step()
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await tree.process_frame
	room.open_inventory()
	expect(not room._steps[idx]["check"].call(), "open shelf does not pass the close step")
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
	room._spawn_rest_items()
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
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var it = room.tutorial_items[0]
	ItemManager.try_pick_up(it, it.world_position)
	ItemManager.place_carried(it.instance_id, room.shelves[0].state, 0)
	room._spawn_potion_quest()
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	expect(room.tutorial_items[0].data.item_id == "potion_hp", "tutorial quest needs the potion")
	var ui = room.find_child("DungeonUi", true, false)
	ui._process(0.1)
	expect(ui._quest_box.visible, "quest panel visible during the tutorial")
	room._hud_level = room.HUD_ORDER.find("request")
	for i in 4:
		await tree.process_frame
	expect(ui._quest_box.get_global_rect().encloses(ui._quest_text.get_global_rect()), "tutorial quest background covers the item row after repeated HUD refreshes")
	if ui._intro_move != null and ui._intro_move.is_valid():
		ui._intro_move.custom_step(1.0)  # UI-FEEDBACK-02: 요청 등장 연출을 끝낸 뒤 고정 위치를 비교한다
		await tree.process_frame
	var request_rect: Rect2 = ui._quest_box.get_global_rect()
	ui._open_village()
	ui._intro_move.custom_step(1.0)  # UI-FEEDBACK-02: 등장 연출을 끝낸 뒤 고정 위치를 비교한다
	for i in 4:
		await tree.process_frame
	var sale_rect: Rect2 = ui._quest_box.get_global_rect()
	expect(ui._village_end_btn.is_visible_in_tree() and sale_rect.encloses(ui._village_end_btn.get_global_rect()), "sale panel covers the time skip button")
	expect(sale_rect.position.is_equal_approx(request_rect.position) and sale_rect.size.x == request_rect.size.x, "sale and request use the same HUD position and width")
	expect(sale_rect.position == ui._sleep_panel.position and sale_rect.size.x == ui._sleep_panel.custom_minimum_size.x, "sale matches the rest panel")
	DungeonManager.quests.quest = null
	room.free()


func test_tutorial_texts_use_new_controls() -> void:
	# 튜토리얼 문구는 새 조작 (WASD · Space · E · 끌어 놓기 · 클릭 · 포탈) 만 말한다 (TUT-10)
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var all := "\n".join(room._build_steps().map(func(st: Dictionary) -> String: return str(st["text"]) + "\n" + str(st.get("text_bottom", "")) + "\n" + str(st.get("h3", "")) + "\n" + str(st.get("h6", "")) + "\n" + str(st.get("h9", "")) + "\n" + str(st.get("text_open", ""))))  # 하단 문구 · 3/6/9초 힌트 (R03) 도 포함
	for old in ["[b]X[/b]", "[b]Z[/b]", "방향키", "숫자 키", "[b]1[/b] 을", "[b]Space[/b] 로 꺼낼", "✔"]:
		expect(not (old in all), "old control text gone: %s" % old)
	for new in ["WASD", "[b]Space[/b]", "끌어", "클릭", "포탈", "오른쪽 위"]:
		expect(new in all, "new control text present: %s" % new)
	room.free()


func test_tutorial_quest_steps_with_the_window() -> void:
	# 2단계 (긴급 퀘스트): 선반에서 회복약을 끌어 꺼내고 포탈로 끌어 전달한다 (드랍 단계는 없앴다)
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui._running = false
	room._guide_running = true
	room._steps = room._build_steps()
	var quest_step := -1
	for i in room._steps.size():
		if "긴급 요청" in room._steps[i]["text"] and quest_step < 0:
			quest_step = i
	expect(quest_step >= 0, "quest step exists")
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	room._step = quest_step
	room._show_step()
	# 회복약을 선반에서 끌어 꺼내고 포탈로 끌어 넣는다
	var potion: ItemInstance = room.tutorial_items[0]
	expect(room._stored_kind("potion_hp") or potion.instance_id in ItemManager.carried_ids, "potion on the shelf for the quest")
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await tree.process_frame
	room.open_inventory()
	if potion.state == ItemInstance.State.STORED:
		room.inventory.drop("bag", {"kind": "items", "from": "shelf:%d" % potion.slot_index, "ids": [potion.instance_id]})
	expect(potion.instance_id in ItemManager.carried_ids, "potion dragged to the bag")
	room.close_inventory()
	room.player.position = WorldView.delivery_zone().get_center()
	await tree.process_frame
	room.open_inventory()
	expect(room.inventory.mode == InventoryMode.Mode.ZONE, "zone window on the portal")
	room.inventory.drop("zone", {"kind": "items", "from": "bag", "ids": [potion.instance_id]})
	expect(room._quest_done(), "quest done by dragging into the portal")
	room.free()


func test_tutorial_has_only_core_lessons() -> void:
	# 튜토리얼은 적재 · 여러 개 꺼내기 · 긴급 퀘스트 · 수면 · 마을 판매 · 완료 (13단계, 꺼낸 것 다시 넣기 단계 없음). 드랍 · 증강 · 쓰러짐 · 바닥 게임오버 · 메뉴 · 던전 흐름 설명은 모험하면서 알아간다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var steps: Array = room._build_steps()
	expect(steps.size() == 15, "15 steps after removing the normal bread request and extra-bread step (got %d)" % steps.size())
	expect(steps.size() == room.TUT_GOAL_TEXTS.size(), "every step has a goal text")
	var goal_ok := true
	for gi in steps.size():
		goal_ok = goal_ok and String(steps[gi].get("goal", "")) == room.TUT_GOAL_TEXTS[gi]
	expect(goal_ok, "each base step carries its goal text by position")
	var all := ""
	for st in steps:
		all += String(st["text"]) + "\n" + String(st.get("text_bottom", "")) + "\n" + String(st.get("h3", "")) + "\n" + String(st.get("h6", "")) + "\n" + String(st.get("h9", "")) + "\n"  # 하단 문구 · 힌트 (R03) 도 포함
	expect(not ("다시 선반 칸으로 끌어 넣어 보자냥" in all), "no put-back step after taking out several")
	for gone in ["아이템 드랍", "증강 제안", "쓰러짐", "바닥 게임오버", "[b]메뉴[/b]", "던전 흐름"]:
		expect(not (gone in all), "lesson removed: %s" % gone)
	for kept in ["Space", "클릭", "긴급 요청", "잠들었다", "판매 목록", "정식 관리인", "월급은 없다"]:
		expect(kept in all, "lesson kept: %s" % kept)
	room.free()


func test_last_step_finishes_tutorial_without_button() -> void:
	# 마지막 장 (월급 문구) 은 시작 버튼 없이 잠깐 보인 뒤 바로 튜토리얼을 끝내고 완료를 저장한다
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	room._guide_running = true
	room._steps = room._build_steps()
	room._step = room._steps.size() - 1
	room._show_step()
	expect(not room._guide_button.visible, "last step has no 시작 button")
	expect(not room.completed, "not finished before the line has been shown")
	room._finish_tutorial()
	expect(room.completed and SaveService.tutorial_done_saved(), "last step finishes and saves the tutorial")
	room.free()
	SaveService.delete_save()

## ---- COVERAGE-IMPROVE-19: 실제 마을 판매가 끝난 뒤 임명 → 작별 → 완료 ----

func test_cov19_after_the_visit_ends_the_tutorial_completes_without_a_new_visit() -> void:
	var settings := SaveService.settings_path
	SaveService.settings_path = "user://settings_cov19.cfg"
	for way in ["all sold", "time out"]:
		SaveService.clear_tutorial_done()
		var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
		room.auto_return = false
		tree.root.add_child(room)
		await tree.process_frame
		await tree.process_frame
		var ui = room.find_child("DungeonUi", true, false)
		var sleep_step := -1
		for i in room._steps.size():
			if "잠들었다" in str(room._steps[i]["text"]) and sleep_step < 0:
				sleep_step = i
		room._spawn_rest_items()
		room._step = sleep_step
		room._show_step()
		var speed := Engine.time_scale
		Engine.time_scale = 10.0
		DungeonManager.flow.sleep_left = 0.2
		var deadline := Time.get_ticks_msec() + 20000
		while room._step == sleep_step and Time.get_ticks_msec() < deadline:
			await tree.process_frame
		Engine.time_scale = speed
		expect(room._step == sleep_step + 1 and ui._village_active and ui.village.state == VillageFlow.State.SELL, "%s: the merchant arrives (step %d)" % [way, room._step])

		var sold := 0
		for item: ItemInstance in ItemManager.items.values():
			if ui.village.state != VillageFlow.State.SELL or (way == "time out" and sold == 1):
				break
			if item.state != ItemInstance.State.INCOMING or not ui.village.sell_list.has(VillageRules.sell_key(ui.village.config, item)):
				continue
			room.player.position = item.world_position
			room._click_pick(item)
			room.player.position = WorldView.delivery_zone().get_center()
			ui.deliver_ids([item.instance_id])
			if item.state == ItemInstance.State.SOLD:
				sold += 1
		if way == "time out":
			expect(sold == 1 and ui.village.state == VillageFlow.State.SELL and room._step == sleep_step + 1, "%s: the step waits while the visit is open" % way)
			ui.village.time_left = 0.05
		else:
			expect(sold == 3, "%s: the whole list is sold (%d)" % [way, sold])
		var limit := Time.get_ticks_msec() + 10000
		while room._step == sleep_step + 1 and Time.get_ticks_msec() < limit:
			await tree.process_frame
		expect(room._step == sleep_step + 2 and ui.village.state != VillageFlow.State.SELL, "%s: then the appointment (step %d)" % [way, room._step])
		for i in 2:
			room._guide_button.pressed.emit()
			await tree.process_frame
		await tree.create_timer(2.0).timeout
		expect(room.completed and SaveService.tutorial_done_saved(), "%s: the tutorial completes and is recorded" % way)
		expect(ui._village_pending == 0.0 and ui.village.state != VillageFlow.State.SELL, "%s: no new visit is opened" % way)
		room.free()
		DungeonManager.reset_run()
		ItemManager.reset_run()
		EconomyManager.reset_run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings_cov19.cfg"))
	SaveService.settings_path = settings


# IMPROVE-22: 긴급 요청 단계의 회복약이 선반에 없으면 다시 채운다 (없으면 새로, 바닥에 있으면 그것을)
func test_imp22_the_missing_potion_is_put_back_on_a_shelf() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var potions := func() -> Array: return ItemManager.items.values().filter(func(it: ItemInstance) -> bool: return it.data.item_id == "potion_hp" and it.state != ItemInstance.State.SOLD)
	for it: ItemInstance in potions.call():
		if room.views.has(it.instance_id):
			room.views[it.instance_id].free()
			room.views.erase(it.instance_id)
		ItemManager.items.erase(it.instance_id)
		ItemManager.carried_ids.erase(it.instance_id)
	expect(potions.call().is_empty() or potions.call().all(func(it: ItemInstance) -> bool: return it.state != ItemInstance.State.STORED), "precondition: no potion on a shelf")
	ItemManager.action_source = "direct"
	room._ensure_on_shelf("potion_hp")
	var made: Array = potions.call()
	expect(made.size() == 1 and room._stored_kind("potion_hp") and ItemManager.action_source == "direct", "one potion is made and shelved, not counted as the player's action")
	room._ensure_on_shelf("potion_hp")
	expect(potions.call().size() == 1, "a shelved potion is not added twice")
	var potion: ItemInstance = made[0]
	var shelf: StorageFacility = null
	for s in room.shelves:
		if s.state.facility_id == potion.facility_id:
			shelf = s
	expect(shelf != null and ItemManager.take_out(potion, shelf.state), "precondition: taken out")
	expect(ItemManager.drop_carried_at(potion.instance_id, room.player.feet_position()), "precondition: left on the floor")
	room._ensure_on_shelf("potion_hp")
	expect(potions.call().size() == 1 and potion.state == ItemInstance.State.STORED, "the one on the floor is used")
	room.free()
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
