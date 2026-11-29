# 게임오버 경로: 던전 마지막 전투 뒤 실패로 게임오버가 나면 수면·저장으로 덮어쓰지 않는다
extends TestBase

var tree: SceneTree


func test_game_over_on_last_battle_stays_game_over_and_no_save() -> void:
	var dm = tree.root.get_node("DungeonManager")
	var ss = tree.root.get_node("SaveService")
	ss.delete_save()
	dm.reset_run()
	dm.failures.count = 2
	dm.start_dungeon(1)
	dm.start_battle()
	dm.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 120.0, "gold": 0, "exp": 0, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})
	dm.flow.battle_index = dm.flow.battle_total
	dm.finish_battle()
	expect(dm.flow.state == DungeonFlow.State.GAME_OVER, "state stays GAME_OVER (got %d)" % dm.flow.state)
	expect(not ss.has_save(), "no save is written after game over")
	ss.delete_save()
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
