# 설정창 키보드 포커스 (PLAY-FIX-02-P02): 설정창 활성 중 WASD · 방향키는 포커스 이동 · 값 변경에 쓰이지 않는다.
# Tab · Shift+Tab 은 그대로 동작한다. 전역 InputMap (P20 정책) 은 바뀌지 않는다
extends TestBase

const BLOCKED_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]


func _key(keycode: int, shift := false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	ev.shift_pressed = shift
	return ev


func _panel(tab: int) -> SettingsPanel:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	if tab != 0:
		panel.next_tab(tab)
	panel.focused_tab_first().grab_focus()
	return panel


func _press_all(vp: Viewport, keys: Array) -> void:
	for k in keys:
		vp.push_input(_key(k))


func test_wasd_and_arrows_do_not_move_focus() -> void:
	var panel := _panel(0)
	var vp := panel.get_viewport()
	var start := vp.gui_get_focus_owner()
	expect(start != null, "display tab has a focused control")
	for k in BLOCKED_KEYS:
		_press_all(vp, [k])
		expect(vp.gui_get_focus_owner() == start, "key %d must not move focus (display tab)" % k)
	panel.queue_free()


func test_wasd_and_arrows_do_not_move_focus_on_controls_tab() -> void:
	var panel := _panel(2)
	var vp := panel.get_viewport()
	var start := vp.gui_get_focus_owner()
	for k in BLOCKED_KEYS:
		_press_all(vp, [k])
		expect(vp.gui_get_focus_owner() == start, "key %d must not move focus (controls tab)" % k)
	panel.queue_free()


func test_tab_still_moves_focus() -> void:
	var panel := _panel(0)
	var vp := panel.get_viewport()
	var start := vp.gui_get_focus_owner()
	_press_all(vp, [KEY_TAB])
	expect(vp.gui_get_focus_owner() != null and vp.gui_get_focus_owner() != start, "Tab moves focus forward")
	panel.queue_free()


func test_arrows_do_not_change_slider_value() -> void:
	var panel := _panel(1)
	var vp := panel.get_viewport()
	var slider := vp.gui_get_focus_owner() as Range
	expect(slider != null, "sound tab starts on a slider")
	if slider == null:
		panel.queue_free()
		return
	for k in BLOCKED_KEYS:
		slider.grab_focus()
		var before := slider.value
		_press_all(vp, [k])
		expect(slider.value == before, "slider value unchanged by key %d" % k)
	panel.queue_free()


func test_arrows_do_not_change_option_selection() -> void:
	var panel := _panel(0)
	var vp := panel.get_viewport()
	var option := vp.gui_get_focus_owner() as OptionButton
	if option == null:
		expect(false, "display tab starts on an OptionButton")
		panel.queue_free()
		return
	for k in BLOCKED_KEYS:
		option.grab_focus()
		var before := option.selected
		_press_all(vp, [k])
		expect(option.selected == before, "option selection unchanged by key %d" % k)
	panel.queue_free()


func test_modal_confirm_keeps_focus_and_blocks_keys() -> void:
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("max_fps", 30)
	panel.request_close()
	expect(panel.confirm_visible(), "dirty close shows the confirm modal")
	var start := vp.gui_get_focus_owner()
	_press_all(vp, BLOCKED_KEYS)
	expect(vp.gui_get_focus_owner() == start, "modal keeps focus under WASD/arrows")
	panel.discard_and_close()
	panel.queue_free()


func test_global_ui_mapping_unchanged() -> void:
	# 설정창 밖 (메뉴 · 도감 등) 은 P20 방향 입력을 그대로 쓴다
	expect(InputMap.event_is_action(_key(KEY_D), "ui_right"), "D still maps to ui_right globally")
	expect(InputMap.event_is_action(_key(KEY_LEFT), "ui_left"), "left arrow still maps to ui_left globally")
