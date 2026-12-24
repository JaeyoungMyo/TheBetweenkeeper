# PLAY-FIX-05-R01 (P01): 프롤로그 다시 보기 종료 후 도감 복귀 시 ESC 1회로 도감이 닫히는지 (실제 CodexPanel 노드)
extends TestBase


func _action(name: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev


func _prologue_index(panel: Control) -> int:
	for i in panel._entries.size():
		if str(panel._entries[i].get("kind", "")) == "prologue":
			return i
	return -1


# T01: 프롤로그 다시 보기가 끝난 뒤 새 ESC 한 번으로 도감이 닫힌다
func test_t01_esc_once_after_prologue_replay_closes_codex() -> void:
	var saved_codex: Array = MetaService.codex_endings.duplicate()
	MetaService.codex_endings = ["N00"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.allow_replay = true
	panel.open_at(4, 0)
	var idx := _prologue_index(panel)
	expect(idx >= 0, "prologue entry exists in the story tab")
	panel.open_at(4, idx)
	await (Engine.get_main_loop() as SceneTree).process_frame
	# 사용자가 다시 보기 버튼 (Enter) 으로 재생을 시작한 상태를 흉내 낸다: 버튼에 포커스가 있다
	panel._replay_btn.grab_focus()
	var player := Control.new()
	panel.add_child(player)
	panel._playing = true
	panel._on_prologue_finished("skipped", player)
	await (Engine.get_main_loop() as SceneTree).process_frame
	await (Engine.get_main_loop() as SceneTree).process_frame
	expect(panel.visible, "codex stays open after the prologue replay ends")
	expect(panel._sel == idx, "card selection is kept after the replay")
	expect(panel.get_viewport().gui_get_focus_owner() == null, "no button keeps focus after the replay (cause of the extra ESC)")
	panel._input(_action("ui_cancel"))
	expect(not panel.visible, "one new ESC closes the codex after a prologue replay")
	panel.queue_free()
	MetaService.codex_endings = saved_codex


# T02: 재생을 끝낸 ESC 가 도감 닫기까지 관통하지 않는다 (재생 중 ESC 는 도감이 받지 않고, 끝난 뒤에도 같은 입력으로 닫히지 않는다)
func test_t02_ending_esc_does_not_leak_into_codex_close() -> void:
	var saved_codex: Array = MetaService.codex_endings.duplicate()
	MetaService.codex_endings = ["N00"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.allow_replay = true
	panel.open_at(4, _prologue_index(panel) if _prologue_index(panel) >= 0 else 0)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var player := Control.new()
	panel.add_child(player)
	panel._playing = true
	panel._input(_action("ui_cancel"))  # 재생 중 ESC: 도감은 받지 않는다
	expect(panel.visible, "ESC during the prologue replay does not close the codex")
	panel._replay_btn.grab_focus()
	panel._on_prologue_finished("skipped", player)  # 같은 ESC 로 재생이 끝난 직후
	expect(panel.visible, "the ESC that ended the replay does not also close the codex")
	await (Engine.get_main_loop() as SceneTree).process_frame
	await (Engine.get_main_loop() as SceneTree).process_frame
	expect(panel.visible, "still open one frame later (no deferred close from the ending ESC)")
	panel.queue_free()
	MetaService.codex_endings = saved_codex


# T03: 최초 프롤로그 재생 경로 (도감 밖) 는 이 수정의 영향을 받지 않는다: 도감 종료 후 재생 완료 신호만 처리
func test_t03_first_prologue_path_untouched() -> void:
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.allow_replay = false
	var player := Control.new()
	panel.add_child(player)
	panel._playing = false
	panel._on_prologue_finished("completed", player)  # 재생 중이 아니면 아무것도 하지 않는다
	expect(panel.get_viewport().gui_get_focus_owner() == null, "a stray finish signal leaves focus alone")
	panel.queue_free()
