extends "lib.gd"
var g
var room
var im
var dm
var ui

func data(k: String) -> ItemData:
	return load("res://data/items/%s.tres" % k)

func wpos(p: Vector2) -> Vector2:  # 월드 좌표 → 화면 (canvas) 좌표
	return room.views.values()[0].get_parent().get_global_transform_with_canvas() * p

# 새 장면으로 다시 시작 (선반 · 아이템 상태가 섞이지 않게)
func clear_items() -> void:
	g.free()
	au("ItemManager").reset_run(); au("DungeonManager").reset_run()
	await setup()

func add(k: String, p: Vector2):
	return room.add_item(data(k), p)

func carry(k: String):
	var it = add(k, room.player.position)
	im.try_pick_up(it, it.world_position)
	return it

func bag_center(id: int) -> Vector2:
	for i in 15:
		var s = room.inventory.bag_slot(i)
		if s != null and s.item_id == id:
			return s.get_global_rect().get_center()
	return Vector2(-1, -1)

func setup() -> void:
	var ms = au("MetaService")
	ms.path = "user://m_b3.cfg"
	for k in ["dash", "find_same", "auto_pick", "auto_sort", "time_stop"]:
		ms.levels[k] = 1
	g = await scene("res://scenes/game/game.tscn")
	room = g if "skill_bar" in g else g.find_children("*", "Node", true, false).filter(func(c): return "skill_bar" in c)[0]
	im = au("ItemManager"); dm = au("DungeonManager")
	ui = room.get_node("DungeonUi")
	dm.no_failures = true
	await frames(60)

