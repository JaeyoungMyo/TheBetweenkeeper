# OBS-07: 다시 보기 버튼에 포커스를 둔 채 잠긴 칸을 마우스로 누르면, 포커스가 버튼에 남아 방향키로 목록을 못 움직이던 문제
extends TestBase


func _action(name: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev


func _click(cell: Control) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	cell.gui_input.emit(ev)


func test_locked_cell_click_releases_replay_focus_so_arrows_move_the_list() -> void:
	var saved_codex: Array = MetaService.codex_endings.duplicate()
	MetaService.codex_endings = ["N00"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.allow_replay = true
	panel.open_at(4, 0)
	var n_idx := -1
	var g_idx := -1
	for i in panel._entries.size():
		var id := str(panel._entries[i].get("id", ""))
		if id == "N00":
			n_idx = i
		elif id == "G00":
			g_idx = i
	expect(n_idx >= 0 and g_idx >= 0, "N00 (owned) and G00 (locked) entries exist")
	panel.open_at(4, n_idx)
	await (Engine.get_main_loop() as SceneTree).process_frame
	panel._input(_action("ui_accept"))
	var replay_focus: Control = panel.get_viewport().gui_get_focus_owner()
	expect(replay_focus == panel._replay_btn or replay_focus == panel._replay_special_btn, "replay button focused")
	_click(panel._entries[g_idx]["cell"])
	expect(panel._sel == g_idx, "locked cell is selected by the click")
	var before: int = panel._sel
	panel._input(_action("ui_left"))
	expect(panel._sel == before - 1, "left arrow moves the list after clicking a locked cell (sel %d -> %d)" % [before, panel._sel])
	panel.get_viewport().gui_release_focus()
	panel.queue_free()
	MetaService.codex_endings = saved_codex
