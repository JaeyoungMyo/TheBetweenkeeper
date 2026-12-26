# 환생 스킬 (액티브): 대시 쿨타임, 같은 아이템 찾기 강조, 환생 확인 (첫 번째 누름은 판을 끝내지 않는다)
extends TestBase

var tree: SceneTree


func _room():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_test.cfg"
	m.reset_all()
	m.bank(20, randi() + 1)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_dash_needs_skill_and_has_cooldown() -> void:
	var room = _room()
	await tree.process_frame
	expect(not room.player.try_dash(), "no dash before buying the skill")
	MetaService.levels["sp_gain"] = 1  # 획득 SP 증가 (트리 루트) 를 먼저 찍은 상태
	for id in ["sp_gain", "speed"]:
		MetaService.levels[id] = 1  # 선행 체인 (트리 루트부터)
	MetaService.upgrade("dash")
	expect(room.player.try_dash(), "dash works after buying")
	expect(not room.player.try_dash(), "second dash is blocked during cooldown")
	expect(room.player.dash_wait() > 0.0, "cooldown is running (%.2f)" % room.player.dash_wait())
	room.free()
	MetaService.reset_all()


func test_find_same_highlights_floor_items_of_carried_kind() -> void:
	var room = _room()
	await tree.process_frame
	MetaService.upgrade("dash")
	MetaService.upgrade("find_same")
	var im = tree.root.get_node("ItemManager")
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	var twin = room.add_item(load("res://data/items/%s.tres" % held.data.item_id), Vector2(560, 420))
	room.find_same()
	expect(room._find_views.size() == 1, "one matching item on the floor is highlighted (got %d)" % room._find_views.size())
	expect(room._find_views[0].item == twin, "the highlighted item is the matching one")
	expect(room._find_views[0].find_outline, "green outline applied")
	expect(room._find_views[0].modulate == Color.WHITE, "item color is not tinted")
	room._clear_find_highlight()
	expect(twin != null and room._find_views.is_empty(), "highlight clears")
	room.free()
	MetaService.reset_all()


func test_rebirth_needs_two_presses_and_does_not_end_run_on_first() -> void:
	var room = _room()
	await tree.process_frame
	var pause = room.get_node("PauseMenu")
	pause._on_rebirth_pressed()
	expect(MetaService.rebirths == 0, "first press does not rebirth")
	# 던전 1 에서는 환생할 수 없다 (던전 2 에 도달한 뒤부터)
	expect(not pause._rebirth_armed and not pause.rebirth_allowed(), "rebirth is locked before dungeon 2")
	room.free()
	MetaService.reset_all()


