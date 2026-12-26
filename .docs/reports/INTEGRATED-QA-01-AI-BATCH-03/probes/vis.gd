extends "lib.gd"
func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room); current_scene = room
	await wait(1.2)
	# 0060 · 0064 무진행 힌트 시간 · 링 위치 (실제 게임 시간)
	var f := 0
	var ring_at := -1.0
	var arrow_at := -1.0
	room._idle = 0.0
	while f < 60 * 12 and arrow_at < 0.0:
		await frames(1); f += 1
		if ring_at < 0.0 and room._target_ring != null and room._target_ring.visible:
			ring_at = f / 60.0
		if room._target_arrow != null and room._target_arrow.visible:
			arrow_at = f / 60.0
	var item = room.views.values()[0]
	var item_screen: Vector2 = item.get_global_transform_with_canvas().origin
	var ring_center: Vector2 = room._target_ring.get_global_rect().get_center() if room._target_ring != null else Vector2.ZERO
	await shot("0064_ring")
	check("0064-ring", ring_at > 0.0 and ring_center.distance_to(item_screen) < 16.0, "ring at %.1f s, centre %s vs item %s" % [ring_at, ring_center, item_screen])
	check("0060", ring_at > 5.5 and ring_at < 6.6 and arrow_at > 8.5 and arrow_at < 9.6, "ring %.1f s, arrow %.1f s" % [ring_at, arrow_at])
	room._idle = 0.0
	await frames(5)
	await key(KEY_ESCAPE)
	var i0: float = room._idle
	await wait(3.0)
	var i1: float = room._idle
	check("0060-pause", paused and is_equal_approx(i0, i1), "idle timer frozen while paused: paused=%s %.2f -> %.2f" % [paused, i0, i1])
	await key(KEY_ESCAPE)
	# 0081 · 0082 긴급 실패 표정 · 대사 (실제 창)
	room._spawn_potion_quest()
	await wait(1.0)
	room._on_quest_result({"result": "failed"})
	await wait(0.6)
	var p0 := [room._pose, room._react_label.text, room._react_label.is_visible_in_tree()]
	await shot("0081_cry")
	await wait(2.3)
	var p1 := [room._pose, room._react_label.text, room._react_label.is_visible_in_tree()]
	await shot("0081_after")
	check("0081", p0[0] == "G06" and "으아아악" in p0[1] and p0[2] and p1[0] == "G01" and "괜찮다냥" in p1[1] and p1[2], "%s then %s" % [p0, p1])
	room.free()
	paused = false
	au("ItemManager").reset_run(); au("DungeonManager").reset_run()
	# 0165 등급 색
	var g = await scene("res://scenes/game/game.tscn")
	var ec = au("EconomyManager"); var dm = au("DungeonManager")
	dm.start_dungeon(1); dm.flow.begin_sleep(); ec.v22_mark_pending(1)
	g.growth.open_run_end(func() -> void: pass)
	await wait(0.5)
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments_v22.json"))
	ec.offers = ["normal", "rare", "epic"].map(func(r): return all.filter(func(a): return a["rarity"] == r)[0])
	g.growth._rebuild()
	await wait(0.5)
	await shot("0165_rarity")
	await move(g.growth._cards[2].get_global_rect().get_center())
	await wait(0.4)
	await shot("0166_hover")
	check("0165", ec.offers.size() == 3 and g.growth._cards.size() == 3, "cards %s (see capture)" % [ec.offers.map(func(a): return a["rarity"])])
	g.free()
	paused = false
	au("ItemManager").reset_run(); au("DungeonManager").reset_run(); ec.reset_run()
	# 0425 조우 직후 긴급
	g = await scene("res://scenes/game/game.tscn")
	await wait(1.0)
	var ui = g.get_node("DungeonUi")
	var stage = null
	for n in all_nodes(ui):
		if n.get_script() != null and str(n.get_script().resource_path).ends_with("hero_stage.gd"):
			stage = n
	ui._enter_first_battle() if dm.flow.state == 0 else null
	await frames(5)
	await shot("0425_encounter")
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}], "time_limit": 60.0, "sp": 2})
	await wait(1.0)
	var t0: float = ui._battle_timer
	await wait(2.0)
	await shot("0425_urgent")
	check("0425", stage != null and stage.grayed and ui._battle_timer == t0 and dm.quests.is_active(), "urgent right after encounter: gray=%s battle clock %.1f->%.1f" % [stage.grayed if stage != null else "?", t0, ui._battle_timer])
