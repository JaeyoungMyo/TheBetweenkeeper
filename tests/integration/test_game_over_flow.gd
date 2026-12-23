# 게임오버 경로: 던전 마지막 전투 뒤 실패로 게임오버가 나면 수면·저장으로 덮어쓰지 않는다
extends TestBase

var tree: SceneTree


func test_floor_overflow_is_game_over_and_no_save_is_written() -> void:
	# 게임오버는 바닥 아이템 40개 기준 (긴급 요청 실패는 쓰러짐)
	var dm = tree.root.get_node("DungeonManager")
	var ss = tree.root.get_node("SaveService")
	var im = tree.root.get_node("ItemManager")
	ss.delete_save()
	dm.reset_run()
	im.reset_run()
	dm.start_dungeon(1)
	var data := load("res://data/items/potion_hp.tres")
	for i in 36:
		var it = im.create_item(data, 0)
		it.state = ItemInstance.State.INCOMING
	dm._process(0.0)
	expect(dm.flow.state == DungeonFlow.State.GAME_OVER, "36 floor items end the run (got %d)" % dm.flow.state)
	expect(not ss.has_save(), "no save is written after game over")
	ss.delete_save()
	im.reset_run()
	dm.reset_run()


func test_failed_request_collapses_hero_without_game_over() -> void:
	var dm = tree.root.get_node("DungeonManager")
	var im = tree.root.get_node("ItemManager")
	dm.reset_run()
	im.reset_run()
	dm.start_dungeon(1)
	dm.flow.quest_battles.clear()  # 던전 1 의 전투 1 고정 요청 없이 (이 테스트의 요청만)
	dm.start_battle()
	var collapsed := [0]
	dm.hero_collapsed.connect(func(n: int) -> void: collapsed[0] = n)
	dm.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 0.0, "sp": 0, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})
	dm._process(0.5)
	expect(collapsed[0] == 1, "failed request collapses the hero (count %d)" % collapsed[0])
	expect(dm.flow.state != DungeonFlow.State.GAME_OVER, "a failed request is not game over")
	dm.reset_run()


func test_restored_layout_points_shelf_at_a_live_shelf() -> void:
	# 이어하기 뒤에도 선반 참조는 살아 있는 선반을 가리키고, 멀리서 E 를 눌러도 오류가 없다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var rows: Array = room._capture_shelves()
	room.restore_layout(rows)
	await tree.process_frame
	expect(room.shelf == room.shelves[0], "shelf points at a live shelf after restore")
	room.player.position = Vector2(-500, -500)
	expect(not room.near_shelf(), "far from every shelf")
	room.free()


func test_game_over_goes_straight_to_the_g00_ending_without_overlay() -> void:
	# 게임오버는 별도 화면 없이 G00 엔딩으로 바로 넘어간다 (정산은 먼저 끝낸다)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui.scene_transitions_enabled = false
	EndingPlayback.request = {}
	ui._on_floor_overflow(36)
	expect(EndingPlayback.request.get("id", "") == "G00", "game over requests the G00 ending")
	expect(EndingPlayback.request.get("source", "") == "gameover", "game over ending source is gameover")
	expect(not ui._game_over.visible, "no separate game over overlay is shown")
	expect(not tree.paused, "tree is not left paused for the ending scene")
	var settle: Array = EndingPlayback.request.get("settle", [])
	expect(settle.size() >= 2 and str(settle[1]).begins_with("이번 판 스킬 포인트"), "settlement lines are passed to the ending credits")
	EndingPlayback.request = {}
	tree.paused = false
	room.free()


func test_tutorial_quest_failure_spawns_the_quest_again() -> void:
	# B3: 튜토리얼의 긴급 요청이 시간 안에 실패하면 같은 요청을 다시 낸다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	room._spawn_potion_quest()
	DungeonManager.quests.quest = null
	room._on_quest_result({"result": "failed"})
	await tree.process_frame
	# V2: 재정비 단계 (다음 을 눌러 준비가 끝났음을 알린 뒤) 에 같은 요청을 다시 낸다
	expect(not DungeonManager.quests.is_active(), "no new request before the player confirms the retry step")
	room._on_guide_next()
	await tree.process_frame
	await tree.process_frame
	expect(DungeonManager.quests.is_active(), "the potion quest is issued again after the retry step is confirmed")
	room.free()