func run() -> void:
	await setup()
	# 0095 Space 줍기, X · Z · Q 무동작
	await clear_items()
	room.player.position = Vector2(600, 300)
	var it = add("herb", Vector2(622, 300))
	await key(KEY_SPACE)
	check("0095-space", it.state == ItemInstance.State.CARRIED, "Space picks up: state=%d" % it.state)
	var it2 = add("herb", Vector2(578, 300))
	var before := [it2.state, it2.world_position, room.player.position, room.inventory_open(), im.carried_ids.size(), paused]
	for k in [KEY_X, KEY_Z, KEY_Q]:
		await key(k)
	var after := [it2.state, it2.world_position, room.player.position, room.inventory_open(), im.carried_ids.size(), paused]
	check("0095-xzq", before == after, "X/Z/Q change nothing: %s -> %s" % [str(before), str(after)])
	print("INFO floor item view children: ", room.views[it2.instance_id].get_children().map(func(c): return c.get_class()), " texts=", texts(room.views[it2.instance_id]))
	await move(wpos(it2.world_position))
	await shot("0095_near_and_hover")
	# 0096 클릭 줍기
	await click(wpos(it2.world_position))
	check("0096", it2.state == ItemInstance.State.CARRIED and it2.instance_id in im.carried_ids, "click picks up into the bag: carried=%d" % im.carried_ids.size())
	# 0099 왼쪽 아래 보자기 버튼
	await click(Vector2(16 + 24, 648 + 24))
	check("0099-removed", not room.inventory_open(), "no bag button at (16,648): window stays closed")
	await shot("0099_left_bottom")
	# 0100 선반 · 전달 영역 클릭
	var s = room.shelves[0]
	room.player.position = Vector2(s.bounds().get_center().x, s.bounds().end.y + 14)
	await frames(10)
	await click(wpos(s.bounds().get_center()))
	var m1: int = room.inventory.mode if room.inventory_open() else -1
	check("0100-shelf", m1 == InventoryMode.Mode.SHELF, "click on shelf opens shelf window mode=%d" % m1)
	await shot("0100_shelf")
	await click(Vector2(1000, 400), MOUSE_BUTTON_RIGHT)
	var zone := WorldView.delivery_zone()
	room.player.position = zone.get_center()
	await frames(10)
	await click(wpos(zone.get_center() + Vector2(30, 0)))
	var m2: int = room.inventory.mode if room.inventory_open() else -1
	check("0100-zone", m2 == InventoryMode.Mode.ZONE, "click on delivery zone opens zone window mode=%d" % m2)
	await click(Vector2(1000, 400), MOUSE_BUTTON_RIGHT)
	# 0107 스킬 칸
	room.player.position = Vector2(600, 300)
	var slots := []
	for e in room.skill_bar.SKILLS:
		slots.append(room.skill_bar.slot_of(e["id"]))
	slots.sort_custom(func(a, b): return a.position.x < b.position.x)
	var gaps := []
	for i in range(1, slots.size()):
		gaps.append(slots[i].position.x - slots[i - 1].position.x - slots[i - 1].size.x)
	var keys: Array = slots.map(func(x): return x.key_text())
	var tex: Array = slots.map(func(x): return x._tex.get_size() if x._tex else Vector2.ZERO)
	check("0107", slots.size() == 5 and gaps == [16.0, 4.0, 4.0, 4.0] and keys == ["Shift", "1", "2", "3", "4"], "gaps=%s keys=%s icon=%s tex=%s" % [str(gaps), str(keys), str(slots[0].ICON), str(tex)])
	await shot("0107_bar")
	var ms = au("MetaService")
	ms.levels.erase("find_same"); ms.levels.erase("time_stop")
	await frames(10)
	var vis: Array = slots.filter(func(x): return x.visible).map(func(x): return x.skill_id)
	check("0107-learned", vis == ["dash", "auto_pick", "auto_sort"], "only learned skills are shown: %s" % str(vis))
	ms.levels["find_same"] = 1; ms.levels["time_stop"] = 1
	await frames(10)
	# 0109 툴팁 · 클릭 사용
	var names: Array = slots.map(func(x): return x.tooltip_text)
	var dash = room.skill_bar.slot_of("dash")
	await move(dash.get_global_rect().get_center())
	await wait(1.2)
	await shot("0109_tooltip")
	var x0: float = room.player.position.x
	await click(dash.get_global_rect().get_center())
	await frames(3)
	var cd: float = dash.left
	check("0109", not names.any(func(n): return n == "" or "\n" in n) and cd > 0.0, "tooltips=%s click used dash (cooldown %.2f)" % [str(names), cd])
	# 0108 쿨타임 흑백 · 남은 초
	await shot("0108_cooldown")
	await wait(cd + 0.5)
	await frames(10)
	check("0108", cd > 0.0 and dash.left <= 0.0 and dash._tex_gray != null, "cooldown %.2f -> %.2f, gray texture exists" % [cd, dash.left])
	await shot("0108_ready")
	# 0203 자동 정리 단축키 3
	await clear_items()
	var h1 = carry("herb")
	var h2 = carry("herb")
	await key(KEY_3)
	await wait(1.0)
	check("0203-key3", h1.state == ItemInstance.State.STORED and h2.state == ItemInstance.State.STORED, "key 3 sorts the bag to shelves: states=%d,%d" % [h1.state, h2.state])
	# 0110 · 0111 · 0119 긴급 전달 창
	await clear_items()
	room.player.position = zone.get_center()
	var potion = carry("potion_hp")
	var sword = carry("wooden_sword")
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}], "time_limit": 60.0, "sp": 2})
	await frames(30)
	await key(KEY_E)
	check("0119-open", room.inventory_open() and room.inventory.mode == InventoryMode.Mode.ZONE, "E on the portal opens the delivery window")
	await shot("0119_window")
	var portal: Vector2 = room.inventory._zone_drop.get_global_rect().get_center()
	var from := bag_center(sword.instance_id)
	await move(from)
	print("INFO from=%s portal=%s hovered=%s open_title=%s" % [from, portal, root.gui_get_hovered_control(), room.inventory._zone_label.text])
	await button(from, true)
	for i in range(1, 11):
		await move(from.lerp(portal, i / 10.0), MOUSE_BUTTON_MASK_LEFT)
	print("INFO dragging=%s hovered=%s" % [root.gui_is_dragging(), root.gui_get_hovered_control()])
	await button(portal, false)
	await frames(6)
	await wait(0.2)
	await shot("0119_spit")
	await wait(1.2)
	check("0119-reject", sword.state == ItemInstance.State.INCOMING and im.items.has(sword.instance_id), "unneeded item is spat back to the floor: state=%d pos=%s" % [sword.state, str(sword.world_position)])
	await drag(bag_center(potion.instance_id), portal)
	await wait(0.2)
	await shot("0119_suck")
	await wait(1.5)
	var pv = room.views.get(potion.instance_id)
	check("0110", not room.inventory_open() and not dm.quests.is_active(), "window closes by itself after the last needed item; open=%s notice='%s' message='%s'" % [room.inventory_open(), room.inventory.notice_text(), room.message.text])
	check("0111", (pv == null or not pv.visible) and potion.state != ItemInstance.State.INCOMING, "delivered item is gone from the floor: state=%d view=%s" % [potion.state, "none" if pv == null else str(pv.visible)])
	await shot("0110_after")
	# 0104 창이 열려 있어도 시간 흐름 (전투 · 긴급 · 판매)
	room.player.position = Vector2(600, 330)
	await clear_items()
	await key(KEY_E)
	var open_bag: bool = room.inventory_open()
	var b0: float = ui._battle_timer
	var g0: float = ui._gap_timer
	await wait(2.0)
	check("0104-battle", open_bag and (ui._battle_timer < b0 - 1.0 or ui._gap_timer < g0 - 1.0), "dungeon clock runs with the window open: battle %.1f->%.1f gap %.1f->%.1f state=%d" % [b0, ui._battle_timer, g0, ui._gap_timer, dm.flow.state])
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}], "time_limit": 60.0, "sp": 2})
	await frames(10)
	if not room.inventory_open(): await key(KEY_E)
	var r0: float = dm.quests.quest.remaining
	await wait(2.0)
	check("0104-urgent", room.inventory_open() and dm.quests.quest.remaining < r0 - 1.0, "urgent timer runs: %.1f->%.1f" % [r0, dm.quests.quest.remaining])
	dm.quests.quest = null
	ui._open_village()
	await frames(20)
	if not room.inventory_open(): await key(KEY_E)
	var v0: float = ui.village.time_left
	await wait(2.0)
	check("0104-sell", room.inventory_open() and ui.village.time_left < v0 - 1.0, "sell timer runs: %.1f->%.1f" % [v0, ui.village.time_left])
	await shot("0104_sell_open")
