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
