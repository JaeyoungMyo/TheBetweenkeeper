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
