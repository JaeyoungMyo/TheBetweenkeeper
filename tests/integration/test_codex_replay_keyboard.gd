# 진엔딩 5-2 I: 엔딩 도감 다시 보기 키보드 접근 (실제 CodexPanel 노드, 기존 방향키 · 확인 · 취소 키만 사용)
# 키보드 테스트는 씬 전환 없이 포커스 진입까지만 본다. 버튼으로 재생 장면에 들어갔다 돌아오는 것은 아래 test_cov10 이 본다.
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


## ---- COVERAGE-IMPROVE-10: 다시 보기 버튼 → 재생 장면 → 도감 같은 칸 (실제 입력 · 실제 장면 전환) ----

const MENU := "res://scenes/main_menu.tscn"
const ENDING := "res://scenes/ending/ending.tscn"


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n: int) -> void:
	for i in n:
		await _tree().process_frame


func _scene() -> String:
	return "" if _tree().current_scene == null else _tree().current_scene.scene_file_path


func _send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _click(control: Control) -> void:
	var at := _tree().root.get_final_transform() * control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_send(move)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = pressed
		_send(ev)
	await _frames(3)


## 재생 장면은 아무 키로 한 컷씩 넘긴다 (진입 직후 입력은 잠깐 무시된다)
func _skip_through_the_replay() -> void:
	await _tree().create_timer(0.7).timeout
	for i in 120:
		if _scene() != ENDING:
			return
		for pressed in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = KEY_SPACE
			ev.physical_keycode = KEY_SPACE
			ev.pressed = pressed
			_send(ev)
		await _tree().create_timer(0.05).timeout


func _card(codex: CodexPanel, key: String) -> int:
	for i in codex._entries.size():
		var e: Dictionary = codex._entries[i]
		if str(e.get("kind", "")) == key or str(e.get("id", "")) == key:
			return i
	return -1


func test_cov10_replay_button_plays_the_scene_and_returns_to_the_same_card() -> void:
	var saved := {"path": MetaService.path, "codex": MetaService.codex_endings, "size": _tree().root.size}
	MetaService.path = "user://meta_cov10_codex.cfg"
	MetaService.codex_endings = ["N00"]
	EndingPlayback.return_to = {}
	_tree().root.size = Vector2i(1280, 720)
	var menu: Control = load(MENU).instantiate()
	_tree().root.add_child(menu)
	_tree().current_scene = menu
	await _frames(3)
	await _click(menu._codex_button)
	var codex: CodexPanel = menu._codex
	expect(codex != null and codex.visible, "the menu button opens the codex")
	await _click(codex._tab_buttons[CodexPanel.STORY_TAB])
	var locked := _card(codex, "epilogue")
	await _click(codex._entries[locked]["cell"])
	expect(codex._sel == locked and codex._replay_btn.disabled, "a locked epilogue offers no replay")
	await _click(codex._replay_btn)
	expect(_scene() == MENU, "clicking the disabled button stays in the menu")
	codex.hide()
	MetaService.codex_endings = ["N00", "T00"]
	await _click(menu._codex_button)
	await _click(codex._tab_buttons[CodexPanel.STORY_TAB])

	for key in ["N00", "epilogue"]:
		var index := _card(codex, key)
		await _click(codex._entries[index]["cell"])
		expect(codex._sel == index and codex._replay_btn.visible and not codex._replay_btn.disabled, "%s: card selected, replay offered" % key)
		await _click(codex._replay_btn)
		expect(_scene() == ENDING, "%s: the button opens the replay scene, got %s" % [key, _scene()])
		await _skip_through_the_replay()
		await _frames(4)
		expect(_scene() == MENU, "%s: back to the menu, got %s" % [key, _scene()])
		if _scene() != MENU:
			break
		menu = _tree().current_scene
		codex = menu._codex
		expect(codex != null and codex.visible and codex._tab == CodexPanel.STORY_TAB and codex._sel == index, "%s: codex reopens on the same card" % key)
		expect(EndingPlayback.return_to.is_empty() and EndingPlayback.request.is_empty(), "%s: no leftover request" % key)
		await _tree().create_timer(0.5).timeout  # 돌아온 직후에는 메뉴가 연타를 무시한다
	expect(MetaService.codex_endings == ["N00", "T00"], "replay does not change the record")

	if _tree().current_scene != null:
		_tree().current_scene.free()
	EndingPlayback.return_to = {}
	EndingPlayback.request = {}
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meta_cov10_codex.cfg"))
	MetaService.path = saved["path"]
	MetaService.codex_endings = saved["codex"]
	_tree().root.size = saved["size"]


## ---- COVERAGE-IMPROVE-20: 메뉴 도감의 프롤로그 다시 보기 (실제 클릭 · 실제 ESC · 실제 재생기) ----

func _esc() -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = pressed
		_send(ev)
	await _frames(4)


