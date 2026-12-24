# 스킬 화면을 열면 메인 메뉴 버튼의 포커스가 남지 않는다 (←→ 가 메뉴 하이라이트를 옮기던 버그, 2026-12-02)
extends TestBase


func test_showing_skill_panel_releases_menu_focus() -> void:
	var btn := Button.new()
	Engine.get_main_loop().root.add_child(btn)
	btn.grab_focus()
	expect(btn.has_focus(), "menu button has focus before the panel opens")
	var panel := SkillPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	expect(not btn.has_focus(), "menu button loses focus when the skill panel opens")
	expect(Engine.get_main_loop().root.get_viewport().gui_get_focus_owner() == null, "no control keeps focus inside the menu")
	panel.queue_free()
	btn.queue_free()


func test_arrows_move_skill_selection_even_with_menu_button_focused() -> void:
	# 메인 메뉴 버튼에 포커스가 있어도 스킬 화면의 ←→ 는 스킬 칸만 움직인다 (2026-12-02)
	var root: Window = Engine.get_main_loop().root
	var btn := Button.new()
	root.add_child(btn)
	btn.grab_focus()
	# 신규 상태에서는 루트만 보인다. 방향키 이동을 보려면 루트를 습득한 상태로 둔다
	var saved_levels: Dictionary = MetaService.levels.duplicate(true)
	MetaService.levels = {"sp_gain": 1}
	var panel := SkillPanel.new()
	root.add_child(panel)
	panel.show_panel()
	var before: String = panel._sel_id
	var ev := InputEventKey.new()
	ev.keycode = KEY_RIGHT
	ev.physical_keycode = KEY_RIGHT
	ev.pressed = true
	panel._input(ev)
	expect(panel._sel_id != before, "RIGHT moves the skill selection (was %s)" % before)
	expect(not btn.has_focus(), "menu button does not keep focus after the panel opens")
	panel.queue_free()
	btn.queue_free()
	MetaService.levels = saved_levels
