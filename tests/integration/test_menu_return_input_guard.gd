# PLAY-FIX-04 P05: 엔딩에서 메뉴로 돌아온 직후의 연타 입력은 메뉴 버튼을 누르지 않고, 입력이 잠깐 멈춘 뒤의 입력은 정상이다
extends TestBase

var tree: SceneTree
const MENU := preload("res://scripts/ui/main_menu.gd")


func _key(down: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.physical_keycode = KEY_ENTER
	e.pressed = down
	e.echo = echo
	tree.root.push_input(e)


func _menu(guard: bool, hits: Array):
	MENU.guard_next_entry = guard
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	await tree.process_frame
	# 실제 동작 (새 게임 · 장면 전환) 대신 눌림만 센다
	for row in menu._rows:
		for c in row.pressed.get_connections():
			row.pressed.disconnect(c["callable"])
		row.pressed.connect(func() -> void: hits.append(row))
	return menu


func test_mashed_enter_after_ending_does_not_press_menu() -> void:
	var hits: Array = []
	var menu = await _menu(true, hits)
	for i in 4:
		_key(true)
		_key(true, true)  # 누르고 있는 경우 (echo)
		_key(false)
		await tree.create_timer(0.15, true, false, true).timeout
	expect(hits.is_empty(), "mashing for longer than the quiet period never presses a button (got %d)" % hits.size())
	await tree.create_timer(0.5, true, false, true).timeout
	_key(true)
	_key(false)
	expect(hits.size() == 1, "a deliberate press after a pause works (got %d)" % hits.size())
	menu.free()


func test_menu_without_ending_return_accepts_at_once() -> void:
	var hits: Array = []
	var menu = await _menu(false, hits)
	_key(true)
	_key(false)
	expect(hits.size() == 1, "no guard on ordinary entry (got %d)" % hits.size())
	menu.free()
