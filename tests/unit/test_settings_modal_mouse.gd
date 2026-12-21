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


# SETTINGS-UI-01-R03-R01: 닫기 확인 팝업 제거로 팝업 전용 히트 테스트 (Q01 · Q02 · Q04 · Q05) 는 삭제했다.
# 화면 확인 대기 중 배경 차단은 아래 테스트가 계속 덮는다.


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