func test_cov20_prologue_replay_skipped_by_esc_returns_to_the_card_then_closes() -> void:
	var saved := {"settings": SaveService.settings_path, "size": _tree().root.size}
	SaveService.settings_path = "user://settings_cov20_codex.cfg"
	_tree().root.size = Vector2i(1280, 720)
	var menu: Control = load(MENU).instantiate()
	_tree().root.add_child(menu)
	_tree().current_scene = menu
	await _frames(3)
	await _click(menu._codex_button)
	var codex: CodexPanel = menu._codex
	await _click(codex._tab_buttons[CodexPanel.STORY_TAB])
	var index := _card(codex, "prologue")
	await _click(codex._entries[index]["cell"])
	await _click(codex._replay_btn)
	expect(codex._playing, "the button starts the prologue")
	await _tree().create_timer(0.6).timeout
	await _esc()
	expect(not codex._playing and codex.visible and codex._sel == index, "Esc skips back to the same card")
	expect(_tree().root.gui_get_focus_owner() == null and not SaveService.prologue_seen_saved(), "no button keeps focus, nothing is recorded")
	await _esc()
	expect(not codex.visible and _scene() == MENU, "the next Esc closes the codex")
	_tree().current_scene.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings_cov20_codex.cfg"))
	SaveService.settings_path = saved["settings"]
	_tree().root.size = saved["size"]


## ---- IMPROVE-30: 다시 보기 재생 중 입력 격리, 완주 · 반복 · 재개방 뒤 상태 ----

func _imp30_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		_send(ev)
	await _frames(2)


func _imp30_players(codex: CodexPanel) -> Array:
	return codex.get_children().filter(func(n: Node) -> bool: return n.has_method("advance") and not n.is_queued_for_deletion())


func _imp30_bgm_running() -> bool:
	return BgmService._players.values().all(func(p: AudioStreamPlayer) -> bool: return not p.stream_paused)


func test_imp30_input_during_the_replay_leaves_the_codex_alone_and_each_run_ends_clean() -> void:
	var saved := {"settings": SaveService.settings_path, "size": _tree().root.size}
	SaveService.settings_path = "user://settings_imp30_codex.cfg"
	_tree().root.size = Vector2i(1280, 720)
	var menu: Control = load(MENU).instantiate()
	_tree().root.add_child(menu)
	_tree().current_scene = menu
	await _frames(3)
	await _click(menu._codex_button)
	var codex: CodexPanel = menu._codex
	await _click(codex._tab_buttons[CodexPanel.STORY_TAB])
	var index := _card(codex, "prologue")
	await _click(codex._entries[index]["cell"])

	await _click(codex._replay_btn)
	await _tree().create_timer(0.6).timeout
	expect(codex._playing and _imp30_players(codex).size() == 1 and not _imp30_bgm_running(), "precondition: playing, menu music paused")
	for key in [KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP, KEY_TAB, KEY_P]:
		await _imp30_key(key)
	await _click(codex._tab_buttons[0])
	await _click(codex._replay_btn)
	expect(codex.visible and codex._tab == CodexPanel.STORY_TAB and codex._sel == index, "keys and clicks do not reach the codex")
	expect(codex._playing and _imp30_players(codex).size() == 1, "one replay is still running")
	_imp30_players(codex)[0].advance(1000.0)  # 실제 재생기를 끝까지 진행 (완주)
	await _frames(3)
	expect(not codex._playing and _imp30_players(codex).is_empty() and _imp30_bgm_running(), "the full run returns to the codex with the music back")
	expect(codex.visible and codex._tab == CodexPanel.STORY_TAB and codex._sel == index and _tree().root.gui_get_focus_owner() == null, "same card, no button keeps focus")

	await _imp30_key(KEY_ESCAPE)
	expect(not codex.visible, "one Esc closes the codex after the full run")
	await _click(menu._codex_button)
	await _click(codex._tab_buttons[CodexPanel.STORY_TAB])
	await _click(codex._entries[index]["cell"])
	await _click(codex._replay_btn)
	expect(codex._playing and _imp30_players(codex).size() == 1, "after reopening it plays again, once")
	await _tree().create_timer(0.6).timeout
	await _imp30_key(KEY_ENTER)  # 다시 보기 버튼에 포커스가 남아 있어도 Enter 가 재생기에 닿는다 (Esc 는 cov20 이 본다)
	await _frames(3)
	expect(not codex._playing and _imp30_players(codex).is_empty() and _imp30_bgm_running() and codex.visible, "and Enter skips the second run cleanly")
	expect(not SaveService.prologue_seen_saved(), "replays record nothing")
	_tree().current_scene.free()
	_tree().current_scene = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings_imp30_codex.cfg"))
	SaveService.settings_path = saved["settings"]
	_tree().root.size = saved["size"]
