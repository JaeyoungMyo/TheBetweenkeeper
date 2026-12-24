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
	# PLAY-SETTINGS-R03 P01: A · D · 좌우는 음량 조절 (테스트 아래 별도 검증). 위 · 아래 · W · S 는 여전히 막는다
	for k in [KEY_W, KEY_S, KEY_UP, KEY_DOWN]:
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


# SETTINGS-UI-01-R03-R01: 취소 버튼은 변경이 있어도 확인 팝업 없이 바로 닫는다 (Q03 · Q04)
func test_cancel_with_changes_closes_without_popup() -> void:
	var panel := _panel(0)
	panel.set_draft_value("max_fps", 30)
	panel._cancel_button.pressed.emit()
	expect(not panel.visible, "cancel with changes closes at once without a popup")
	panel.queue_free()


func test_global_ui_mapping_unchanged() -> void:
	# 설정창 밖 (메뉴 · 도감 등) 은 P20 방향 입력을 그대로 쓴다
	expect(InputMap.event_is_action(_key(KEY_D), "ui_right"), "D still maps to ui_right globally")
	expect(InputMap.event_is_action(_key(KEY_LEFT), "ui_left"), "left arrow still maps to ui_left globally")


# ---------- PLAY-FIX-02-P01 · P02 · P03 (0.25.2) ----------

func _fps_focused(panel: SettingsPanel) -> bool:
	var o := panel.get_viewport().gui_get_focus_owner()
	return o != null and panel._fps_buttons.has(o)


func test_vsync_on_skips_disabled_fps_in_tab_cycle() -> void:
	# Q01: VSync ON 이면 Tab 순회에 비활성 FPS 버튼이 들어가지 않는다
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("vsync", true)
	panel.focused_tab_first().grab_focus()
	var hit := false
	for i in 14:
		_press_all(vp, [KEY_TAB])
		hit = hit or _fps_focused(panel)
	expect(not hit, "VSync ON: Tab cycle never lands on a disabled FPS button")
	for b in panel._fps_buttons:
		expect(b.focus_mode == Control.FOCUS_NONE, "VSync ON: FPS button focus_mode is NONE")
	panel.discard_and_close()
	panel.queue_free()


func test_vsync_off_fps_buttons_reachable() -> void:
	# Q02: VSync OFF 이면 FPS 버튼이 다시 Tab 순회에 들어오고 선택할 수 있다
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("vsync", false)
	panel.focused_tab_first().grab_focus()
	var hit := 0
	for i in 14:
		_press_all(vp, [KEY_TAB])
		if _fps_focused(panel):
			hit += 1
	expect(hit >= 1, "VSync OFF: Tab cycle reaches FPS buttons")
	for b in panel._fps_buttons:
		expect(b.focus_mode == Control.FOCUS_ALL and not b.disabled, "VSync OFF: FPS button enabled and focusable")
	panel.discard_and_close()
	panel.queue_free()


func test_vsync_toggle_moves_focus_off_locked_fps() -> void:
	# Q03: FPS 버튼에 포커스가 있을 때 VSync 를 켜면 포커스는 잠긴 FPS 버튼이 아닌 VSync 버튼으로 옮겨간다
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("vsync", false)
	panel._fps_buttons[1].grab_focus()
	expect(_fps_focused(panel), "FPS button focused before VSync ON")
	panel.set_draft_value("vsync", true)
	expect(not _fps_focused(panel), "focus left the locked FPS button")
	expect(vp.gui_get_focus_owner() == panel._vsync_on, "focus moved to VSync ON")
	panel.set_draft_value("vsync", false)
	panel.set_draft_value("vsync", true)
	expect(vp.gui_get_focus_owner() != null and not _fps_focused(panel), "focus stays valid after repeated toggles")
	panel.discard_and_close()
	panel.queue_free()


func test_volume_keys_step_five_on_focused_slider() -> void:
	var panel := _panel(1)
	var vp := panel.get_viewport()
	panel.set_draft_value("master_volume", 0.5)
	panel._sliders["master_volume"].grab_focus()
	_press_all(vp, [KEY_D])
	expect(is_equal_approx(float(panel.draft()["master_volume"]), 0.55), "D raises volume by 5")
	_press_all(vp, [KEY_RIGHT])
	expect(is_equal_approx(float(panel.draft()["master_volume"]), 0.6), "Right raises volume by 5")
	_press_all(vp, [KEY_A, KEY_LEFT, KEY_LEFT])
	expect(is_equal_approx(float(panel.draft()["master_volume"]), 0.45), "A and Left lower volume by 5")
	expect(vp.gui_get_focus_owner() == panel._sliders["master_volume"], "volume keys keep focus on the slider")
	panel.set_draft_value("master_volume", 0.02)
	_press_all(vp, [KEY_A, KEY_A])
	expect(is_equal_approx(float(panel.draft()["master_volume"]), 0.0), "volume clamps at 0")
	panel.set_draft_value("master_volume", 0.98)
	_press_all(vp, [KEY_D, KEY_D])
	expect(is_equal_approx(float(panel.draft()["master_volume"]), 1.0), "volume clamps at 100")
	panel.queue_free()


