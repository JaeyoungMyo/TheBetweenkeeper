extends "lib.gd"
var room
var ui
var dm
var ec
var im

func node_of(name_: String):
	for n in all_nodes(root):
		var s = n.get_script()
		if s != null and str(s.resource_path).ends_with(name_):
			return n
	return null

func wpos(p: Vector2) -> Vector2:
	return root.get_node("Game/World") if false else room.views.values()[0].get_parent().get_global_transform_with_canvas() * p

func end_dungeon() -> void:
	dm.flow.battle_index = dm.flow.battle_total
	dm.flow.state = 1
	dm.quests.clear_pending()
	dm.quests.quest = null
	ui._running = true
	ui._battle_timer = 0.2
	var f := 0
	while not room.growth._open and f < 600:
		await frames(1); f += 1
	await frames(10)

func wake_button() -> Button:
	for n in all_nodes(ui):
		if n is Button and str(n.name) == "sleep-wake-button" and n.is_visible_in_tree():
			return n
	return null

func slot_center(id: int) -> Vector2:
	for i in 20:
		var s = room.inventory.bag_slot(i)
		if s != null and s.item_id == id:
			return s.get_global_rect().get_center()
	return Vector2(-1, -1)

func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	room = await scene("res://scenes/game/game.tscn")
	ui = room.get_node("DungeonUi"); dm = au("DungeonManager"); ec = au("EconomyManager"); im = au("ItemManager")
	dm.no_failures = true
	ui.scene_transitions_enabled = false
	await wait(1.0)
	print("INFO dungeon=%d total=%d state=%d" % [dm.flow.dungeon_no, dm.flow.battle_total, dm.flow.state])
	await end_dungeon()
	check("0172-offer", room.growth._open, "first dungeon end opens the offer")
	# 0174 ESC → 좌우/A·D 취소 → ESC → Enter
	var gr = room.growth
	await key(KEY_ESCAPE)
	var a1: bool = gr._skip_armed
	var warn: String = gr._offer_warning.text
	await shot("0174_armed")
	await key(KEY_D)
	var a2: bool = gr._skip_armed
	await key(KEY_ESCAPE)
	await key(KEY_A)
	var a3: bool = gr._skip_armed
	var sleep0: float = dm.flow.sleep_left
	await key(KEY_ESCAPE)
	await key(KEY_ENTER)
	await frames(10)
	check("0174", a1 and not a2 and not a3 and not gr._open and ec.augments.is_empty() and dm.flow.state == 3 and dm.flow.sleep_left > 50.0, "armed=%s D cancels=%s A cancels=%s Enter skips, held=%s state=%d sleep_left=%.1f warn='%s'" % [a1, not a2, not a3, ec.augments, dm.flow.state, dm.flow.sleep_left, warn])
	await shot("0172_sleep")
	# 0446 수면 앞부분에서 시간 보내기
	await wait(1.0)
	var b := wake_button()
	var before: float = dm.flow.sleep_left
	await click_c(b)
	await wait(4.0)
	check("0446-early", ui._village_active and dm.flow.state != 3, "wake pressed with %.0f s left -> village=%s state=%d" % [before, ui._village_active, dm.flow.state])
	await shot("0446_day")
	# 0137 목록에 없는 아이템
	var zone := WorldView.delivery_zone()
	room.player.position = zone.get_center()
	for id in im.carried_ids.duplicate():
		im.items.erase(id)
	im.carried_ids.clear()
	var junk = room.add_item(load("res://data/items/copper_ore.tres"), room.player.position)
	im.try_pick_up(junk, junk.world_position)
	await frames(10)
	print("INFO sell list=", ui.village.list_lines())
	await key(KEY_E)
	await wait(0.4)
	await drag(slot_center(junk.instance_id), room.inventory._zone_drop.get_global_rect().get_center())
	await wait(0.25)
	await shot("0137_spit")
	var said: Array = texts(room).filter(func(t): return "이건 아니잖아" in t)
	await wait(1.5)
	check("0137", said.size() > 0 and junk.state == ItemInstance.State.INCOMING, "unlisted item: line=%s state=%d pos=%s" % [said, junk.state, junk.world_position])
	await key(KEY_E)
	await wait(0.3)
	# 0142 시간 보내기 (판매 끝내기) 버튼
	var sold0: int = ui.village.sold
	var endb: Button = ui._village_end_btn
	var label: String = endb.text
	await click_c(endb)
	await wait(2.0)
	check("0142", not ui._village_active and sold0 == 0, "button '%s' ends the sale early (sold=%d) -> village=%s" % [label, sold0, ui._village_active])
	await wait(3.0)
	print("INFO after village dungeon=%d state=%d running=%s" % [dm.flow.dungeon_no, dm.flow.state, ui._running])
	await shot("0172_next")
	check("0172-next", dm.flow.dungeon_no == 2 and not ui._village_active, "next dungeon starts once: dungeon=%d state=%d" % [dm.flow.dungeon_no, dm.flow.state])
	# 0446 뒷부분 · 0172 마우스 구매
	await end_dungeon()
	var pick: String = ec.v22.offer_ids[gr._sel]
	await click_c(gr._cards[gr._sel])
	await frames(10)
	dm.flow.sleep_left = 4.0
	await wait(1.0)
	b = wake_button()
	before = dm.flow.sleep_left
	if b != null:
		await click_c(b)
	await wait(4.0)
	check("0446-late", ui._village_active, "wake pressed with %.1f s left -> village" % before)
	await key(KEY_ENTER)
	await wait(5.0)
	check("0172", dm.flow.dungeon_no == 3 and ec.augments.get(pick, 0) == 1, "mouse pick then keyboard: dungeon=%d held=%s HUD visible=%s" % [dm.flow.dungeon_no, ec.augments, ui.visible])
	await shot("0172_hud")
	# 0160 최종 던전 클리어: 증강 선택창 없음
	dm.flow.dungeon_no = 10
	dm.flow.battle_index = dm.flow.battle_total
	dm.flow.state = 1
	dm.quests.quest = null
	ui._running = true
	ui._battle_timer = 0.2
	await wait(2.0)
	check("0160", not gr._open, "final dungeon end: offer open=%s state=%d" % [gr._open, dm.flow.state])
	await shot("0160_final")
