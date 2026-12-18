# R02 보완 (QA I-02 · I-04 · I-07): 전역 F1 메뉴가 열려 있는 동안 아래 화면 입력과 게임 진행을 막고,
# 닫으면 우리가 멈춘 경우에만 일시정지를 푼다. 이미 일시정지였던 상태는 건드리지 않는다.
extends TestBase


func _press(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	return ev


func test_open_blocks_input_and_pauses_then_restores() -> void:
	if not OS.is_debug_build():
		return
	var menu: DebugMenu = DebugHub.menu
	var tree: SceneTree = Engine.get_main_loop()
	menu.panel.hide()
	menu._v22_panel.hide()
	menu._sync_pause()
	tree.paused = false
	menu._shortcut_input(_press(KEY_F1))
	expect(menu.panel.visible and DebugMenu.blocking(), "F1 opens the menu and blocks other screens")
	expect(tree.paused, "menu open pauses the game")
	menu._shortcut_input(_press(KEY_ESCAPE))
	expect(not menu.panel.visible and not DebugMenu.blocking(), "ESC closes the menu")
	expect(not tree.paused, "closing restores the unpaused state")


func test_already_paused_state_is_kept() -> void:
	# 일시정지 메뉴 등이 먼저 멈춘 상태였다면, 디버그 메뉴를 닫아도 그 일시정지를 풀지 않는다
	if not OS.is_debug_build():
		return
	var menu: DebugMenu = DebugHub.menu
	var tree: SceneTree = Engine.get_main_loop()
	menu.panel.hide()
	menu._v22_panel.hide()
	tree.paused = true
	menu._shortcut_input(_press(KEY_F1))
	menu._shortcut_input(_press(KEY_F1))
	expect(tree.paused, "previously paused state is kept after closing")
	tree.paused = false
