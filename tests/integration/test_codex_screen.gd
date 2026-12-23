# 도감 화면 (0.5.0): 메인 메뉴 · 메뉴에서 열고, 얻은 것은 그림 · 이름, 얻지 않은 것은 "?" 칸 (이름 숨김).
# 방향키로 칸을 고르고 Tab 으로 탭을 바꾼다. 칸을 누르면 오른쪽 카드가 바뀐다
extends TestBase

var tree: SceneTree


func _key(code: int, shift := false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.shift_pressed = shift
	ev.pressed = true
	return ev


func _panel() -> CodexPanel:
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_test.cfg"
	m.reset_all()
	var panel := CodexPanel.new()
	tree.root.add_child(panel)
	return panel


func test_found_items_show_name_and_unknown_items_stay_hidden() -> void:
	var panel := _panel()
	var m = tree.root.get_node("MetaService")
	m.record_item("wooden_sword")
	panel.show_panel()
	await tree.process_frame
	expect(panel._entries.size() == 45, "all 45 item cells, scrolls moved to their own tab (got %d)" % panel._entries.size())
	var sword := -1
	var other := -1
	for k in panel._entries.size():
		if panel._entries[k]["key"] == "wooden_sword":
			sword = k
		elif other < 0:
			other = k
	expect(panel._summary.text.contains("1 / 45"), "summary counts found items: %s" % panel._summary.text)
	panel._select(sword)
	expect(panel._d_name.text == "나무검" and panel._d_icon.texture != null, "found item shows name and icon")
	panel._select(other)
	expect(panel._d_name.text == "???" and panel._d_q.visible, "unknown item keeps its name hidden")
	panel.free()
	m.reset_all()


func test_arrows_move_cells_and_tab_switches_tabs() -> void:
	var panel := _panel()
	panel.show_panel()
	await tree.process_frame
	await tree.process_frame
	expect(panel._sel == 0, "first cell selected")
	panel._input(_key(KEY_RIGHT))
	expect(panel._sel == 1, "→ moves to the next cell (got %d)" % panel._sel)
	panel._input(_key(KEY_TAB))
	expect(panel._tab == 1 and panel._entries.size() == ScrollEffects.EFFECTS.size(), "Tab goes to the scroll tab")
	panel._input(_key(KEY_TAB, true))
	expect(panel._tab == 0, "Shift+Tab goes back")
	panel._set_tab(3)
	expect(panel._entries.size() == 42, "augment tab lists 42 V2.2 augments")
	panel._input(_key(KEY_ESCAPE))
	expect(not panel.visible, "ESC closes the codex")
	panel.free()


func test_learned_skill_counts_as_found_and_click_selects() -> void:
	var panel := _panel()
	var m = tree.root.get_node("MetaService")
	m.levels["speed"] = 1  # 옛 기록 (도감 기록 없이 배운 스킬) 도 찾은 것으로 친다
	panel.show_panel()
	panel._set_tab(2)
	await tree.process_frame
	var k := -1
	for i in panel._entries.size():
		if panel._entries[i]["key"] == "speed":
			k = i
	expect(k >= 0 and panel._entries[k]["got"], "learned skill shows in the codex")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(panel._entries[k]["cell"] as Panel).gui_input.emit(click)
	expect(panel._sel == k and panel._d_name.text == "이동 속도", "clicking a cell selects it (%s)" % panel._d_name.text)
	panel.free()
	m.reset_all()


func test_main_menu_and_pause_menu_open_the_codex() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	menu._codex_button.pressed.emit()
	expect(menu._codex != null and menu._codex.visible, "main menu 도감 opens the codex")
	menu.free()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	var pause = room.get_node("PauseMenu")
	var found := false
	for b in pause.find_children("*", "Button", true, false):
		if b.text == "도감":
			found = true
			b.pressed.emit()
	expect(found and pause._codex != null and pause._codex.visible, "pause menu 도감 opens the codex")
	room.free()
	tree.paused = false
	tree.root.get_node("ItemManager").reset_run()


func test_scroll_tab_fills_only_after_casting() -> void:
	# 주문서 탭: 발동한 효과만 칸에 그림/이름이 보이고, 나머지는 "?"
	var m = tree.root.get_node("MetaService")
	m.codex_scrolls = []
	var panel := _panel()
	panel.show_panel()
	panel._set_tab(1)
	await tree.process_frame
	expect(panel._entries.size() == ScrollEffects.EFFECTS.size(), "one entry per scroll effect")
	expect(not panel._entries[0]["got"], "nothing recorded yet")
	m.record_scroll("speed_x2")
	panel._set_tab(1)
	var got := 0
	for e in panel._entries:
		if e["got"]:
			got += 1
	expect(got == 1 and panel._entries[0]["got"], "casting records the effect (got %d)" % got)
	panel._set_tab(1)
	expect(panel._summary.text.contains("1 / %d" % ScrollEffects.EFFECTS.size()), "summary counts scroll effects: %s" % panel._summary.text)
	var magic = tree.root.get_node("MagicService")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	m.codex_scrolls = []
	var e: Dictionary = magic.cast(rng)
	expect(m.codex_scrolls == [str(e["id"])], "MagicService.cast records the effect it fired")
	panel.free()
	m.codex_scrolls = []
