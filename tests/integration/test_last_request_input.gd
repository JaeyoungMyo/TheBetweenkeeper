# 진엔딩 5-2 C: 입력 · 일시정지 · 설정 · 메뉴 보존 (실제 창고 씬). 저장 · 메타는 건드리지 않는다.
extends TestBase


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _move_for(room, action: String, frames: int) -> void:
	Input.action_press(action, 1.0)
	await _frames(frames)
	Input.action_release(action)


func _hidden_has(room, node: Node) -> bool:
	for rec in room._last_request_hidden:
		if rec["node"] == node:
			return true
	return false


func test_system_menus_stay_visible_and_hud_is_hidden() -> void:
	var room = _room()
	await _frames(3)
	room.show_message("저장 테스트 안내")
	var pause = room.get_node("PauseMenu")
	var pause_vis := bool(pause.visible)
	room.enter_last_request()
	await _frames(2)
	expect(bool(pause.visible) == pause_vis and not _hidden_has(room, pause), "pause menu not hidden by last request")
	expect(not _hidden_has(room, room.message), "save-error message label is not hidden")
	expect(room.message.get_parent().visible, "message layer stays visible")
	expect(not room.skill_bar.visible, "active skill bar hidden")
	expect(_hidden_has(room, room.get_node("DungeonUi")), "dungeon HUD layer hidden")
	room.exit_last_request()
	await _frames(2)
	expect(room.skill_bar.visible, "skill bar restored on exit")
	expect(room.get_node("DungeonUi").visible, "dungeon HUD restored on exit")
	room.queue_free()


func test_esc_pause_freezes_movement_and_resume_moves_again() -> void:
	var room = _room()
	await _frames(3)
	var lr = room.enter_last_request()
	var pause = room.get_node("PauseMenu")
	await _frames(2)
	pause.toggle()  # ESC 와 같은 동작 (pause 키 = ESC, player_controller 의 입력 맵)
	expect((Engine.get_main_loop() as SceneTree).paused, "ESC pause pauses the tree")
	var before: Vector2 = room.player.feet_position()
	Input.action_press("move_right", 1.0)
	await _frames(30)
	Input.action_release("move_right")
	expect(room.player.feet_position().distance_to(before) < 0.5, "no movement while paused")
	expect(not lr.is_completed(), "pause causes no completion")
	pause.toggle()  # 계속하기
	expect(not (Engine.get_main_loop() as SceneTree).paused, "resume unpauses")
	var moved_before: Vector2 = room.player.feet_position()
	await _move_for(room, "move_right", 30)
	expect(room.player.feet_position().distance_to(moved_before) > 2.0, "movement works after resume")
	room.exit_last_request()
	room.queue_free()


func test_settings_panel_opens_from_pause_in_last_request() -> void:
	var room = _room()
	await _frames(3)
	room.enter_last_request()
	var pause = room.get_node("PauseMenu")
	pause.toggle()
	pause._open_settings()
	await _frames(2)
	expect(pause._settings != null and pause._settings.visible, "settings panel opens in last request")
	pause._settings.visible = false
	pause.toggle()
	(Engine.get_main_loop() as SceneTree).paused = false
	room.exit_last_request()
	room.queue_free()


func test_interact_and_click_do_not_complete() -> void:
	var room = _room()
	await _frames(3)
	var lr = room.enter_last_request()
	Input.action_press("interact", 1.0)
	await _frames(20)
	Input.action_release("interact")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = lr.pod_rect().get_center()
	room._unhandled_input(click)
	await _frames(3)
	expect(not lr.is_completed(), "Space and click do not complete")
	room.exit_last_request()
	room.queue_free()


func test_retry_inside_pod_does_not_recomplete_without_reentry() -> void:
	var room = _room()
	await _frames(3)
	var lr = room.enter_last_request()
	var target: Vector2 = lr.pod_rect().get_center()
	room.player.position = Vector2(60, 60) - (room.player.feet_position() - room.player.position)
	await _frames(2)
	room.player.position = target - (room.player.feet_position() - room.player.position)
	await _frames(3)
	expect(lr.is_completed(), "first real entry completes")
	lr.retry()
	await _frames(10)
	expect(not lr.is_completed(), "retry while standing inside does not auto-complete")
	room.exit_last_request()
	room.queue_free()
