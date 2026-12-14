# 튜토리얼 건너뛰기 (P-04A): 최초 자동 튜토리얼에만 보이고, 완료와 같은 경로로 한 번만 끝난다
extends TestBase

var tree: SceneTree
const ROOM := "res://scenes/storage/tutorial_storage.tscn"


func _save():
	return tree.root.get_node("SaveService")


func _room(next: String):
	GameSession.after_tutorial_scene = next
	var room = load(ROOM).instantiate()
	room.auto_return = false  # 씬 전환 없이 상태만 확인
	tree.root.add_child(room)
	await tree.process_frame
	return room


func test_skip_visible_only_on_first_run_tutorial() -> void:
	var save = _save()
	save.delete_save()
	var first = await _room("res://scenes/game/game.tscn")
	expect(first._skip_button.visible, "first-run auto tutorial shows skip")
	expect(not first._skip_button.has_focus(), "skip is not focused by default")
	first.free()
	var manual = await _room("")
	expect(not manual._skip_button.visible, "manual menu tutorial hides skip")
	manual.free()


func test_skip_finishes_once_and_marks_tutorial_done() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_tutorial_skip.cfg"
	save.clear_tutorial_done()
	var room = await _room("res://scenes/game/game.tscn")
	room._on_skip_pressed()
	expect(room.completed and not room._guide_running, "skip ends the guide")
	expect(not room._skip_button.visible, "skip hidden after finish")
	expect(save.tutorial_done_saved(), "skip marks tutorial done (no repeat on next new game)")
	room._on_skip_pressed()
	room._finish_tutorial()
	expect(room.completed, "second skip/finish is ignored")
	room.free()
	save.clear_tutorial_done()
	save.settings_path = original


func test_skip_does_not_keep_practice_items() -> void:
	var save = _save()
	save.delete_save()
	var room = await _room("res://scenes/game/game.tscn")
	var im = tree.root.get_node("ItemManager")
	im.carried_ids.append("practice_dummy")
	room._reset_practice_state()
	expect(im.carried_ids.is_empty(), "practice items are dropped before the dungeon")
	room.free()
