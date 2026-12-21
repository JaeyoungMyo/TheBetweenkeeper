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


func test_modal_tab_stays_inside_bottom_buttons() -> void:
	# Q04: 확인 모달 중 순 · 역방향 Tab 은 하단 버튼 밖 (배경 설정창) 으로 나가지 않는다
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("max_fps", 30)
	panel.request_close()
	expect(panel.confirm_visible(), "confirm modal is shown")
	var bottom: Array = [panel._reset_button, panel._cancel_button, panel._apply_button]
	var escaped := 0
	for i in 12:
		_press_all(vp, [KEY_TAB])
		if not bottom.has(vp.gui_get_focus_owner()):
			escaped += 1
	for i in 12:
		vp.push_input(_key(KEY_TAB, true))
		if not bottom.has(vp.gui_get_focus_owner()):
			escaped += 1
	expect(escaped == 0, "Tab and Shift+Tab stay on modal buttons (escaped=%d)" % escaped)
	expect(panel.confirm_visible(), "modal still shown after Tab presses")
	panel.discard_and_close()
	panel.queue_free()


func test_modal_restores_focus_after_dismiss() -> void:
	# Q05 · P03: 확인 모달을 돌아가기로 닫으면 모달 진입 전 포커스 대상으로 돌아간다
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel._display_mode.grab_focus()
	panel.set_draft_value("max_fps", 30)
	panel.request_close()
	expect(panel._is_bottom_button(vp.gui_get_focus_owner()), "focus moved into the modal on entry")
	panel.request_close()
	expect(not panel.confirm_visible(), "second close dismisses the modal")
	expect(vp.gui_get_focus_owner() == panel._display_mode, "focus restored to the pre-modal control")
	panel.discard_and_close()
	panel.queue_free()


func test_modal_restore_falls_back_when_target_locked() -> void:
	# P03 대체: 모달 진입 전 포커스 대상이 잠긴 FPS 버튼이면 유효한 탭 첫 항목으로 복구한다
	var panel := _panel(0)
	var vp := panel.get_viewport()
	panel.set_draft_value("vsync", false)
	panel._fps_buttons[0].grab_focus()
	panel.set_draft_value("max_fps", 60)
	panel.request_close()
	panel._fps_buttons[0].disabled = true
	panel._fps_buttons[0].focus_mode = Control.FOCUS_NONE
	panel.request_close()
	expect(vp.gui_get_focus_owner() == panel.focused_tab_first(), "invalid pre-modal target falls back to the tab's first control")
	panel.discard_and_close()
	panel.queue_free()


# PLAY-SETTINGS-R03 P01: 음량 조절 항목 포커스 중 A·D·좌우 방향키로 5씩 조절 (0~100)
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