func test_hero_collapse_shakes_the_room_then_settles() -> void:
	# 쓰러짐 때 방 (월드) 이 잠깐 흔들리고, 끝나면 제자리로 돌아온다. HUD (CanvasLayer) 는 흔들지 않는다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	room.get_node("DungeonUi")._on_hero_collapsed(1)
	expect(room._shake_left > 0.0, "collapse starts a screen shake")
	room._update_shake(0.1)
	expect(room.position != Vector2.ZERO, "room is offset while shaking")
	room._update_shake(1.0)
	expect(room.position == Vector2.ZERO, "room returns to its place after the shake")
	room.free()
	tree.root.get_node("ItemManager").reset_run()


## V2.2 R06 8초를 넘기면 패배: 신호 · 정산 · G00 엔딩 요청이 한 번만 일어나고 던전이 멈춘다 (COVERAGE-IMPROVE-01)
func test_r06_timeout_defeats_once_and_stops_the_run() -> void:
	var dm = tree.root.get_node("DungeonManager")
	var im = tree.root.get_node("ItemManager")
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui.scene_transitions_enabled = false
	EconomyManager.augments = {"R06": 1}
	EconomyManager.set_run_sp(30)
	EconomyManager.run_rebirth = 5
	var points_before: int = MetaService.points
	var ended: Array = []
	var overflowed: Array = []
	var on_ended := func(survived: bool) -> void: ended.append(survived)
	var on_overflow := func(count: int) -> void: overflowed.append(count)
	dm.last_chance_ended.connect(on_ended)
	dm.floor_overflow_reached.connect(on_overflow)
	dm.no_failures = false
	var data := load("res://data/items/potion_hp.tres")
	while dm.floor_count() <= dm.floor_limit():
		im.create_item(data, 0).state = ItemInstance.State.INCOMING

	dm._process(0.1)
	expect(EconomyManager.v22_r06_active and dm.flow.state != DungeonFlow.State.GAME_OVER, "precondition: last chance started")
	dm._process(7.9)
	expect(EconomyManager.v22_r06_active and ended.is_empty() and overflowed.is_empty(), "still alive just before the limit")
	dm._process(0.2)
	expect(not EconomyManager.v22_r06_active and dm.flow.state == DungeonFlow.State.GAME_OVER, "time out is a defeat")
	expect(ended == [false], "last chance ends once as not survived: %s" % str(ended))
	expect(overflowed == [dm.floor_count()], "defeat is signalled once with the floor count: %s" % str(overflowed))
	expect(EndingPlayback.request.get("id", "") == "G00" and EndingPlayback.request.get("source", "") == "gameover", "failure ending requested: %s" % str(EndingPlayback.request))
	expect(ui._settled and MetaService.points == points_before + 35 and EconomyManager.run_sp == 0, "run settled: %d -> %d" % [points_before, MetaService.points])
	expect(not ui._game_over.visible and not tree.paused, "no overlay and no pause left behind")

	var items: int = im.items.size()
	var request: Dictionary = EndingPlayback.request.duplicate()
	for i in 20:
		dm._process(1.0)
		ui._process(1.0)
	await tree.process_frame
	expect(ended.size() == 1 and overflowed.size() == 1, "no repeated defeat on later ticks")
	expect(MetaService.points == points_before + 35 and EndingPlayback.request == request, "no second settlement or ending request")
	expect(dm.flow.state == DungeonFlow.State.GAME_OVER and not ui._running and im.items.size() == items, "dungeon stays stopped, no more intake")

	dm.last_chance_ended.disconnect(on_ended)
	dm.floor_overflow_reached.disconnect(on_overflow)
	EndingPlayback.request = {}
	room.free()
	dm.reset_run()
	im.reset_run()
	EconomyManager.reset_run()


