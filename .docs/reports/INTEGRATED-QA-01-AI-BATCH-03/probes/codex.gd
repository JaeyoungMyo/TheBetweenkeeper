extends "lib.gd"
var menu

func tree_find(script_name: String):
	for n in all_nodes(root):
		var s = n.get_script()
		if s != null and str(s.resource_path).ends_with(script_name):
			return n
	return null

func run() -> void:
	var meta = au("MetaService")
	meta.path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	menu = await scene("res://scenes/main_menu.tscn")
	await wait(1.0)
	meta.points = 200
	# 스킬 화면
	await click_c(menu._rows[2])
	await wait(1.0)
	var sp = tree_find("skill_panel.gd")
	check("0178-open", sp != null and sp.visible, "skill screen opens from the menu")
	await shot("0178_skill")
	print("INFO visible nodes=", sp._nodes.keys().filter(func(k): return sp._nodes[k].is_visible_in_tree()))
	sp._sel_id = ""
	await click(sp._nodes["sp_gain"].get_global_rect().get_center())
	await wait(0.6)
	var sel: String = sp._sel_id
	var p0: int = meta.points
	var l0: int = meta.level("sp_gain")
	await key(KEY_ENTER)
	await wait(1.2)
	check("0178-enter", sel == "sp_gain" and meta.level("sp_gain") == l0 + 1 and meta.points < p0, "selected=%s Enter: level %d->%d points %d->%d detail='%s'" % [sel, l0, meta.level("sp_gain"), p0, meta.points, sp._d_name.text])
	await shot("0178_bought")
	# 선행 없으면 잠김
	var p1: int = meta.points
	var can: bool = meta.level("shelf_skill") == 0
	var vis: bool = sp._nodes["slot_skill"].is_visible_in_tree()
	if vis:
		await click(sp._nodes["slot_skill"].get_global_rect().get_center())
		await wait(0.4)
		await key(KEY_ENTER)
		await wait(0.4)
	check("0178-locked", meta.level("slot_skill") == 0 and meta.points == p1, "node without prerequisite (visible=%s, sel=%s state='%s') cannot be bought" % [vis, sp._sel_id, sp._d_state.text])
	await shot("0178_locked")
	check("0183", sp._nodes.size() == 26 or sp._nodes.size() == 25, "nodes=%d" % sp._nodes.size())
	# 선행 조건 기록
	for pair in [["find_same", "pickup_skill"], ["time_bonus", "bag_skill"]]:
		for k in meta.levels.keys():
			meta.levels.erase(k)
		meta.points = 999
		var before: bool = meta.upgrade(pair[0])
		meta.upgrade("sp_gain")
		if pair[1] != "sp_gain":
			meta.upgrade(pair[1])
		var after: bool = meta.upgrade(pair[0])
		check("0179-" + pair[0], not before and after, "locked until %s: before=%s after=%s" % [pair[1], before, after])
	await key(KEY_ESCAPE)
	await wait(0.6)
	# 도감
	await click_c(menu._rows[3])
	await wait(0.8)
	var cx = tree_find("codex_panel.gd")
	check("codex-open", cx != null and cx.visible, "codex opens")
	await shot("codex_items")
	var s0: int = cx._sel
	await key(KEY_DOWN)
	var s1: int = cx._sel
	await key(KEY_UP)
	var s2: int = cx._sel
	await key(KEY_RIGHT)
	var s3: int = cx._sel
	check("0306-arrows", s1 != s0 and s2 == s0 and s3 == s2 + 1, "selection %d down %d up %d right %d" % [s0, s1, s2, s3])
	await key(KEY_P)
	var after_p: bool = cx.visible
	await key(KEY_ESCAPE)
	await wait(0.4)
	check("0306-esc", not cx.visible, "ESC closes; still open after P=%s" % after_p)
	await click_c(menu._rows[3])
	await wait(0.8)
	var tabs := []
	for i in 6:
		tabs.append(cx._tab)
		await key(KEY_TAB)
	print("INFO tabs via Tab=", tabs, " titles=", cx._tab_buttons.map(func(b): return b.text))
	await click_c(cx._tab_buttons[cx._tab_buttons.size() - 1])
	await wait(0.6)
	check("0476-tabclick", cx._tab == cx._tab_buttons.size() - 1, "mouse click switches tab to %d" % cx._tab)
	await shot("0479_endings_locked")
	var t: Array = texts(cx)
	var secret := []
	var d: Dictionary = EndingCodex.texts()
	print("INFO ending texts keys=", d.keys())
	check("0479", cx._d_name.text.contains("?") or cx._d_q.visible, "locked ending detail: name='%s' q_visible=%s icon_visible=%s labels=%s" % [cx._d_name.text, cx._d_q.visible, cx._d_icon.visible, str(t).substr(0, 500)])
	# 스크롤 (아이템 탭)
	await click_c(cx._tab_buttons[0])
	await wait(0.4)
	var y0: int = cx._scroll.scroll_vertical
	for i in 8:
		await click(cx._scroll.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	var y1: int = cx._scroll.scroll_vertical
	print("INFO scroll %d -> %d max=%s" % [y0, y1, str(cx._scroll.get_v_scroll_bar().max_value - cx._scroll.size.y)])
	await shot("0476_scrolled")
	# 해상도
	for res in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1280, 960), Vector2i(2560, 1080)]:
		DisplayServer.window_set_size(res)
		await frames(20)
		await shot("0477_%dx%d" % [res.x, res.y])
		print("INFO res %s window=%s view=%s back_rect=%s" % [res, DisplayServer.window_get_size(), root.get_visible_rect().size, cx._back_btn.get_global_rect()])
