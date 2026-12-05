# 스킬 화면: ESC 로 닫힌다. 스킬 초기화는 단축키 (R) 없이 버튼을 직접 골라 두 번 눌러야 한다 (2026-12-05)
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


func test_skill_reset_has_no_shortcut_and_needs_two_selections() -> void:
	expect(not InputMap.has_action("skill_reset"), "no skill_reset shortcut action")
	expect(InputMap.has_action("ui_cancel"), "ui_cancel action exists")
	var root: Window = Engine.get_main_loop().root
	var panel := SkillPanel.new()
	root.add_child(panel)
	panel.show_panel()
	var pts: int = MetaService.points
	panel._input(_key(KEY_R))
	expect(not panel._reset_armed, "R does nothing on the skill screen")
	panel._on_reset_pressed()
	expect(panel._reset_armed, "first press of the reset button only asks to confirm")
	expect(MetaService.points == pts, "nothing reset after one press")
	panel._reset_armed = false
	panel.queue_free()
