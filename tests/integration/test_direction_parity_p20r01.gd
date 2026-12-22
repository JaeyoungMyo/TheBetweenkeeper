# PLAY-FIX-01-P20-R01 화면별 방향 입력 검증: 같은 순서의 WASD 와 방향키 입력이 같은 화면 상태를 만드는지 실제 입력 이벤트로 비교한다.
# InputMap 등록만으로 PASS 처리하지 않는다. 여기서 실행하지 않은 화면은 TEST.md 에 PARTIAL 로 남긴다.
extends TestBase

var tree: SceneTree


func _ev(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	return ev


func _owner_name() -> String:
	var o := tree.root.gui_get_focus_owner()
	return o.name if o else ""


func _menu_trace(keys: Array) -> Array:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	await tree.process_frame
	var trace := [_owner_name()]
	for k in keys:
		tree.root.push_input(_ev(k))
		await tree.process_frame
		trace.append(_owner_name())
	menu.free()
	return trace


func test_main_menu_wasd_and_arrows_produce_same_focus_path() -> void:
	var arrows := await _menu_trace([KEY_DOWN, KEY_DOWN, KEY_UP])
	var wasd := await _menu_trace([KEY_S, KEY_S, KEY_W])
	expect(arrows == wasd, "main menu focus path equal (arrows=%s wasd=%s)" % [str(arrows), str(wasd)])
	expect(arrows.size() == 4 and arrows[1] != arrows[0], "main menu focus actually moved")


func _codex_trace(keys: Array) -> Array:
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_test_p20r01.cfg"
	m.reset_all()
	var panel := CodexPanel.new()
	tree.root.add_child(panel)
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	var trace := [panel._sel]
	for k in keys:
		panel._input(_ev(k))
		trace.append(panel._sel)
	panel.free()
	return trace


func test_codex_wasd_and_arrows_move_the_same_cells() -> void:
	var arrows := await _codex_trace([KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP])
	var wasd := await _codex_trace([KEY_D, KEY_D, KEY_S, KEY_A, KEY_W])
	expect(arrows == wasd, "codex cell path equal (arrows=%s wasd=%s)" % [str(arrows), str(wasd)])
	expect(arrows[2] != arrows[0], "codex selection actually moved")


func test_player_arrow_and_wasd_both_move() -> void:
	# 인게임 이동 (move_*) 은 tests/integration/test_behavior_input.gd 의 test_wasd_moves_player 와
	# test_removed_keys_do_nothing (방향키 이동 확인) 에서 실제 입력으로 확인한다.
	for pair: Array in [["move_up", KEY_W, KEY_UP], ["move_down", KEY_S, KEY_DOWN], ["move_left", KEY_A, KEY_LEFT], ["move_right", KEY_D, KEY_RIGHT]]:
		for code: int in [pair[1], pair[2]]:
			var ev := InputEventKey.new()
			ev.keycode = code
			ev.physical_keycode = code
			ev.pressed = true
			expect(InputMap.event_is_action(ev, pair[0]), "%s is bound to %s" % [OS.get_keycode_string(code), pair[0]])
