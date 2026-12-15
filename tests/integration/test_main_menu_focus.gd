# 메인 메뉴 포커스 (PC-006): 비활성 이어하기는 hover · 키보드로 포커스를 얻지 못하고, 활성 상태에서는 정상 선택된다.
# hover 는 모의 신호 (mouse_entered) 로 주입한다. 키 입력은 실제 입력 이벤트로 보낸다.
extends TestBase

var tree: SceneTree


func _key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	tree.root.push_input(down)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	tree.root.push_input(up)


func _owner_name() -> String:
	var o := tree.root.gui_get_focus_owner()
	return o.name if o else ""


func test_disabled_continue_does_not_take_focus_on_hover_and_arrows_keep_working() -> void:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var rows: Array = menu._rows
	expect(rows[0].disabled, "continue disabled without a save")
	rows[0].mouse_entered.emit()
	await tree.process_frame
	expect(not rows[0].has_focus(), "disabled continue must not take focus on hover (owner=%s)" % _owner_name())
	_key(KEY_UP)
	await tree.process_frame
	expect(_owner_name() != rows[0].name, "up key must not land on the disabled continue (owner=%s)" % _owner_name())
	expect(_owner_name() != "", "up key keeps a valid focus owner")
	menu.free()


func test_focus_moves_to_enabled_row_when_continue_becomes_disabled() -> void:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var rows: Array = menu._rows
	rows[0].disabled = false
	menu._wire_focus()
	rows[0].mouse_entered.emit()
	await tree.process_frame
	expect(rows[0].has_focus(), "enabled continue takes focus on hover")
	rows[0].disabled = true
	menu._wire_focus()
	await tree.process_frame
	await tree.process_frame
	expect(not rows[0].has_focus(), "focus leaves continue when it becomes disabled")
	expect(_owner_name() != "", "a valid enabled row gets focus after disable")
	menu.free()


# 실제 마우스 입력 (motion · button) 을 push_input 으로 주입한다 (hover 는 이 환경에서 생기지 않으므로 클릭 경로만 검증)
func _click(pos: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	tree.root.push_input(mv)
	for pressed in [true, false]:
		var btn := InputEventMouseButton.new()
		btn.position = pos
		btn.global_position = pos
		btn.button_index = MOUSE_BUTTON_LEFT
		btn.pressed = pressed
		tree.root.push_input(btn)


func test_clicking_disabled_continue_keeps_focus_on_the_active_row() -> void:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var rows: Array = menu._rows
	expect(rows[0].disabled, "continue disabled without a save")
	expect(rows[0].focus_mode == Control.FOCUS_NONE, "disabled continue has focus_mode NONE")
	rows[0].grab_focus()
	expect(not rows[0].has_focus(), "programmatic grab on disabled continue is refused")
	for source in [5, 1]:
		rows[source].grab_focus()
		await tree.process_frame
		var body: Vector2 = rows[0].get_global_rect().get_center()
		_click(body)
		await tree.process_frame
		await tree.process_frame
		expect(rows[source].has_focus(), "click on disabled continue body keeps focus on row %d (owner=%s)" % [source, _owner_name()])
		_click(rows[0]._item_button.get_global_rect().get_center())
		await tree.process_frame
		await tree.process_frame
		expect(rows[source].has_focus(), "click on disabled continue item keeps focus on row %d (owner=%s)" % [source, _owner_name()])
	menu.free()


func test_reenabled_continue_restores_focus_mode_and_takes_focus() -> void:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var rows: Array = menu._rows
	rows[0].disabled = false
	menu._wire_focus()
	await tree.process_frame
	expect(rows[0].focus_mode == Control.FOCUS_ALL, "re-enabled continue restores FOCUS_ALL")
	expect(not rows[0]._item_button.disabled, "item button follows re-enable")
	rows[0].grab_focus()
	await tree.process_frame
	expect(rows[0].has_focus(), "re-enabled continue accepts focus")
	menu.free()
