# 설정창 확인 모달 마우스 격리 (PLAY-FIX-02-P02-R02): 확인 · 화면 확인 중 배경 설정은 마우스로도 조작되지 않는다.
# 헤드리스 하네스는 마우스 클릭을 GUI 까지 주입하지 못하므로 (단순 Button 도 미발화 확인),
# GUI 와 같은 규칙 (위에서부터 가시 · 마우스 필터 · 영역 포함) 의 히트 테스트와 상태 (editable · 가시) 로 검증한다.
# 실제 마우스 검수는 TEST.md HUMAN_REQUIRED 로 이관한다.
extends TestBase


func _panel(tab: int) -> SettingsPanel:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	if tab != 0:
		panel.next_tab(tab)
	panel.focused_tab_first().grab_focus()
	return panel


## 점을 덮는 가장 위 컨트롤 (GUI 히트 테스트와 같은 규칙: 보이고, 마우스 필터가 IGNORE 가 아니고, 영역 안)
func _top_at(node: Node, pos: Vector2) -> Control:
	var kids := node.get_children()
	kids.reverse()
	for c in kids:
		if c is Control and (c as Control).visible:
			var inner := _top_at(c, pos)
			if inner != null:
				return inner
			var ctl := c as Control
			if ctl.mouse_filter != Control.MOUSE_FILTER_IGNORE and ctl.get_global_rect().has_point(pos):
				return ctl
	return null


func _hit(panel: SettingsPanel, target: Control) -> Control:
	return _top_at(panel._stage, target.get_global_rect().get_center())


func _is_hit_on(panel: SettingsPanel, target: Control) -> bool:
	var hit := _hit(panel, target)
	return hit == target or (hit != null and target.is_ancestor_of(hit))


func _modal_on(panel: SettingsPanel) -> void:
	panel.set_draft_value("max_fps", 30)
	panel.request_close()


func test_modal_blocks_background_tab_hit() -> void:
	# Q01: 닫기 확인 중 배경 탭 위의 마우스 입력은 탭에 닿지 않는다
	var panel := _panel(0)
	_modal_on(panel)
	expect(panel.confirm_visible(), "modal shown")
	expect(not _is_hit_on(panel, panel._tab_buttons[1]), "background tab is not hit during modal")
	panel.discard_and_close()
	panel.queue_free()


func test_modal_blocks_background_controls_hit() -> void:
	# Q01: 배경 VSync · FPS · 드롭다운도 히트 대상이 아니다
	var panel := _panel(0)
	_modal_on(panel)
	for b in [panel._vsync_on, panel._vsync_off, panel._fps_buttons[0], panel._display_mode, panel._language]:
		expect(not _is_hit_on(panel, b), "background control %s not hit during modal" % b.name)
	panel.discard_and_close()
	panel.queue_free()


func test_modal_blocks_slider_hit_and_editing() -> void:
	# Q02: 모달 중 슬라이더는 히트 대상이 아니고 편집 불가, 종료 때 다시 편집 가능
	var panel := _panel(1)
	var slider: HSlider = panel._sliders["master_volume"]
	_modal_on(panel)
	expect(not _is_hit_on(panel, slider), "slider not hit during modal")
	expect(not slider.editable, "slider not editable during modal")
	panel.discard_and_close()
	panel.queue_free()


func test_modal_bottom_button_hit_and_works() -> void:
	# Q04: 모달의 하단 버튼은 히트 대상이고 누르면 기존 동작을 한다
	var panel := _panel(0)
	_modal_on(panel)
	expect(_hit(panel, panel._reset_button) == panel._reset_button, "modal 돌아가기 is the hit target")
	expect(_hit(panel, panel._cancel_button) == panel._cancel_button, "modal 버리고 닫기 is the hit target")
	panel._reset_button.pressed.emit()
	expect(not panel.confirm_visible(), "modal 돌아가기 closes the modal")
	panel.discard_and_close()
	panel.queue_free()


func test_input_unblocked_after_modal_closes() -> void:
	# Q05 · Q06: 모달 종료 후 배경 히트 · 슬라이더 편집이 다시 된다
	var panel := _panel(1)
	_modal_on(panel)
	panel._reset_button.pressed.emit()
	expect(not panel.confirm_visible(), "modal closed")
	expect(_is_hit_on(panel, panel._tab_buttons[2]), "background tab is hit again after modal closes")
	var slider: HSlider = panel._sliders["master_volume"]
	expect(slider.editable, "slider editable again after modal closes")
	panel.discard_and_close()
	panel.queue_free()


func test_screen_wait_blocks_background_hit() -> void:
	# Q03: 화면 확인 대기 중 배경 탭은 히트 대상이 아니고, 대기 상태는 그대로 남는다
	var panel := _panel(0)
	panel._begin_screen_wait()
	expect(panel.screen_confirm_pending(), "screen confirm pending")
	expect(not _is_hit_on(panel, panel._tab_buttons[1]), "background tab not hit during screen confirm")
	expect(panel.screen_confirm_pending(), "screen confirm still pending")
	panel._reject_screen(false)
	panel.discard_and_close()
	panel.queue_free()
