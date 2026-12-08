# 환생 스킬 (액티브): 대시 쿨타임, 같은 아이템 찾기 강조, 환생 확인 (첫 번째 누름은 판을 끝내지 않는다)
extends TestBase

var tree: SceneTree


func _room():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_test.cfg"
	m.reset_all()
	m.bank(20, randi() + 1)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_dash_needs_skill_and_has_cooldown() -> void:
	var room = _room()
	await tree.process_frame
	expect(not room.player.try_dash(), "no dash before buying the skill")
	MetaService.levels["sp_gain"] = 1  # 획득 SP 증가 (트리 루트) 를 먼저 찍은 상태
	for id in ["sp_gain", "speed"]:
		MetaService.levels[id] = 1  # 선행 체인 (트리 루트부터)
	MetaService.upgrade("dash")
	expect(room.player.try_dash(), "dash works after buying")
	expect(not room.player.try_dash(), "second dash is blocked during cooldown")
	expect(room.player.dash_wait() > 0.0, "cooldown is running (%.2f)" % room.player.dash_wait())
	room.free()
	MetaService.reset_all()


func test_find_same_highlights_floor_items_of_carried_kind() -> void:
	var room = _room()
	await tree.process_frame
	MetaService.upgrade("dash")
	MetaService.upgrade("find_same")
	var im = tree.root.get_node("ItemManager")
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	var twin = room.add_item(load("res://data/items/%s.tres" % held.data.item_id), Vector2(560, 420))
	room.find_same()
	expect(room._find_views.size() == 1, "one matching item on the floor is highlighted (got %d)" % room._find_views.size())
	expect(room._find_views[0].item == twin, "the highlighted item is the matching one")
	expect(room._find_views[0].modulate != Color.WHITE, "highlight color applied")
	room._clear_find_highlight()
	expect(twin != null and room._find_views.is_empty(), "highlight clears")
	room.free()
	MetaService.reset_all()


func test_rebirth_needs_two_presses_and_does_not_end_run_on_first() -> void:
	var room = _room()
	await tree.process_frame
	var pause = room.get_node("PauseMenu")
	pause._on_rebirth_pressed()
	expect(MetaService.rebirths == 0, "first press does not rebirth")
	# 던전 1 에서는 환생할 수 없다 (던전 2 에 도달한 뒤부터)
	expect(not pause._rebirth_armed and not pause.rebirth_allowed(), "rebirth is locked before dungeon 2")
	room.free()
	MetaService.reset_all()


func test_skill_panel_focuses_a_usable_button_and_closes_with_signal() -> void:
	# B6: 쓸 수 있는 스킬이 없으면 뒤로에 포커스, 닫으면 closed 신호
	var m = _room()
	MetaService.reset_all()
	var panel = SkillPanel.new()
	tree.root.add_child(panel)
	await tree.process_frame
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	expect(panel._back.has_focus(), "no usable skill: focus goes to back")
	var closed := [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	panel._close()
	expect(closed[0] and not panel.visible, "closing emits closed and hides the panel")
	panel.free()
	m.free()


func test_active_skill_bar_bottom_right_with_keys_and_cooldown() -> void:
	# 액티브 스킬 칸: 배운 스킬만 오른쪽 아래에 보이고, 단축키 · 쿨타임을 보여 준다
	var room = _room()
	await tree.process_frame
	var bar: ActiveSkillBar = room.skill_bar
	bar.refresh()
	expect(not bar.slot_of("dash").visible and not bar.slot_of("find_same").visible, "no slot before learning")
	for id in ["sp_gain", "speed"]:
		MetaService.levels[id] = 1
	MetaService.levels["dash"] = 1
	MetaService.levels["find_same"] = 1
	bar.refresh()
	var d: ActiveSkillSlot = bar.slot_of("dash")
	var f: ActiveSkillSlot = bar.slot_of("find_same")
	expect(d.visible and f.visible, "both learned skills shown")
	var fr := f.get_global_rect()
	expect(fr.end.x <= 1280.0 and fr.end.x > 1200.0 and fr.end.y <= 720.0 and fr.position.y > 600.0, "slots sit at the bottom right: %s" % fr)
	expect(d.get_global_rect().end.x < fr.position.x, "dash left of find_same")
	expect(d.key_text() == "Shift" and f.key_text() == "1", "key labels: %s / %s" % [d.key_text(), f.key_text()])
	expect(f.ready_to_use(), "ready before use")
	room.use_active_skill("find_same")
	bar.refresh()
	expect(not f.ready_to_use() and f.left > 0.0, "cooldown shown after use (%.1f)" % f.left)
	room.free()
	MetaService.reset_all()


func test_click_on_skill_slot_uses_skill_and_passes_keyboard_only() -> void:
	# 게임 중 마우스는 막지만 스킬 칸 위의 클릭은 통과하고, 누르면 그 스킬을 쓴다
	var room = _room()
	await tree.process_frame
	for id in ["sp_gain", "speed", "dash", "find_same"]:
		MetaService.levels[id] = 1
	var bar: ActiveSkillBar = room.skill_bar
	bar.refresh()
	var f: ActiveSkillSlot = bar.slot_of("find_same")
	var center := f.get_global_rect().get_center()
	expect(KeyboardOnly._in_click_zone(center), "click on the skill slot passes the mouse block")
	expect(not KeyboardOnly._in_click_zone(Vector2(640, 300)), "click on the map is still blocked")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	f._gui_input(ev)
	expect(room._find_cd > 0.0, "clicking find_same slot uses the skill (cooldown %.1f)" % room._find_cd)
	var dash: ActiveSkillSlot = bar.slot_of("dash")
	dash._gui_input(ev)
	expect(room.player.dash_wait() > 0.0, "clicking dash slot dashes (cooldown %.1f)" % room.player.dash_wait())
	room.free()
	expect(not KeyboardOnly._in_click_zone(center), "zone removed with the room")
	MetaService.reset_all()
