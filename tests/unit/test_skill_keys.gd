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


## ---- COVERAGE-IMPROVE-10: 초기화 버튼 두 번 누름 (실제 입력 이벤트) ----

func _send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _press_key(keycode: int) -> void:
	for pressed in [true, false]:
		var ev := _key(keycode)
		ev.pressed = pressed
		_send(ev)
	await (Engine.get_main_loop() as SceneTree).process_frame


func _click(control: Control) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var at := tree.root.get_final_transform() * control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_send(move)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = pressed
		_send(ev)
	await tree.process_frame


func _select_reset(panel: SkillPanel) -> void:
	for i in 12:
		if panel._reset_selected:
			return
		await _press_key(KEY_DOWN)


func test_cov10_skill_reset_needs_a_second_confirm_and_never_runs_twice() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var saved := {"path": MetaService.path, "levels": MetaService.levels, "points": MetaService.points, "size": tree.root.size}
	MetaService.path = "user://meta_cov10_skill.cfg"
	var skill: Dictionary = MetaService.SKILLS[0]
	var owned := {str(skill["id"]): 1}
	var spent := int((skill["costs"] as Array)[0])
	MetaService.levels = owned.duplicate()
	MetaService.points = 100
	tree.root.size = Vector2i(1280, 720)
	var panel := SkillPanel.new()
	tree.root.add_child(panel)
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	var state := func() -> Array: return [MetaService.points, MetaService.levels]
	var untouched := [100, owned]

	await _select_reset(panel)
	expect(panel._reset_selected, "keyboard: Down reaches the reset button")
	await _press_key(KEY_ENTER)
	expect(panel._reset_armed and state.call() == untouched, "keyboard: the first Enter only asks")
	await _press_key(KEY_UP)
	expect(not panel._reset_armed and not panel._reset_selected, "keyboard: Up backs out")
	await _select_reset(panel)
	await _press_key(KEY_ENTER)
	expect(panel._reset_armed and state.call() == untouched, "the earlier confirm does not carry over")
	await _press_key(KEY_ESCAPE)
	panel.show_panel()
	await tree.process_frame
	expect(not panel._reset_armed and not panel._reset_selected and state.call() == untouched, "reopening starts clean")

	await _click(panel._reset_button)
	expect(panel._reset_armed and state.call() == untouched, "mouse: the first click only asks")
	await _click(panel._reset_button)
	expect(MetaService.points == 100 + spent - SkillPanel.RESET_FEE and MetaService.levels.is_empty(), "mouse: the second click resets once, got %s" % str(state.call()))
	var after: Array = [MetaService.points, {}]
	await _click(panel._reset_button)
	expect(panel._reset_armed and state.call() == after, "a third click asks again, no second fee")

	panel.show_panel()
	MetaService.levels = owned.duplicate()
	MetaService.points = SkillPanel.RESET_FEE - 1
	await _click(panel._reset_button)
	await _click(panel._reset_button)
	expect(state.call() == [SkillPanel.RESET_FEE - 1, owned] and panel._reset_label.text.contains("모자라요"), "not enough points: nothing changes")

	panel.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meta_cov10_skill.cfg"))
	MetaService.path = saved["path"]
	MetaService.levels = saved["levels"]
	MetaService.points = saved["points"]
	tree.root.size = saved["size"]


## ---- COVERAGE-IMPROVE-12 P09: 뒤로 버튼 연타와 재개방 (실제 입력) ----

func test_cov12_back_button_closes_once_even_when_clicked_repeatedly() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var size := tree.root.size
	tree.root.size = Vector2i(1280, 720)
	var panel := SkillPanel.new()
	tree.root.add_child(panel)
	var closed := [0]
	panel.closed.connect(func() -> void: closed[0] += 1)
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	var at := tree.root.get_final_transform() * panel._back.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_send(move)
	for i in 3:
		for pressed in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.position = at
			ev.global_position = at
			ev.pressed = pressed
			_send(ev)
	await tree.create_timer(0.4).timeout
	expect(not panel.visible and closed[0] == 1, "three quick clicks close once, got %d" % closed[0])
	panel.show_panel()
	await tree.create_timer(0.4).timeout
	expect(panel.visible and closed[0] == 1, "nothing left over closes the reopened panel")
	await _click(panel._back)
	await tree.create_timer(0.4).timeout
	expect(not panel.visible and closed[0] == 2, "the back button works again")
	panel.free()
	tree.root.size = size


## ---- COVERAGE-IMPROVE-16: 스킬 창에서 실제 클릭 · Enter 로 사기 ----

func test_cov16_buy_button_and_enter_spend_points_exactly_once() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var saved := {"path": MetaService.path, "points": MetaService.points, "levels": MetaService.levels,
		"codex": MetaService.codex_skills, "size": tree.root.size}
	MetaService.path = "user://meta_cov16.cfg"
	MetaService.levels = {}
	MetaService.codex_skills = []
	MetaService.points = 100000
	tree.root.size = Vector2i(1280, 720)
	var panel := SkillPanel.new()
	tree.root.add_child(panel)
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	var id: String = panel._sel_id
	var cost: int = MetaService.next_cost(id)
	expect(MetaService.can_upgrade(id) and cost > 0, "precondition: %s can be bought" % id)
	await _click(panel._buy)
	expect(MetaService.level(id) == 1 and MetaService.points == 100000 - cost, "one click buys one level: lv %d, spent %d" % [MetaService.level(id), 100000 - MetaService.points])
	id = panel._sel_id
	var level: int = MetaService.level(id)
	var points := MetaService.points
	expect(MetaService.can_upgrade(id), "precondition: the selected skill can be raised again")
	cost = MetaService.next_cost(id)
	await _press_key(KEY_ENTER)
	expect(MetaService.level(id) == level + 1 and MetaService.points == points - cost, "one Enter buys one level")
	MetaService.points = 0
	panel.refresh()
	var levels := MetaService.levels.duplicate(true)
	await _click(panel._buy)
	await _press_key(KEY_ENTER)
	expect(panel._buy.disabled and MetaService.levels == levels and MetaService.points == 0, "without points nothing is bought")
	panel.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meta_cov16.cfg"))
	MetaService.path = saved["path"]
	MetaService.points = saved["points"]
	MetaService.levels = saved["levels"]
	MetaService.codex_skills = saved["codex"]
	tree.root.size = saved["size"]


