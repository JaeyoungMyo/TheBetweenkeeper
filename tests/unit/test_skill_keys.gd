# 스킬 화면: ESC 로 닫힌다, R (skill_reset) 키 액션은 메인 메뉴에서도 등록되어 있다 (2026-12-03)
extends TestBase


func _key(keycode: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	return ev


func test_escape_closes_skill_panel() -> void:
	var root: Window = Engine.get_main_loop().root
	var panel := SkillPanel.new()
	root.add_child(panel)
	panel.show_panel()
	expect(panel.visible, "skill panel is open before ESC")
	var ev := _key(KEY_ESCAPE)
	ev.keycode = KEY_ESCAPE
	panel._input(ev)
	expect(not panel.visible, "ESC closes the skill panel")
	panel.queue_free()


func test_skill_reset_action_registered_without_game_scene() -> void:
	expect(InputMap.has_action("skill_reset"), "skill_reset action exists on the main menu (KeyboardOnly registers it)")
	expect(InputMap.has_action("ui_cancel"), "ui_cancel action exists")
