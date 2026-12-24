# OBS-P04: 살 스킬이 없을 때 스킬 창의 "뒤로" 에 포커스가 있으면 Enter 로 닫혀야 한다 (Esc 와 같다)
extends TestBase

var tree: SceneTree


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func test_enter_on_back_closes_when_nothing_is_buyable() -> void:
	var saved_points: int = MetaService.points
	var saved_levels: Dictionary = MetaService.levels.duplicate(true)
	MetaService.points = 0
	MetaService.levels = {}
	var panel := SkillPanel.new()
	tree.root.add_child(panel)
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	expect(panel._back.has_focus(), "no buyable skill: focus starts on back")
	var closed := [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	await _key(KEY_ENTER)
	for i in 120:  # 뒤로 버튼의 눌림 애니메이션이 끝날 때까지 기다린다
		if not panel.visible:
			break
		await tree.process_frame
	expect(closed[0] and not panel.visible, "Enter on the focused back button closes the skill panel")
	expect(MetaService.points == 0, "no skill was bought")
	panel.free()
	MetaService.points = saved_points
	MetaService.levels = saved_levels
