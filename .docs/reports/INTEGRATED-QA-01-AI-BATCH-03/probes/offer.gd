extends "lib.gd"
var room
var ec
var dm
var gr
var done_calls := 0

func open_offer(no: int) -> void:
	dm.start_dungeon(no)
	dm.flow.begin_sleep()
	ec.v22_mark_pending(no)
	room.growth.open_run_end(func() -> void: done_calls += 1)
	await frames(20)
	gr = room.growth

func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	room = await scene("res://scenes/game/game.tscn")
	ec = au("EconomyManager"); dm = au("DungeonManager")
	dm.no_failures = true
	var im = au("ItemManager")
	await open_offer(1)
	var t_ui = room.get_node("DungeonUi")
	check("0144-open", gr._open and gr._cards.size() == 3, "offer at dungeon end: cards=%d" % gr._cards.size())
	await shot("0144_offer")
	# 0147 진행 정지
	var bt: float = t_ui._battle_timer
	var sl: float = dm.flow.sleep_left
	var n: int = im.items.size()
	await wait(3.0)
	check("0147", paused and t_ui._battle_timer == bt and dm.flow.sleep_left == sl and im.items.size() == n, "paused=%s sleep %.1f->%.1f items %d->%d" % [paused, sl, dm.flow.sleep_left, n, im.items.size()])
	# 0145 hover
	var s0: int = gr._sel
	await move(gr._cards[2].get_global_rect().get_center())
	var h2: int = gr._sel
	await move(gr._cards[0].get_global_rect().get_center())
	check("0145", h2 == 2 and gr._sel == 0, "hover selects card: start %d -> %d -> %d" % [s0, h2, gr._sel])
	await shot("0145_hover")
	# 0144 R 리롤 · ESC
	var ids0: Array = ec.v22.offer_ids.duplicate()
	ec.run_sp = 100
	await key(KEY_R)
	await frames(10)
	check("0144-reroll", ec.v22.offer_ids != ids0, "R rerolls %s -> %s (SP 100 -> %d)" % [ids0, ec.v22.offer_ids, ec.run_sp])
	await key(KEY_ESCAPE)
	var pm = room.get_node("PauseMenu")
	check("0144-esc", gr._open and gr._skip_armed and not pm._overlay.visible, "first ESC asks to skip (offer stays, pause menu not opened)")
	await shot("0144_esc")
	await key(KEY_RIGHT)
	# 고르기 = 즉시 적용
	var pick: String = ec.v22.offer_ids[gr._sel]
	await click_c(gr._cards[gr._sel])
	await frames(10)
	check("0149", not gr._open and done_calls == 1 and ec.augments.get(pick, 0) == 1 and pick in ec.held_ids(), "clicked %s -> held=%s, window closed" % [pick, ec.held_ids()])
	check("0144-closed", not paused, "game resumes")
	# 0169 보유 증강 확인
	var hud_texts: Array = texts(room)
	await key(KEY_ESCAPE)
	await frames(10)
	var name_: String = str(ec._find(pick).get("name", pick))
	print("INFO picked name=", name_, " pause texts=", texts(room.get_node("PauseMenu")))
	await shot("0169_pause")
	await key(KEY_ESCAPE)
	# 0163 · 0164 긴 설명 줄바꿈 (모든 증강을 3개씩 카드로 그려 캡처)
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments_v22.json"))
	if all.size() == 0:
		all = []
	print("INFO augment count=", all.size())
	all.sort_custom(func(a, b): return str(a["desc"]).length() > str(b["desc"]).length())
	await open_offer(2)
	var long_ids := []
	for a in all.slice(0, 3):
		long_ids.append(a["id"])
	ec.offers = long_ids.map(func(i): return all.filter(func(a): return a["id"] == i)[0])
	gr._rebuild()
	await frames(10)
	var bad := []
	for l in all_nodes(gr._offer_canvas):
		if (l is Label or l is RichTextLabel) and l.is_visible_in_tree() and l.size.y > 0:
			var need: float = l.get_minimum_size().y if l is Label else float(l.get_content_height())
			if l is Label and l.get_line_count() > l.get_visible_line_count():
				bad.append(l.text)
			elif l is RichTextLabel and need > l.size.y + 1.0:
				bad.append(l.get_parsed_text())
	check("0164", bad.is_empty(), "longest descriptions %s clipped=%s" % [long_ids, bad])
	await shot("0164_long")
	# 0170 해상도
	for res in [Vector2i(1280, 720), Vector2i(1280, 960), Vector2i(2560, 1080)]:
		DisplayServer.window_set_size(res)
		await frames(20)
		var rects: Array = gr._cards.map(func(c): return c.get_global_rect())
		var inside: bool = rects.all(func(r): return Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(r))
		check("0170-%dx%d" % [res.x, res.y], inside, "cards inside the view: %s view=%s" % [rects, root.get_visible_rect().size])
		await shot("0170_%dx%d" % [res.x, res.y])
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await frames(10)
	# 0161 새 판은 보유 0
	gr.close()
	ec.augments = {pick: 1}
	ec.reset_run()
	check("0161", ec.augments.is_empty() and ec.held_ids().is_empty(), "after run reset held=%s" % [ec.held_ids()])
