extends "lib.gd"

func node_of(name_: String):
	for n in all_nodes(root):
		var s = n.get_script()
		if s != null and str(s.resource_path).ends_with(name_):
			return n
	return null

func run() -> void:
	var meta = au("MetaService")
	meta.path = "user://m_b3.cfg"
	var st = au("SettingsService")
	st.path = "user://s_b3.cfg"
	var save = au("SaveService")
	save.delete_save()
	# 0084 프롤로그 재생 길이
	var pl = await scene("res://scenes/prologue/prologue.tscn")
	var ended := [""]
	pl.finished.connect(func(r: String) -> void: ended[0] = r)
	var f0 := Engine.get_process_frames() - 30
	await shot("0084_1280")
	var f := 30
	while ended[0] == "" and f < 60 * 40:
		await frames(1); f += 1
	var secs := (Engine.get_process_frames() - f0) / 60.0
	check("0084", ended[0] != "" and secs > 26.0 and secs < 28.5, "played %.1f s then finished(%s)" % [secs, ended[0]])
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	await frames(10)
	var pl2 = await scene("res://scenes/prologue/prologue.tscn")
	await wait(5.0)
	await shot("0084_full")
	print("INFO fullscreen window=", DisplayServer.window_get_size())
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	pl2.free()
	# 0091 새 게임 → 프롤로그 → Space 한 번 → 튜토리얼에 입력이 이어지지 않는다
	save.delete_save()
	meta.path = "user://m_b3_new.cfg"
	meta.reset_all()
	st.clear_prologue_seen() if st.has_method("clear_prologue_seen") else null
	var menu = await scene("res://scenes/main_menu.tscn")
	await wait(1.0)
	menu._start_new_game()
	await wait(2.0)
	print("INFO after new game scene=", current_scene.scene_file_path)
	var down := InputEventKey.new()
	down.keycode = KEY_ENTER; down.physical_keycode = KEY_ENTER; down.pressed = true
	Input.parse_input_event(down)
	await frames(3)
	var up := down.duplicate(); up.pressed = false
	Input.parse_input_event(up)
	await wait(1.5)
	var sc := str(current_scene.scene_file_path)
	var room = current_scene
	var carried: int = au("ItemManager").carried_ids.size()
	check("0091", sc.ends_with("tutorial_storage.tscn") and room._step == 0 and carried == 0 and not room.inventory_open(), "skipped with one Enter -> %s step=%d carried=%d" % [sc.get_file(), room._step if "_step" in room else -1, carried])
	# 0066 첫 대사 직후 조작 가능 · 약 0.8초 뒤 입고
	room.free()
	au("ItemManager").reset_run(); au("DungeonManager").reset_run()
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room); current_scene = room
	var fr := 0
	var x0: Vector2 = Vector2.ZERO
	await frames(1)
	x0 = room.player.position
	var e := InputEventKey.new()
	e.keycode = KEY_A; e.physical_keycode = KEY_A; e.pressed = true
	Input.parse_input_event(e)
	await frames(10)
	var moved: float = x0.x - room.player.position.x
	var items_early: int = room.tutorial_items.size()
	e.pressed = false
	Input.parse_input_event(e)
	while room.tutorial_items.is_empty() and fr < 200:
		await frames(1); fr += 1
	var at := (fr + 11) / 60.0
	check("0066", moved > 3.0 and items_early == 0 and at > 0.6 and at < 1.2, "moved %.0f px in first 10 frames with dialogue up, first intake at %.2f s" % [moved, at])
	# 0486 · 0083 다시 시작 시 중복 없음
	var n0: int = all_nodes(root).size()
	await wait(2.0)
	var guides0: int = all_nodes(root).filter(func(n): return n.name == "skip-tutorial").size()
	room.free()
	await frames(10)
	var left: int = all_nodes(root).filter(func(n): return n.name == "skip-tutorial").size()
	au("ItemManager").reset_run(); au("DungeonManager").reset_run()
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.next_scene = "res://scenes/game/game.tscn"
	root.add_child(room); current_scene = room
	await wait(3.0)
	var again: int = all_nodes(root).filter(func(n): return n.name == "skip-tutorial").size()
	check("0486", guides0 == 1 and left == 0 and again == 1 and room.tutorial_items.size() == 1, "restart: guide nodes %d -> %d -> %d items=%d" % [guides0, left, again, room.tutorial_items.size()])
	# 0083 건너뛰기
	await shot("0083_skipbutton")
	await click_c(room._skip_button)
	await wait(2.0)
	var guide_left: int = all_nodes(root).filter(func(n): return n.name == "skip-tutorial").size()
	check("0083-skip", str(current_scene.scene_file_path).ends_with("game.tscn") and guide_left == 0, "skip -> %s, guide nodes=%d" % [current_scene.scene_file_path.get_file(), guide_left])
	await shot("0083_after")
	# 0484 조작 탭 표시
	current_scene.free()
	au("ItemManager").reset_run(); au("DungeonManager").reset_run()
	menu = await scene("res://scenes/main_menu.tscn")
	await wait(1.0)
	await click_c(menu._rows[5])
	await wait(0.8)
	var p = node_of("settings_panel.gd")
	await key(KEY_TAB, true)
	await key(KEY_TAB, true)
	await wait(0.5)
	await shot("0484_controls")
	print("INFO controls tab=", p.current_tab(), " texts=", texts(p))
	# 0482 정리 전후 배치
	current_scene.free()
	for k in ["auto_sort"]:
		meta.levels[k] = 1
	var g = await scene("res://scenes/game/game.tscn")
	var im = au("ItemManager")
	au("DungeonManager").no_failures = true
	for k in ["herb", "herb", "iron_sword"]:
		var it = g.add_item(load("res://data/items/%s.tres" % k), g.player.position)
		im.try_pick_up(it, it.world_position)
	var s = g.shelves[0]
	g.player.position = Vector2(s.bounds().get_center().x, s.bounds().end.y + 14)
	await wait(0.5)
	await key(KEY_E)
	await wait(0.5)
	await shot("0482_before")
	var before: int = im.carried_ids.size()
	await key(KEY_3)
	await wait(1.5)
	if not g.inventory_open():
		await key(KEY_E)
		await wait(0.5)
	await shot("0482_after")
	check("0482", before >= 2 and im.carried_ids.size() == 0, "auto sort by key 3 with shelf window: bag %d -> %d (captures)" % [before, im.carried_ids.size()])