## 쓰러짐 사고: 낙하 물건의 사고 태그 · 원래 자리 기록, 회수 (직접 적재 · R07 복귀) 와 정산까지 유실 · 중복이 없다 (COVERAGE-IMPROVE-02)
func test_collapse_tags_fallen_items_and_none_are_lost_through_recovery() -> void:
	var dm = tree.root.get_node("DungeonManager")
	var im = tree.root.get_node("ItemManager")
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui.scene_transitions_enabled = false
	EconomyManager.augments = {}
	var shelf = room.shelves[0]
	var data := load("res://data/items/potion_hp.tres")
	room.player.position = shelf.global_position
	for i in 6:
		var it = room.add_item(data, room.player.position)
		im.try_pick_up(it, it.world_position)
		expect(room._inventory_drop("shelf:0", {"from": "bag", "ids": [it.instance_id]})["moved"] == 1, "precondition: shelf stocked")
	var lying = room.add_item(data, room.player.position)

	dm.spawn_quest_now({"fixed_lines": [{"item_kind": QuestRules.line_kind(load("res://data/items/battle_hammer.tres")), "required": 1}], "time_limit": 1.0, "sp": 1})
	var home := {}
	for it: ItemInstance in im.items.values():
		if it.state == ItemInstance.State.STORED:
			home[it.instance_id] = [it.facility_id, it.slot_index]
	var ids: Array = im.items.keys()
	ids.sort()
	expect(home.size() == 6, "precondition: six items on the shelf when the accident happens")
	var floor_before: Array = im.items.values().filter(func(x: ItemInstance) -> bool: return x.state == ItemInstance.State.INCOMING)
	expect(lying in floor_before, "precondition: items already on the floor")
	dm._process(1.5)

	var fallen: Array = []
	for id in home:
		if im.items[id].state == ItemInstance.State.INCOMING:
			fallen.append(im.items[id])
	expect(dm.failures.count == 1 and fallen.size() == 3, "half of the shelf falls: %d" % fallen.size())
	for it: ItemInstance in fallen:
		expect(it.incident_id == 1 and [it.origin_facility, it.origin_slot] == home[it.instance_id], "tag and origin recorded: %d %s/%d" % [it.incident_id, it.origin_facility, it.origin_slot])
		expect(it.facility_id == "" and it.slot_index == -1 and not shelf.state.slot_items[home[it.instance_id][1]].has(it.instance_id), "left its shelf slot")
	for id in home:
		if im.items[id].state == ItemInstance.State.STORED:
			expect(im.items[id].incident_id == 0 and [im.items[id].facility_id, im.items[id].slot_index] == home[id], "items that stayed are untouched")
	expect(floor_before.all(func(x: ItemInstance) -> bool: return x.state == ItemInstance.State.INCOMING and x.incident_id == 0), "items already on the floor are not tagged")

	# 회수 1: 첫 번째는 R07 로 원래 칸에 바로 복귀, 나머지는 주워서 선반에 넣는다
	EconomyManager.augments = {"R07": 1}
	var first: ItemInstance = fallen[0]
	room.player.position = first.world_position
	room._click_pick(first)
	expect(first.state == ItemInstance.State.STORED and [first.facility_id, first.slot_index] == home[first.instance_id] and first.incident_id == 0, "restored to its own slot")
	EconomyManager.augments = {}
	for i in [1, 2]:
		var it: ItemInstance = fallen[i]
		room.player.position = it.world_position
		room._click_pick(it)
		expect(it.state == ItemInstance.State.CARRIED and im.carried_ids == [it.instance_id], "picked up by hand")
		room.player.position = shelf.global_position
		expect(room._inventory_drop("shelf:0", {"from": "bag", "ids": [it.instance_id]})["moved"] == 1, "stored again")
		expect(it.state == ItemInstance.State.STORED and it.incident_id == 0, "tag cleared once stored")

	var check := func(label: String) -> void:
		var now: Array = im.items.keys()
		now.sort()
		var slotted: Array = []
		for s in room.shelves:
			for slot: Array in s.state.slot_items:
				slotted.append_array(slot)
		slotted.sort()
		var expected: Array = home.keys()
		expected.sort()
		expect(now == ids and slotted == expected and im.carried_ids.is_empty(), "%s: same items, each in exactly one place (%s)" % [label, str(slotted)])
	check.call("after recovery")
	expect(dm._count_states() == {"floor": floor_before.size(), "bag": 0, "temp": 0, "portal": 0}, "floor is back to what it was before the accident: %s" % str(dm._count_states()))
	ui._show_game_over("test")
	expect(ui._settled, "run settles")
	check.call("after settlement")

	EndingPlayback.request = {}
	room.free()
	dm.reset_run()
	im.reset_run()
	EconomyManager.reset_run()
