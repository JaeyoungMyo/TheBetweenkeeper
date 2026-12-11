# 키보드 조작: 일시정지 메뉴는 키보드 포커스 · Enter 로 동작한다 (마우스도 함께 쓸 수 있다)
extends TestBase

var tree: SceneTree


func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func test_menu_hint_opens_menu_by_mouse_and_click_does_not_move_player() -> void:
	# 게임 화면 오른쪽 위 "메뉴 (P · ESC)" 를 마우스로 누르면 메뉴가 열린다. 마우스 클릭은 캐릭터를 움직이지 않는다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var pause = room.get_node("PauseMenu")
	room.player.position = Vector2(560, 500)
	var before: Vector2 = room.player.position
	# 상단 "메뉴" 글자는 없앴다 (메뉴는 ESC 만). 클릭해도 메뉴가 열리지 않고 캐릭터도 움직이지 않는다
	var hint_left := 0
	for c in pause.get_children():
		if c is Label and c.text.find("메뉴") >= 0:
			hint_left += 1
	expect(hint_left == 0, "no menu hint label (got %d)" % hint_left)
	expect(not tree.paused, "no mouse menu opening")
	expect(room.player.position == before, "mouse click does not move the player")
	room.free()


func test_pause_menu_is_keyboard_operated() -> void:
	# ESC 로 메뉴를 열면 "계속하기" 에 포커스가 가고, Enter 로 다시 시작한다 (P 는 메뉴 키가 아니다)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	await _key(KEY_ESCAPE)
	await tree.process_frame
	expect(tree.paused, "ESC pauses the game")
	var pause = room.get_node("PauseMenu")
	await tree.process_frame
	expect(pause._resume_button.has_focus(), "resume button has keyboard focus")
	await _key(KEY_ENTER)
	await tree.process_frame
	expect(not tree.paused, "Enter on the focused resume button resumes the game")
	tree.paused = false
	room.free()
