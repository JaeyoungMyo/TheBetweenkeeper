# 이어하기 (본 게임 씬): 던전 완료 저장 → 상점, 상점 완료 저장 → 다음 던전, 손상 저장 → 새 게임
extends TestBase

var tree: SceneTree


func _game() -> Node:
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func test_continue_after_dungeon_clear_opens_village() -> void:
	SaveService.delete_save()
	DungeonManager.start_dungeon(1)
	SaveService.save_point("dungeon_clear")
	GameSession.continue_requested = true
	var room = _game()
	await _frames(2)
	var ui = room.find_child("DungeonUi", true, false)
	ui._process(3.0)  # 마을 방문 중 표시 (2.5초) 가 지난 뒤 상점이 열린다
	expect(ui._village_active, "dungeon_clear save resumes at the village")
	room.free()
	GameSession.continue_requested = false
	SaveService.delete_save()


func test_continue_after_village_clear_starts_next_dungeon() -> void:
	SaveService.delete_save()
	DungeonManager.start_dungeon(2)
	SaveService.save_point("village_clear")
	GameSession.continue_requested = true
	var room = _game()
	await _frames(2)
	var ui = room.find_child("DungeonUi", true, false)
	expect(not ui._village_active and DungeonManager.flow.dungeon_no == 3, "village_clear save starts dungeon 3")
	expect(DungeonManager.flow.state == DungeonFlow.State.IN_BATTLE, "battle started")
	room.free()
	GameSession.continue_requested = false
	SaveService.delete_save()


# DEC-01 (2026-12-24): 손상이 확정된 저장 파일은 삭제한다. 새 판은 시작하지 않는다
func test_corrupt_save_is_deleted_and_returns_to_the_menu() -> void:
	SaveService.delete_save()
	var f := FileAccess.open_encrypted_with_pass(SaveService.PATH, FileAccess.WRITE, SaveCodec.KEY)
	f.store_string("garbage")
	f.close()
	GameSession.continue_requested = true
	var room = _game()
	await _frames(3)
	expect(tree.current_scene != null and tree.current_scene.scene_file_path == "res://scenes/main_menu.tscn", "unreadable save goes back to the menu")
	expect(DungeonManager.flow.state != DungeonFlow.State.IN_BATTLE, "no new run is started over it")
	expect(not FileAccess.file_exists(SaveService.PATH), "confirmed corrupt save is deleted (DEC-01)")
	room.free()
	if tree.current_scene != null:
		tree.current_scene.free()
	SaveService.notice = ""
	GameSession.continue_requested = false
	SaveService.delete_save()
