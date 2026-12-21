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
