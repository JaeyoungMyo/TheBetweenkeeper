# 일시정지: P 키로 멈춤 · 재개, 레벨업으로 멈춘 상태는 건드리지 않음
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


func test_p_key_does_not_open_menu() -> void:
	# P 는 메뉴 키가 아니다 (메뉴는 ESC 만)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	await _key(KEY_P)
	expect(not tree.paused, "P does not pause the game")
	room.free()


## PLAY-FIX-13 P02 (RQA-0132): 계속하기 버튼은 실제 메뉴 키 (ESC) 를 안내한다
func test_resume_button_names_the_escape_key() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var pm = room.get_node("PauseMenu")
	expect(pm._resume_button.text == "계속하기 (ESC)", "label shows ESC: %s" % pm._resume_button.text)
	room.free()


func test_pause_does_not_override_level_up_pause() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	tree.paused = true  # 레벨업 증강 선택으로 멈춘 상태
	var pm = room.get_node("PauseMenu")
	pm.toggle()
	expect(tree.paused and not pm._user_paused, "P does not resume a level-up pause")
	tree.paused = false
	room.free()


## ---- COVERAGE-IMPROVE-12 P08: 하위 창을 닫은 Esc 는 일시정지 메뉴를 건드리지 않는다 (실제 입력) ----

func _cov12_send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)


func _cov12_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		_cov12_send(ev)
		await tree.process_frame
		await tree.process_frame


func _cov12_click(control: Control) -> void:
	var at := tree.root.get_final_transform() * control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_cov12_send(move)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = pressed
		_cov12_send(ev)
	await tree.process_frame
	await tree.process_frame


func test_cov12_esc_that_closes_codex_or_settings_keeps_the_pause_menu() -> void:
	var size := tree.root.size
	tree.root.size = Vector2i(1280, 720)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var menu = room.get_node("PauseMenu")
	await _cov12_key(KEY_ESCAPE)
	expect(menu._overlay.visible and tree.paused, "precondition: Esc opens the pause menu")
	for label in ["도감", "설정"]:
		var buttons: Array = menu._buttons.get_children().filter(func(b: Node) -> bool: return b is Button and b.text == label)
		expect(buttons.size() == 1, "precondition: %s button" % label)
		await _cov12_click(buttons[0])
		var sub: Control = menu._codex if label == "도감" else menu._settings
		expect(sub != null and sub.visible, "%s: opened by a real click" % label)
		await _cov12_key(KEY_ESCAPE)
		expect(sub != null and not sub.visible, "%s: Esc closes it" % label)
		expect(menu._overlay.visible and tree.paused, "%s: the same Esc leaves the pause menu as it was" % label)
	await _cov12_key(KEY_ESCAPE)
	expect(not menu._overlay.visible and not tree.paused, "control: the next Esc resumes")
	room.free()
	tree.paused = false
	ItemManager.reset_run()
	tree.root.size = size
