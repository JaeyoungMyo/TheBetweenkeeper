extends "lib.gd"
var g
var room
var im
var dm
var ec

func fresh(aug: Dictionary, levels := {}) -> void:
	if g != null:
		g.free()
	au("ItemManager").reset_run(); au("DungeonManager").reset_run(); au("EconomyManager").reset_run()
	var ms = au("MetaService")
	ms.levels = levels
	g = await scene("res://scenes/game/game.tscn")
	room = g
	im = au("ItemManager"); dm = au("DungeonManager"); ec = au("EconomyManager")
	dm.no_failures = true
	ec.v22_mode = true
	ec.augments = aug
	await frames(30)

func add(k: String, p: Vector2):
	return room.add_item(load("res://data/items/%s.tres" % k), p)

func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	# 0253 A01 은 대시 쿨타임을 줄이지 않는다
	await fresh({"A01": 1}, {"dash": 1, "auto_pick": 1})
	room.player.position = Vector2(600, 300)
	await key(KEY_SHIFT)
	var d0: float = room.player.dash_wait()
	room._auto_cd = 10.0
	ec.v22_a01_bonus = 1
	room._v22_a01_apply()
	var d1: float = room.player.dash_wait()
	check("0253", d0 > 0.0 and is_equal_approx(d0, d1) and is_equal_approx(room._auto_cd, 8.0), "dash wait %.2f -> %.2f, auto_pick 10 -> %.2f" % [d0, d1, room._auto_cd])
	# 0255 · 0256 A03 범위는 직접 줍기에만
	await fresh({"A03": 1}, {"auto_pick": 1})
	room.player.position = Vector2(600, 300)
	var far = add("herb", Vector2(600 + 60, 300))
	await click(wpos(far.world_position))
	var before_state: int = far.state
	ec.v22_timers["A03"] = 3.0
	var prev: String = im.action_source
	im.action_source = "auto"
	var auto_mul: float = ec.v22_pickup_mul()
	im.action_source = "direct"
	var direct_mul: float = ec.v22_pickup_mul()
	im.action_source = prev
	await click(wpos(far.world_position))
	check("0255", before_state == ItemInstance.State.INCOMING and far.state == ItemInstance.State.CARRIED and direct_mul == 3.0, "60px item (base 24): without combo state=%d, with combo click state=%d, direct mul=%.1f" % [before_state, far.state, direct_mul])
	check("0256", auto_mul == 1.0, "range multiplier while auto picking = %.1f" % auto_mul)
	# 0257 직접 수거 실패 시 충전 유지
	await fresh({"A03": 1})
	room.player.position = Vector2(600, 300)
	im.bag_size = 1
	var a = add("herb", Vector2(615, 300))
	var b = add("copper_ore", Vector2(585, 300))
	im.try_pick_up(a, a.world_position)
	ec.v22_a03_progress = 5
	ec.v22_timers.erase("A03")
	print("INFO 0257 after setup progress=%d" % ec.v22_a03_progress)
	await click(wpos(b.world_position))
	print("INFO 0257 after full-bag click progress=%d state=%d carried=%d open=%s msg=%s" % [ec.v22_a03_progress, b.state, im.carried_ids.size(), room.inventory_open(), str(ec.v22_timers.keys())])
	await key(KEY_SPACE)
	print("INFO 0257 after space progress=%d state=%d" % [ec.v22_a03_progress, b.state])
	await wait(1.0)  # Space 의 줍기 대기 시간이 지난 뒤에 가방을 늘린다
	var far2 = add("slime_gel", Vector2(900, 300))
	im.bag_size = 3
	await click(wpos(far2.world_position))
	check("0257", b.state == ItemInstance.State.INCOMING and far2.state == ItemInstance.State.INCOMING and ec.v22_a03_progress == 5 and not ec.v22_timers.has("A03"), "full bag + out of range attempts keep progress=%d states=%d,%d" % [ec.v22_a03_progress, b.state, far2.state])
	# 0265 R06 중 이동 · 정리
	await fresh({"R06": 1}, {"auto_sort": 1})
	room.player.position = Vector2(600, 300)
	var h = add("herb", Vector2(620, 300))
	ec.v22_r06_start()
	var x0: float = room.player.position.x
	await key(KEY_A, false, false, 30)
	var moved: float = x0 - room.player.position.x
	room.player.position = Vector2(600, 300)
	await key(KEY_SPACE)
	var carried: int = h.state
	await key(KEY_3)
	await wait(0.8)
	check("0265", ec.v22_r06_active and moved > 20.0 and carried == ItemInstance.State.CARRIED and h.state == ItemInstance.State.STORED, "moved %.0f px, picked state=%d, sorted state=%d, R06 active" % [moved, carried, h.state])
	# 0245 A07: 마법 5회 → 바닥 최대 10개
	await fresh({"A07": 1}, {"auto_sort": 1})
	ec.v22_a07_casts = 0
	for s in room.shelves:
		for i in 1:
			var seed_item = add("herb", Vector2(600, 300))
			im.try_pick_up(seed_item, seed_item.world_position)
			im.place_carried(seed_item.instance_id, s.state, 0)
	var floor := []
	for i in 14:
		floor.append(add("herb", Vector2(300 + 20 * i, 500)))
	print("INFO before casts floor=", im.items.values().filter(func(x): return x.state == ItemInstance.State.INCOMING).map(func(x): return "%d:%s" % [x.instance_id, x.data.item_id]))
	var stores0: int = ec.v22_counts["store"]
	var res := []
	for n in 5:
		var one = add("copper_ore", Vector2(600, 300))
		im.try_pick_up(one, one.world_position)
		room._sort_cd = 0.0
		await key(KEY_3)
		await frames(4)
		res.append(floor.filter(func(x): return x.state == ItemInstance.State.STORED).size())
	var cap: int = 0
	for s in room.shelves:
		cap += s.state.slot_count * s.state.slot_limit
	print("INFO after stored=", im.items.values().filter(func(x): return x.state == ItemInstance.State.STORED).map(func(x): return "%d:%s:%s" % [x.instance_id, x.data.item_id, x.facility_id]), " shelves=", room.shelves.size())
	check("0245", res == [0, 0, 0, 0, 10], "stored floor herbs after casts 1..5: %s (shelf capacity %d)" % [str(res), cap])
	# 0271 증강 연쇄: 공명이 시전 · 직접 보관 횟수를 다시 올리지 않는다
	check("0271-probe", ec.v22_a07_casts == 0 and ec.v22_counts["store"] == stores0, "10 auto stores by resonance: casts=%d direct stores %d -> %d" % [ec.v22_a07_casts, stores0, ec.v22_counts["store"]])

func wpos(p: Vector2) -> Vector2:
	return room.views.values()[0].get_parent().get_global_transform_with_canvas() * p
