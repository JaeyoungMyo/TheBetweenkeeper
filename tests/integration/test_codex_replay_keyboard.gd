# 진엔딩 5-2 I: 엔딩 도감 다시 보기 키보드 접근 (실제 CodexPanel 노드, 기존 방향키 · 확인 · 취소 키만 사용)
# 실제 씬 전환은 하지 않는다 (확인 키로 재생하는 경로는 포커스 진입까지만 검증).
extends TestBase


func _action(name: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev


func test_keyboard_reaches_replay_and_cancel_returns_to_list() -> void:
	var saved_codex: Array = MetaService.codex_endings.duplicate()
	MetaService.codex_endings = ["N00", "T00", "H01", "H02", "H03", "H04", "H05"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.allow_replay = true
	var idx := -1
	panel.open_at(4, 0)
	for i in panel._entries.size():
		if str(panel._entries[i].get("id", "")) == "N00":
			idx = i
	expect(idx >= 0, "N00 entry exists in ending tab")
	panel.open_at(4, idx)
	await (Engine.get_main_loop() as SceneTree).process_frame
	expect(panel.visible, "codex visible")
	expect(panel._sel == idx, "return position restores the same entry")
	panel._input(_action("ui_accept"))
	var focus: Control = panel.get_viewport().gui_get_focus_owner()
	expect(focus == panel._replay_btn or focus == panel._replay_special_btn, "confirm on list focuses a replay button")
	var first: Control = focus
	panel._input(_action("ui_down"))
	var moved: Control = panel.get_viewport().gui_get_focus_owner()
	expect(moved != first and (moved == panel._replay_btn or moved == panel._replay_special_btn), "down moves to the other replay button when enabled")
	panel._input(_action("ui_cancel"))
	expect(panel.get_viewport().gui_get_focus_owner() == null, "cancel returns focus to the list")
	expect(panel.visible, "cancel on a replay button does not close the codex")
	panel._input(_action("ui_accept"))
	panel._input(_action("ui_left"))
	expect(panel.get_viewport().gui_get_focus_owner() != null, "left/right ignored on a replay button")
	panel.get_viewport().gui_release_focus()
	panel.queue_free()
	MetaService.codex_endings = saved_codex


func test_locked_ending_has_no_keyboard_replay() -> void:
	var saved_codex: Array = MetaService.codex_endings.duplicate()
	MetaService.codex_endings = []
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.allow_replay = true
	# Story 탭의 첫 칸은 프롤로그 (항상 다시 볼 수 있음). 목록을 먼저 만든 뒤 미보유 엔딩 칸 (G00) 을 고른다
	panel.open_at(4, 0)
	var idx := 0
	for i in panel._entries.size():
		if str(panel._entries[i].get("id", "")) == "G00":
			idx = i
	panel.open_at(4, idx)
	await (Engine.get_main_loop() as SceneTree).process_frame
	panel._input(_action("ui_accept"))
	expect(panel.get_viewport().gui_get_focus_owner() == null, "no replay focus for an unowned ending")
	panel.queue_free()
	MetaService.codex_endings = saved_codex