func test_skill_panel_focuses_a_usable_button_and_closes_with_signal() -> void:
	# B6: 쓸 수 있는 스킬이 없으면 뒤로에 포커스, 닫으면 closed 신호
	var m = _room()
	MetaService.reset_all()
	var panel = SkillPanel.new()
	tree.root.add_child(panel)
	await tree.process_frame
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	expect(panel._back.has_focus(), "no usable skill: focus goes to back")
	var closed := [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	panel._close()
	expect(closed[0] and not panel.visible, "closing emits closed and hides the panel")
	panel.free()
	m.free()


func test_active_skill_bar_bottom_right_with_keys_and_cooldown() -> void:
	# 액티브 스킬 칸: 배운 스킬만 오른쪽 아래에 보이고, 단축키 · 쿨타임을 보여 준다
	var room = _room()
	await tree.process_frame
	var bar: ActiveSkillBar = room.skill_bar
	bar.refresh()
	expect(not bar.slot_of("dash").visible and not bar.slot_of("find_same").visible, "no slot before learning")
	for id in ["sp_gain", "speed"]:
		MetaService.levels[id] = 1
	MetaService.levels["dash"] = 1
	MetaService.levels["find_same"] = 1
	bar.refresh()
	var d: ActiveSkillSlot = bar.slot_of("dash")
	var f: ActiveSkillSlot = bar.slot_of("find_same")
	expect(d.visible and f.visible, "both learned skills shown")
	var fr := f.get_global_rect()
	expect(fr.end.x <= 1280.0 and fr.end.x > 1200.0 and fr.end.y <= 536.0 and fr.position.y > 440.0, "slots sit inside the storage map bottom right (P03, above the hero strip): %s" % fr)
	expect(d.get_global_rect().end.y <= fr.position.y and is_equal_approx(d.get_global_rect().position.x, fr.position.x), "dash one row above the rightmost slot (only one magic learned here): %s / %s" % [d.get_global_rect(), fr])
	expect(d.key_text() == "Shift" and f.key_text() == "1", "key labels: %s / %s" % [d.key_text(), f.key_text()])
	expect(f.ready_to_use(), "ready before use")
	room._intake_first_item()  # P22: 빈손 발동은 금지되므로 아이템을 든 상태에서 쓴다
	var _im = room.get_tree().root.get_node("ItemManager")
	_im.try_pick_up(room.tutorial_items[0], room.tutorial_items[0].world_position)
	room.use_active_skill("find_same")
	bar.refresh()
	expect(not f.ready_to_use() and f.left > 0.0, "cooldown shown after use (%.1f)" % f.left)
	room.free()
	MetaService.reset_all()


func test_click_on_skill_slot_uses_skill_and_passes_keyboard_only() -> void:
	# 스킬 칸을 마우스로 누르면 그 스킬을 쓴다
	var room = _room()
	await tree.process_frame
	for id in ["sp_gain", "speed", "dash", "find_same"]:
		MetaService.levels[id] = 1
	var bar: ActiveSkillBar = room.skill_bar
	bar.refresh()
	var f: ActiveSkillSlot = bar.slot_of("find_same")
	room._intake_first_item()  # P22: 빈손 발동은 금지되므로 아이템을 든 상태에서 쓴다
	var _im = room.get_tree().root.get_node("ItemManager")
	_im.try_pick_up(room.tutorial_items[0], room.tutorial_items[0].world_position)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	f._gui_input(ev)
	expect(room._find_cd > 0.0, "clicking find_same slot uses the skill (cooldown %.1f)" % room._find_cd)
	var dash: ActiveSkillSlot = bar.slot_of("dash")
	dash._gui_input(ev)
	expect(room.player.dash_wait() > 0.0, "clicking dash slot dashes (cooldown %.1f)" % room.player.dash_wait())
	room.free()
	MetaService.reset_all()


func test_auto_pick_levels_cooldown_and_count() -> void:
	# 자동 줍기: 처음 30초 1개, 쿨타임 스킬 레벨마다 -5초 (4번, 10초), 개수 스킬 레벨마다 +2 (3번, 3 · 5 · 7개)
	var room = _room()
	await tree.process_frame
	expect(not MetaService.has_auto_pick(), "locked before learning")
	MetaService.levels["auto_pick"] = 1
	expect(MetaService.has_auto_pick() and is_equal_approx(MetaService.auto_pick_cooldown(), 30.0) and MetaService.auto_pick_count() == 2, "level 1: 30s / 2 items (DOC-08)")
	var cds := []
	var counts := []
	for lv in range(1, 4):
		MetaService.levels["auto_pick"] = lv
		cds.append(MetaService.auto_pick_cooldown())
		counts.append(MetaService.auto_pick_count())
	expect(cds == [30.0, 20.0, 10.0], "cooldown 30 20 10 (표 값, got %s)" % [cds])
	expect(counts == [2, 3, 4], "count 2 3 4 (표 값, got %s)" % [counts])
	expect(MetaService.SKILLS.filter(func(s): return s["id"] == "auto_pick")[0]["costs"].size() == 3, "auto pick has 3 levels")
	expect(MetaService.SKILLS.filter(func(s): return s["id"] == "auto_pick_cd").is_empty() and MetaService.SKILLS.filter(func(s): return s["id"] == "auto_pick_count").is_empty(), "standalone auto pick count/cooldown removed (DOC-08)")
	room.free()
	MetaService.reset_all()


func test_auto_pick_takes_nearest_floor_items_from_anywhere() -> void:
	var room = _room()
	await tree.process_frame
	MetaService.levels["auto_pick"] = 1
	var im = tree.root.get_node("ItemManager")
	room.player.position = Vector2(200, 300)
	# 멀리 있는 아이템 4개 + 주문서 1개 (주문서는 줍지 않는다)
	var far: Array = []
	for i in 4:
		far.append(room.add_item(load("res://data/items/wooden_sword.tres"), Vector2(400 + i * 150, 560)))
	var scroll = room.add_item(load("res://data/items/scroll.tres"), Vector2(220, 300))
	for it in room.tutorial_items:
		if it.state == ItemInstance.State.INCOMING:
			it.state = ItemInstance.State.SOLD  # 튜토리얼 기본 아이템은 이 검사에서 뺀다
	room.use_active_skill("auto_pick")
	expect(im.carried_ids.size() == 2, "picked 2 items (got %d)" % im.carried_ids.size())
	expect(im.carried_ids.has(far[0].instance_id) and im.carried_ids.has(far[1].instance_id) and not im.carried_ids.has(far[2].instance_id), "nearest two, regardless of pickup range")
	expect(scroll.state == ItemInstance.State.INCOMING, "scroll left on the floor")
	expect(room._auto_cd > 29.0, "cooldown started (%.1f)" % room._auto_cd)
	var before: int = im.carried_ids.size()
	room.use_active_skill("auto_pick")
	expect(im.carried_ids.size() == before, "blocked during cooldown")
	room.free()
	MetaService.reset_all()


func test_auto_pick_respects_bag_room_and_no_cooldown_when_nothing_picked() -> void:
	var room = _room()
	await tree.process_frame
	MetaService.levels["auto_pick"] = 1
	MetaService.levels["auto_pick"] = 3  # 4개 (표 값)
	var im = tree.root.get_node("ItemManager")
	for it in room.tutorial_items:
		it.state = ItemInstance.State.SOLD
	room.use_active_skill("auto_pick")
	expect(room._auto_cd == 0.0, "nothing on the floor: no cooldown spent")
	im.bag_size = 2
	for i in 5:
		room.add_item(load("res://data/items/traveler_bread.tres"), Vector2(300 + i * 40, 500))
	room.use_active_skill("auto_pick")
	expect(im.carried_ids.size() == im.capacity(), "stops when the bag is full (%d / %d)" % [im.carried_ids.size(), im.capacity()])
	room.free()
	MetaService.reset_all()


func test_auto_pick_slot_and_tree() -> void:
	# 오른쪽 아래 스킬 칸에 세 번째로 보이고 (키 2), 스킬 트리는 줍기 범위 아래에 붙는다
	var room = _room()
	await tree.process_frame
	for id in ["sp_gain", "speed", "dash", "find_same", "auto_pick"]:
		MetaService.levels[id] = 1
	var bar: ActiveSkillBar = room.skill_bar
	bar.refresh()
	var a: ActiveSkillSlot = bar.slot_of("auto_pick")
	expect(a.visible and a.key_text() == "2", "auto pick slot with key 2 (%s)" % a.key_text())
	expect(a.get_global_rect().end.x > bar.slot_of("find_same").get_global_rect().end.x, "rightmost slot")
	var s: Dictionary = MetaService.SKILLS.filter(func(x): return x["id"] == "auto_pick")[0]
	expect(s["requires"] == "sp_gain" and s["kind"] == "active", "auto pick hangs under the root (sp_gain)")
	room.free()
	MetaService.reset_all()


func _sort_room():
	var room = _room()
	await tree.process_frame
	for it in room.tutorial_items:
		it.state = ItemInstance.State.SOLD  # 튜토리얼 기본 아이템은 이 검사에서 뺀다
	return room


func _clear_shelves(room) -> void:
	for shelf in room.shelves:
		for slot in shelf.state.slot_count:
			shelf.state.slot_items[slot].clear()


func _carry(room, path: String):
	var it = room.add_item(load(path), room.player.position)
	expect(ItemManager.try_pick_up(it, it.world_position), "picked %s" % path)
	return it


func test_auto_sort_same_kind_then_empty_slot() -> void:
	# 자동 정리 (v2): 같은 종류가 있는 칸에만 넣는다. 빈 칸 배정은 없다 (새 빈칸은 수동)
	var room = await _sort_room()
	expect(not MetaService.has_auto_sort(), "locked before learning")
	MetaService.levels["auto_sort"] = 1
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	for slot in st.slot_count:
		st.slot_items[slot].clear()
	# 칸 1 에 검 하나를 미리 둔다
	var stored_sword = _carry(room, "res://data/items/wooden_sword.tres")
	im.place_carried(stored_sword.instance_id, st, 1)
	var sword = _carry(room, "res://data/items/wooden_sword.tres")
	var bread = _carry(room, "res://data/items/traveler_bread.tres")
	room.use_active_skill("auto_sort")
	expect(im.carried_ids.size() == 0, "sword and bread both moved (R01: bread goes to an empty slot) (%d left)" % im.carried_ids.size())
	expect(st.slot_items[1].has(sword.instance_id), "sword joined the sword slot")
	expect(st.slot_items[0].has(bread.instance_id), "bread went to the first empty slot (priority 4)")
	expect(room._sort_cd > 29.0, "cooldown 30s started (%.1f)" % room._sort_cd)
	var again = _carry(room, "res://data/items/traveler_bread.tres")
	room.use_active_skill("auto_sort")
	expect(im.carried_ids.has(again.instance_id), "blocked during cooldown")
	room.free()
	MetaService.reset_all()


func test_auto_sort_same_category_slot_when_kind_differs() -> void:
	# 자동 정리 (P18): 같은 종류 칸이 없으면 같은 상위 카테고리 (무기) 칸에 넣는다. 재료는 무기 칸에 섞이지 않는다
	var room = await _sort_room()
	MetaService.levels["auto_sort"] = 1
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	for slot in st.slot_count:
		st.slot_items[slot].clear()
	var stored_dagger = _carry(room, "res://data/items/iron_sword.tres")
	im.place_carried(stored_dagger.instance_id, st, 1)
	var sword = _carry(room, "res://data/items/wooden_sword.tres")
	var bread = _carry(room, "res://data/items/traveler_bread.tres")
	var before: int = im.carried_ids.size()
	room.use_active_skill("auto_sort")
	expect(st.slot_items[1].has(sword.instance_id), "sword (무기) joined the dagger (무기) slot")
	expect(st.slot_items[0].has(bread.instance_id), "bread (음식) goes to the first empty slot (R01 priority 4)")
	expect(im.carried_ids.size() == before - 2, "sword and bread moved (%d -> %d)" % [before, im.carried_ids.size()])
	expect(st.slot_items[1].size() == 2 and st.slot_items[1].has(stored_dagger.instance_id), "uid of the stored dagger kept")
	room.free()
	MetaService.reset_all()


func test_auto_sort_same_kind_beats_same_category() -> void:
	# 같은 종류 칸이 뒤에 있어도 같은 카테고리 칸보다 먼저 고른다
	var room = await _sort_room()
	MetaService.levels["auto_sort"] = 1
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	for slot in st.slot_count:
		st.slot_items[slot].clear()
	var d = _carry(room, "res://data/items/iron_sword.tres")
	im.place_carried(d.instance_id, st, 0)
	var sw = _carry(room, "res://data/items/wooden_sword.tres")
	im.place_carried(sw.instance_id, st, 2)
	var sword2 = _carry(room, "res://data/items/wooden_sword.tres")
	room.use_active_skill("auto_sort")
	expect(st.slot_items[2].has(sword2.instance_id), "second sword went to the sword slot, not the dagger slot")
	expect(not st.slot_items[0].has(sword2.instance_id), "dagger slot untouched by same-kind pick")
	room.free()
	MetaService.reset_all()


func test_auto_sort_items_without_category_match_go_to_empty_slots() -> void:
	# R01: 같은 카테고리 칸이 없어도 빈칸 (빈 선반 포함) 에 넣는다. 칸이 모자라면 보자기에 남는다
	var room = await _sort_room()
	MetaService.levels["auto_sort"] = 1
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	for slot in st.slot_count:
		st.slot_items[slot].clear()
	var bread = _carry(room, "res://data/items/traveler_bread.tres")
	var potion = _carry(room, "res://data/items/potion_hp.tres")
	var n: int = im.carried_ids.size()
	var moved: int = room.auto_sort()
	expect(moved == 2 and im.carried_ids.size() == n - 2, "both moved into empty slots (moved %d)" % moved)
	expect(st.slot_items[0].has(bread.instance_id) and st.slot_items[1].has(potion.instance_id), "first two empty slots in order")
	room.free()
	MetaService.reset_all()


func test_auto_sort_adjacent_empty_slot_before_other_empty_slots() -> void:
	# R01 3순위: 같은 카테고리 칸 (4번, 가운데 오른쪽) 과 상하좌우로 맞닿은 빈칸 (1번) 이 앞 빈칸 (0번) 보다 먼저다
	var room = await _sort_room()
	MetaService.levels["auto_sort"] = 1
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	while st.slot_count < 6:
		st.add_slot()
	for slot in st.slot_count:
		st.slot_items[slot].clear()
	for i in st.slot_limit:
		var d = _carry(room, "res://data/items/iron_sword.tres")
		im.place_carried(d.instance_id, st, 4)
	var sword = _carry(room, "res://data/items/wooden_sword.tres")
	var before_ids := _all_ids(im, room.shelves)
	room.use_active_skill("auto_sort")
	expect(st.slot_items[1].has(sword.instance_id), "sword (무기) went to the empty slot adjacent to the weapon slot (1), not slot 0")
	expect(st.slot_items[4].size() == st.slot_limit and not st.slot_items[4].has(sword.instance_id), "full slot untouched")
	expect(_all_ids(im, room.shelves) == before_ids, "UID set preserved after sort")
	for slot in st.slot_count:
		expect(st.slot_items[slot].size() <= st.slot_limit, "slot %d within limit" % slot)
	room.free()
	MetaService.reset_all()


func test_a07_leaves_floor_items_without_a_same_kind_shelf() -> void:
	# A07 아공간 공명은 같은 종류가 있는 선반에만 보관한다: 빈 선반에는 넣지 않는다 (마법 3 자동 정리는 빈칸도 쓴다)
	var room = await _sort_room()
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	_clear_shelves(room)
	var bread = room.add_item(load("res://data/items/traveler_bread.tres"), room.player.position)
	room._v22_a07_resonate()
	expect(st.total_items() == 0 and bread.state == ItemInstance.State.INCOMING, "A07: bread stays on the floor when every shelf is empty")
	expect(not im._sort_target([st], bread.data).is_empty(), "magic 3 path: empty slot for bread")
	var twin = _carry(room, "res://data/items/traveler_bread.tres")
	im.place_carried(twin.instance_id, st, 0)
	room._v22_a07_resonate()
	expect(st.total_items() == 2 and bread.state == ItemInstance.State.STORED, "A07: bread goes to the shelf that holds bread")
	room.free()
	MetaService.reset_all()


func test_a07_rejects_same_category_different_kind() -> void:
	# P18-QA-01: A07 은 같은 종류만. 같은 카테고리 (무기) 의 다른 종류만 있는 선반에는 넣지 않는다
	var room = await _sort_room()
	var im = tree.root.get_node("ItemManager")
	var st: FacilityState = room.shelves[0].state
	_clear_shelves(room)
	var d = _carry(room, "res://data/items/iron_sword.tres")
	im.place_carried(d.instance_id, st, 0)
	var sword = room.add_item(load("res://data/items/wooden_sword.tres"), room.player.position)
	room._v22_a07_resonate()
	expect(st.total_items() == 1 and sword.state == ItemInstance.State.INCOMING, "A07: sword is not sent to a dagger (same category) shelf")
	expect(im._sort_target([st], sword.data) == [st, 0], "magic 3 path: sword goes to the dagger slot")
	room.free()
	MetaService.reset_all()


func _all_ids(im, shelves) -> Array:
	var ids: Array = im.carried_ids.duplicate()
	for s in shelves:
		for slot in s.state.slot_count:
			ids.append_array(s.state.slot_items[slot])
	ids.sort()
	return ids


func test_auto_sort_keeps_quest_items_and_no_cooldown_when_nothing_moved() -> void:
	var room = await _sort_room()
	MetaService.levels["auto_sort"] = 1
	var im = tree.root.get_node("ItemManager")
	room.use_active_skill("auto_sort")
	expect(room._sort_cd == 0.0, "empty bag: no cooldown spent")
	var sword = _carry(room, "res://data/items/wooden_sword.tres")
	var bread = _carry(room, "res://data/items/traveler_bread.tres")
	room.keep_for_quest = func(it: ItemInstance) -> bool: return it.data.item_id == sword.data.item_id
	room.use_active_skill("auto_sort")
	expect(im.carried_ids.has(sword.instance_id), "quest item stays in the bag")
	room._sort_cd = 0.0
	room.keep_for_quest = Callable()
	# 같은 종류 칸 · 빈 칸이 하나도 없으면 넣지 않고 쿨타임도 쓰지 않는다
	for s in room.shelves:
		for slot in s.state.slot_count:
			if s.state.slot_items[slot].is_empty():
				s.state.slot_items[slot].append(-1)
	room.use_active_skill("auto_sort")
	expect(im.carried_ids.has(sword.instance_id) and room._sort_cd == 0.0, "no room: item stays, no cooldown")
	room.free()
	MetaService.reset_all()


func test_auto_sort_levels_slot_key_and_tree() -> void:
	var room = await _sort_room()
	MetaService.levels["auto_sort"] = 1
	var cds := []
	for lv in range(1, 4):
		MetaService.levels["auto_sort"] = lv
		cds.append(MetaService.auto_sort_cooldown())
	expect(cds == [30.0, 20.0, 10.0], "cooldown 30 20 10 (표 값, got %s)" % [cds])
	MetaService.levels["auto_sort"] = 1
	for id in ["sp_gain", "speed", "dash", "find_same", "auto_pick"]:
		MetaService.levels[id] = 1
	var bar: ActiveSkillBar = room.skill_bar
	bar.refresh()
	var a: ActiveSkillSlot = bar.slot_of("auto_sort")
	expect(a.visible and a.key_text() == "3", "auto sort slot with key 3 (%s)" % a.key_text())
	expect(a.get_global_rect().end.x > bar.slot_of("auto_pick").get_global_rect().end.x, "fourth, rightmost slot")
	var s: Dictionary = MetaService.SKILLS.filter(func(x): return x["id"] == "auto_sort")[0]
	expect(s["requires"] == "sort_master" and s["kind"] == "active" and s["costs"].size() == 3 and int(s["costs"][0]) == 8, "auto sort hangs under sort master, 3 levels from 8 SP")
	expect(MetaService.SKILLS.filter(func(x): return x["id"] == "auto_sort_cd").is_empty(), "standalone cooldown skill removed (DOC-07)")
	for id in ["auto_sort"]:
		expect(SkillPanel.POS.has(id), "%s placed in the tree" % id)
	room.free()
	MetaService.reset_all()


func test_find_same_outlines_matching_shelf_items() -> void:
	var room = _room()
	await tree.process_frame
	MetaService.upgrade("dash")
	MetaService.upgrade("find_same")
	var im = tree.root.get_node("ItemManager")
	room._intake_first_item()
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	var stock = room.add_item(load("res://data/items/%s.tres" % held.data.item_id), Vector2(560, 420))
	var sh = room.shelves[0]
	sh.state.store(0, stock)
	stock.state = ItemInstance.State.STORED
	stock.facility_id = sh.facility_id
	stock.slot_index = 0
	sh.refresh_look()
	room.find_same()
	expect(sh._find_ids.has(stock.instance_id), "matching shelf item gets an outline")
	expect(not sh._find_ids.has(held.instance_id), "carried item is not outlined")
	room._clear_find_highlight()
	expect(sh._find_ids.is_empty(), "shelf outline clears")
	room.free()
	MetaService.reset_all()


# P01 (PLAY-FIX-04): 강조 중인 아이템을 주우면 초록 외곽선이 바로 꺼지고, 아직 안 주운 것은 그대로다
func test_find_outline_clears_when_the_item_is_picked_up() -> void:
	var room = _room()
	await tree.process_frame
	MetaService.upgrade("dash")
	MetaService.upgrade("find_same")
	var im = tree.root.get_node("ItemManager")
	room._intake_first_item()
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	var data = load("res://data/items/%s.tres" % held.data.item_id)
	var taken = room.add_item(data, Vector2(560, 420))
	var left = room.add_item(data, Vector2(700, 420))
	room.find_same()
	expect(room.views[taken.instance_id].find_outline and room.views[left.instance_id].find_outline, "both floor items are outlined")
	expect(im.try_pick_up(taken, taken.world_position), "outlined item is picked up")
	expect(not room.views[taken.instance_id].find_outline, "picked item loses the green outline at once")
	expect(room.views[left.instance_id].find_outline, "item still on the floor keeps the outline")
	expect(room._find_views.size() == 1, "only the floor item stays tracked")
	room.free()
	MetaService.reset_all()


# P03 (PLAY-FIX-04): 증강 제안 창은 열려 있는 동안 스킬 HUD 보다 앞이고, 닫히면 원래 층으로 돌아간다
func test_augment_offer_is_drawn_above_the_skill_bar() -> void:
	var room = _room()
	await tree.process_frame
	var pause = room.get_node("PauseMenu")
	var normal: int = room.growth.layer
	room.growth.open()
	expect(room.growth.layer > room._skill_layer.layer, "offer layer is above the skill HUD")
	expect(room.growth.layer < pause.layer, "pause menu stays above the offer")
	room.growth.close()
	expect(room.growth.layer == normal, "layer returns after closing")
	tree.paused = false
	room.free()
	MetaService.reset_all()