func test_volume_keys_ignored_when_slider_not_focused() -> void:
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("master_volume", 0.5)
	_press_all(vp, [KEY_D])
	expect(is_equal_approx(float(panel.draft()["master_volume"]), 0.5), "D does nothing off the volume slider")
	panel.queue_free()


# PLAY-SETTINGS-R03 P03: 첫 ESC 는 변경 취소 (창 유지), 두 번째 ESC 는 버리고 닫기. 길게 누르기 (echo) 는 한 번으로 친다
func test_esc_first_cancels_second_closes() -> void:
	var panel := _panel(1)
	var saved: float = float(SettingsService.saved_values()["master_volume"])
	panel.set_draft_value("master_volume", 0.9 if not is_equal_approx(saved, 0.9) else 0.8)
	panel._unhandled_input(_key(KEY_ESCAPE))
	expect(panel.visible, "first ESC keeps the panel open")
	expect(not panel.is_dirty(), "first ESC restores the saved values")
	expect(is_equal_approx(float(panel.draft()["master_volume"]), saved), "first ESC restores the volume")
	var held := _key(KEY_ESCAPE)
	held.echo = true
	panel._unhandled_input(held)
	expect(panel.visible, "held ESC repeat does not close the panel")
	panel._unhandled_input(_key(KEY_ESCAPE))
	expect(not panel.visible, "second ESC closes the panel")
	panel.queue_free()


func test_esc_state_resets_after_new_change() -> void:
	var panel := _panel(1)
	var saved: float = float(SettingsService.saved_values()["master_volume"])
	panel.set_draft_value("master_volume", 0.9 if not is_equal_approx(saved, 0.9) else 0.8)
	panel._unhandled_input(_key(KEY_ESCAPE))
	panel.set_draft_value("master_volume", 0.7)
	panel._unhandled_input(_key(KEY_ESCAPE))
	expect(panel.visible, "ESC after a new change cancels again instead of closing")
	panel.queue_free()


## ---- COVERAGE-IMPROVE-12 P07: 화면 변경 확인 중 Tab 순환 · 확인 · 되돌리기 (실제 입력) ----

func _cov12_key(keycode: Key, shift := false) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.shift_pressed = shift
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await (Engine.get_main_loop() as SceneTree).process_frame


func _cov12_click(control: Control) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var at := tree.root.get_final_transform() * control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = pressed
		Input.parse_input_event(ev)
	await tree.process_frame
	await tree.process_frame


func test_cov12_screen_confirm_tab_cycles_and_enter_decides() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var svc = tree.root.get_node("SettingsService")
	var old_path: String = svc.path
	var size := tree.root.size
	svc.path = "user://test_settings_cov12.cfg"
	svc.apply_values(SettingsService.defaults())
	tree.root.size = Vector2i(1280, 720)
	var panel := _panel(0)
	await tree.process_frame
	await tree.process_frame
	var on := func(b: Control) -> bool: return tree.root.gui_get_focus_owner() == b
	panel.set_draft_value("display_mode", SettingsService.MODE_FULLSCREEN)
	await _cov12_click(panel._apply_button)
	expect(panel.screen_confirm_pending() and on.call(panel._cancel_button), "the confirmation starts on revert")
	await _cov12_key(KEY_TAB)
	expect(on.call(panel._apply_button), "Tab -> confirm")
	await _cov12_key(KEY_TAB)
	expect(on.call(panel._cancel_button), "Tab wraps to revert")
	await _cov12_key(KEY_TAB, true)
	expect(on.call(panel._apply_button), "Shift+Tab goes back")
	await _cov12_key(KEY_TAB, true)
	expect(on.call(panel._cancel_button), "Shift+Tab wraps")
	var tab_before: int = panel._tab
	await _cov12_click(panel._tab_buttons[1])
	expect(panel._tab == tab_before and panel.screen_confirm_pending(), "a background tab cannot be clicked")

	await _cov12_key(KEY_ENTER)
	expect(not panel.screen_confirm_pending() and svc.display_mode == SettingsService.MODE_WINDOWED, "Enter on revert restores the screen")
	var owner := tree.root.gui_get_focus_owner()
	expect(owner != null and panel.is_ancestor_of(owner), "focus stays inside the settings panel")

	await _cov12_click(panel._apply_button)
	expect(panel.screen_confirm_pending(), "precondition: asked again")
	await _cov12_key(KEY_TAB)
	await _cov12_key(KEY_ENTER)
	expect(not panel.screen_confirm_pending() and svc.saved_values()["display_mode"] == SettingsService.MODE_FULLSCREEN, "Tab then Enter keeps the new screen")
	panel.discard_and_close()
	panel.free()
	svc.apply_values(SettingsService.defaults())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings_cov12.cfg"))
	svc.path = old_path
	tree.root.size = size
