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


# P-04A 보완 (PRO-P4-09): 포커스 없이 Tab 한 번으로 건너뛰기에 도달하고, Enter 는 포커스가 있을 때 한 번만 스킵한다
func _key(code: int, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	return ev


func test_tab_reaches_skip_and_enter_skips_once() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_tutorial_skip_tab.cfg"
	save.clear_tutorial_done()
	var room = await _room("res://scenes/game/game.tscn")
	var vp := tree.root.get_viewport()
	expect(vp.gui_get_focus_owner() == null, "no default focus on the tutorial (owner=%s)" % (vp.gui_get_focus_owner().name if vp.gui_get_focus_owner() else "none"))
	vp.push_input(_key(KEY_ENTER, true))
	vp.push_input(_key(KEY_ENTER, false))
	expect(not room.completed, "Enter without focus does not skip")
	vp.push_input(_key(KEY_TAB, true))
	vp.push_input(_key(KEY_TAB, false))
	expect(vp.gui_get_focus_owner() == room._skip_button, "first Tab focuses the skip button")
	vp.push_input(_key(KEY_ENTER, true))
	vp.push_input(_key(KEY_ENTER, false))
	expect(room.completed and not room._guide_running, "Enter on focused skip ends the guide")
	room.free()
	save.clear_tutorial_done()
	save.settings_path = original


## ---- COVERAGE-IMPROVE-19: Shift+Tab · 반복 Tab ----

func test_cov19_shift_tab_and_repeated_tab_never_skip_by_themselves() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_tutorial_skip_cov19.cfg"
	save.clear_tutorial_done()
	var vp := tree.root.get_viewport()
	var tab := func(shift: bool) -> void:
		for pressed in [true, false]:
			var ev := _key(KEY_TAB, pressed)
			ev.shift_pressed = shift
			vp.push_input(ev)
	var room = await _room("res://scenes/game/game.tscn")
	tab.call(true)
	expect(vp.gui_get_focus_owner() == room._skip_button, "Shift+Tab without focus reaches skip")
	for shift in [false, true, false, false]:
		tab.call(shift)
	expect(not room.completed and not save.tutorial_done_saved(), "moving focus never skips")
	room.free()
	var manual = await _room("")
	tab.call(false)
	tab.call(true)
	expect(vp.gui_get_focus_owner() != manual._skip_button and not manual.completed, "the hidden button of the menu tutorial is never focused")
	manual.free()
	save.clear_tutorial_done()
	save.settings_path = original