## ---- IMPROVE-29: 방향키 이동 (← ↑ · 경계 · 도달) 과 마우스 전환 (실제 입력) ----

func _imp29_panel(levels: Dictionary, points: int) -> SkillPanel:
	MetaService.path = "user://meta_imp29.cfg"
	MetaService.levels = levels
	MetaService.codex_skills = []
	MetaService.points = points
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.size = Vector2i(1280, 720)
	var panel := SkillPanel.new()
	tree.root.add_child(panel)
	panel.show_panel()
	return panel


func _imp29_snap() -> Dictionary:
	return {"path": MetaService.path, "points": MetaService.points, "levels": MetaService.levels,
		"codex": MetaService.codex_skills, "size": (Engine.get_main_loop() as SceneTree).root.size}


func _imp29_restore(saved: Dictionary, panel: SkillPanel) -> void:
	panel.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meta_imp29.cfg"))
	MetaService.path = saved["path"]
	MetaService.points = saved["points"]
	MetaService.levels = saved["levels"]
	MetaService.codex_skills = saved["codex"]
	(Engine.get_main_loop() as SceneTree).root.size = saved["size"]


func _all_revealed() -> Dictionary:
	var out := {}
	for s in MetaService.SKILLS:
		out[str(s["id"])] = 1
	return out


func test_imp29_arrows_go_the_way_they_point_reach_every_skill_and_buy_nothing() -> void:
	var saved := _imp29_snap()
	# 공개 규칙상 숨은 스킬은 방향키로 갈 수 없으므로, 모든 스킬을 공개한 상태에서 도달 범위를 본다
	var panel := _imp29_panel(_all_revealed(), 100)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var dirs := {KEY_LEFT: Vector2.LEFT, KEY_UP: Vector2.UP, KEY_RIGHT: Vector2.RIGHT, KEY_DOWN: Vector2.DOWN}
	var seen := [panel._sel_id]
	var wrong: Array = []
	var i := 0
	while i < seen.size():
		for key in dirs:
			var from: String = seen[i]
			panel._sel_id = from
			panel._reset_selected = false
			panel.refresh()
			await _press_key(key)
			var to: String = panel._sel_id
			if to != from and ((SkillPanel.POS[to] as Vector2) - (SkillPanel.POS[from] as Vector2)).dot(dirs[key]) <= 0.0:
				wrong.append([from, key, to])
			if not (to in seen):
				seen.append(to)
		i += 1
	expect(wrong.is_empty(), "no arrow moves the other way: " + str(wrong))
	expect(seen.size() == MetaService.SKILLS.size(), "every skill is reachable with the arrows (%d of %d)" % [seen.size(), MetaService.SKILLS.size()])
	panel._sel_id = "reroll_free"
	panel._reset_selected = false
	panel.refresh()
	for key in [KEY_LEFT, KEY_UP]:
		for n in 10:
			await _press_key(key)
		var edge: String = panel._sel_id
		await _press_key(key)
		expect(panel._sel_id == edge and not panel._reset_selected, "holding on at the edge stays on %s" % edge)
	expect(MetaService.levels == _all_revealed() and MetaService.points == 100, "moving buys nothing")
	_imp29_restore(saved, panel)


func test_imp29_mouse_then_keys_buys_only_the_highlighted_skill() -> void:
	var saved := _imp29_snap()
	var panel := _imp29_panel({"sp_gain": 1}, 100)
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	await tree.process_frame
	await _click(panel._nodes["speed"])
	expect(panel._sel_id == "speed" and MetaService.level("speed") == 0 and MetaService.points == 100, "a click on a book only selects it")
	await _press_key(KEY_LEFT)
	expect(panel._sel_id == "auto_pick", "the arrow starts from the clicked book, got " + panel._sel_id)
	var cost: int = MetaService.next_cost("auto_pick")
	await _press_key(KEY_ENTER)
	expect(MetaService.levels == {"sp_gain": 1, "auto_pick": 1} and MetaService.points == 100 - cost, "Enter buys the highlighted one only: %s" % str(MetaService.levels))
	await _select_reset(panel)
	expect(panel._reset_selected, "precondition: the reset button is highlighted")
	await _press_key(KEY_ENTER)
	expect(panel._reset_armed, "precondition: the reset waits for a second confirm")
	await _click(panel._nodes["fail_limit"])
	expect(not panel._reset_selected and panel._sel_id == "fail_limit", "a click leaves the reset button")
	var points := MetaService.points
	cost = MetaService.next_cost("fail_limit")
	await _press_key(KEY_ENTER)
	expect(MetaService.level("fail_limit") == 1 and MetaService.level("auto_pick") == 1 and MetaService.points == points - cost, "that Enter buys the clicked skill and does not reset")
	_imp29_restore(saved, panel)
