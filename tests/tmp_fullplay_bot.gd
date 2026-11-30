extends SceneTree
# 임시 풀플레이 봇 (던전 1~4). 키보드 입력만 쓴다 (Input.parse_input_event). 끝나면 삭제한다.

const OUT := "/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/fullplay/"
const PRIORITY := ["bag_add", "bag_add_rare", "bag_add_epic", "shelf_add", "slot_add", "sp_bonus", "speed"]
const TIME_SCALE := 4.0
const WALL_LIMIT_MS := 262000
const DELIVER_POINT := Vector2(900, 528)
const DELIVERY_SHELF := Rect2(860, 420, 80, 90)
const HOLD_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]

var IM
var EM
var DM
var MS
var SS
var room
var ui
var growth
var lines := PackedStringArray()
var play_sec := 0.0
var wall0 := 0
var halt := false
var held := {}
var cur_no := 0
var cur := {}
var dungeons: Array = []
var ledger := {"battle": 0, "clear": 0, "quest": 0, "sale": 0, "spent": 0}
var was_village := false
var village_open_sp := 0
var shop_last := -10.0
var blacklist := {}
var bot_stats := {"stuck_store": 0, "walk_timeout": 0, "pick_fail": 0}


func _initialize() -> void:
	run()


func log_line(s: String) -> void:
	var t := "t=%6.1f " % play_sec
	lines.append(t + s)
	print("[FP] " + t + s)
	var f := FileAccess.open(OUT + "fullplay_log.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
		f.close()


func fr() -> void:
	await process_frame
	play_sec += root.get_process_delta_time()
	if Time.get_ticks_msec() - wall0 > WALL_LIMIT_MS and not halt:
		halt = true
		log_line("HALT: wall time limit")


func kev(k: int, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)


func tap(k: int) -> void:
	kev(k, true)
	await fr()
	await fr()
	kev(k, false)
	await fr()


func hold(k: int, on: bool) -> void:
	if held.get(k, false) != on:
		held[k] = on
		kev(k, on)


func release_all() -> void:
	for k in HOLD_KEYS:
		hold(k, false)


func near(rect: Rect2) -> bool:
	return StorageService.near_rect(room.player.position, rect)


func front_of(s) -> Vector2:
	var b: Rect2 = s.bounds()
	return Vector2(b.get_center().x, b.end.y + 14.0)


## 방향키로 걸어간다. 막히면 잠깐 옆으로 비킨다
func walk_to(target: Vector2, max_sec := 30.0) -> bool:
	var t0 := play_sec
	var stuck := 0.0
	var side_t := 0.0
	var sx := 0.0
	var sy := 0.0
	while not halt and play_sec - t0 < max_sec:
		var p: Vector2 = room.player.position
		var d := target - p
		if side_t <= 0.0 and d.length() <= 6.0:
			break
		var dx := 0.0
		var dy := 0.0
		if side_t > 0.0:
			dx = sx
			dy = sy
		else:
			dx = d.x if absf(d.x) > 3.0 else 0.0
			dy = d.y if absf(d.y) > 3.0 else 0.0
		hold(KEY_LEFT, dx < 0.0)
		hold(KEY_RIGHT, dx > 0.0)
		hold(KEY_UP, dy < 0.0)
		hold(KEY_DOWN, dy > 0.0)
		await fr()
		var dt: float = root.get_process_delta_time()
		if side_t > 0.0:
			side_t -= dt
		elif room.player.position.distance_to(p) < 0.05:
			stuck += dt
			if stuck > 0.4:
				stuck = 0.0
				side_t = 0.6
				sx = -1.0 if randf() < 0.5 else 1.0
				sy = -1.0 if randf() < 0.5 else 1.0
		else:
			stuck = 0.0
	release_all()
	var ok: bool = room.player.position.distance_to(target) <= 14.0
	if not ok:
		bot_stats["walk_timeout"] += 1
	return ok


func close_panel() -> void:
	if room.shelf_panel.visible:
		await tap(KEY_E)


func shelf_by_id(fid: String):
	for s in room.shelves:
		if s.facility_id == fid:
			return s
	return null


func shelf_for_item(it: ItemInstance):
	return shelf_by_id(it.facility_id)


func needs() -> Dictionary:
	var out := {}
	var q: QuestController = DM.quests
	if ui.get("_village_active") and ui.village != null:
		q = ui.village.quests
	if q == null or not q.is_active():
		return out
	for l in q.quest.lines:
		var rem: int = int(l["required"]) - int(l["delivered"])
		if rem > 0:
			out[l["item_kind"]] = int(out.get(l["item_kind"], 0)) + rem
	return out


func top_item() -> ItemInstance:
	return IM.items[IM.carried_ids[0]]


func deliver_top() -> bool:
	await close_panel()
	await walk_to(DELIVER_POINT)
	if not StorageService.near_rect(room.player.position, DELIVERY_SHELF):
		return false
	var n: int = IM.carried_ids.size()
	await tap(KEY_Z)
	return IM.carried_ids.size() < n


func store_visit(limit: int) -> int:
	await close_panel()
	var placed := 0
	var order: Array = room.shelves.duplicate()
	var pp: Vector2 = room.player.position
	order.sort_custom(func(a, b) -> bool: return a.bounds().get_center().distance_to(pp) < b.bounds().get_center().distance_to(pp))
	for s in order:
		if placed >= limit or IM.carried_ids.is_empty():
			break
		await walk_to(front_of(s))
		if not near(s.bounds()):
			continue
		await tap(KEY_E)
		if not room.shelf_panel.visible:
			continue
		var progressed := true
		while progressed and placed < limit and not IM.carried_ids.is_empty():
			progressed = false
			var n: int = IM.carried_ids.size()
			for slot in s.state.slot_count:
				await tap(KEY_1 + slot)
				if IM.carried_ids.size() < n:
					break
			if IM.carried_ids.size() < n:
				placed += 1
				progressed = true
		await close_panel()
	return placed


func take_out(it: ItemInstance) -> bool:
	var s = shelf_for_item(it)
	if s == null:
		return false
	await close_panel()
	await walk_to(front_of(s))
	if not near(s.bounds()):
		return false
	var n: int = IM.carried_ids.size()
	await tap(KEY_E)
	if not room.shelf_panel.visible:
		return false
	var guard := 0
	while room.shelf_panel.selected_id() != it.instance_id and guard < 40:
		guard += 1
		if room.shelf_panel.selected_slot() != it.slot_index:
			await tap(KEY_DOWN)
		else:
			await tap(KEY_RIGHT)
	if room.shelf_panel.selected_id() == it.instance_id:
		await tap(KEY_X)
	await close_panel()
	return IM.carried_ids.size() > n


func stored_of_kind(kind: String) -> ItemInstance:
	for it: ItemInstance in IM.items.values():
		if it.state == ItemInstance.State.STORED and it.data.item_id == kind:
			return it
	return null


func nearest_floor(need: Dictionary) -> ItemInstance:
	var best: ItemInstance = null
	var best_d := INF
	for it: ItemInstance in IM.items.values():
		if it.state != ItemInstance.State.INCOMING or blacklist.get(it.instance_id, 0) >= 3:
			continue
		var d: float = it.world_position.distance_to(room.player.position)
		if need.get(it.data.item_id, 0) > 0:
			d -= 200.0
		if d < best_d:
			best = it
			best_d = d
	return best


func pick_floor(it: ItemInstance) -> bool:
	await close_panel()
	await walk_to(it.world_position + Vector2(0, 6))
	var n: int = IM.carried_ids.size()
	await tap(KEY_X)
	if IM.carried_ids.size() > n:
		return true
	blacklist[it.instance_id] = int(blacklist.get(it.instance_id, 0)) + 1
	bot_stats["pick_fail"] += 1
	return false


## 한 번의 행동. 우선순위: 필요한 것 바로 전달 → 필요한 것 꺼내기 → 바닥 줍기(가방 여유 동안) → 한 번에 선반에 넣기 → 기다림
func act() -> void:
	var need := needs()
	var need_left := 0
	for k in need.keys():
		need_left += int(need[k])
	if not IM.carried_ids.is_empty():
		var top := top_item()
		if need.get(top.data.item_id, 0) > 0:
			if await deliver_top():
				cur["delivered"] += 1
				return
		var held_need := false
		for id in IM.carried_ids:
			if need.get(IM.items[id].data.item_id, 0) > 0:
				held_need = true
		if held_need:
			# 필요한 것이 손에 있지만 위에 없으면 위의 것부터 치운다
			var one: int = await store_visit(1)
			if one > 0:
				return
			bot_stats["stuck_store"] += 1
			if await deliver_top():
				cur["fallback_deliver"] += 1
				return
	if need_left > 0 and IM.has_room():
		for kind in need.keys():
			if need[kind] > 0:
				var it := stored_of_kind(kind)
				if it != null and await take_out(it):
					return
	if IM.has_room():
		var f := nearest_floor(need)
		if f != null and await pick_floor(f):
			return
	if not IM.carried_ids.is_empty():
		var placed: int = await store_visit(99)
		if placed > 0:
			return
		bot_stats["stuck_store"] += 1
		if await deliver_top():
			cur["fallback_deliver"] += 1
			return
	for i in 10:
		await fr()


func choose_offer() -> int:
	for id in PRIORITY:
		for i in EM.offers.size():
			var a: Dictionary = EM.offers[i]
			if a["id"] == id and EM.run_sp >= EM.price_of(a):
				return i
	return -1


func cheapest_price() -> int:
	var c := 1000000
	for o: Dictionary in EM.offers:
		c = mini(c, EM.price_of(o))
	return c


func focus_card(idx: int) -> void:
	for i in 12:
		var f = root.gui_get_focus_owner()
		var nm: String = f.name if f != null else ""
		if nm == "offer-%d-button" % idx:
			return
		var cur_i := -1
		if nm.begins_with("offer-") and nm.ends_with("-button"):
			cur_i = nm.substr(6, nm.length() - 13).to_int()
		if cur_i == -1:
			await tap(KEY_LEFT if nm == "reroll-button" else KEY_RIGHT)
		elif cur_i < idx:
			await tap(KEY_RIGHT)
		else:
			await tap(KEY_LEFT)


func shop_visit() -> void:
	shop_last = play_sec
	await tap(KEY_B)
	await fr()
	if not growth.get("_open"):
		return
	var rerolls := 0
	for attempt in 8:
		var idx := choose_offer()
		if idx >= 0:
			var a: Dictionary = EM.offers[idx]
			var price: int = EM.price_of(a)
			await focus_card(idx)
			await tap(KEY_ENTER)
			await fr()
			if not growth.get("_open"):
				ledger["spent"] += price
				cur["spent"] += price
				cur["augments"].append(a["id"])
				log_line("구매: %s (%s) %d SP, 잔액 %d, 가방 %d" % [a["name"], a["id"], price, EM.run_sp, IM.bag_size])
			break
		var cheap := cheapest_price() if not EM.offers.is_empty() else 0
		if EM.free_rerolls > 0 or (rerolls < 2 and EM.run_sp >= EM.reroll_price() + cheap):
			var cost: int = 0 if EM.free_rerolls > 0 else EM.reroll_price()
			await tap(KEY_R)
			ledger["spent"] += cost
			cur["spent"] += cost
			cur["rerolls"] += 1
			rerolls += 1
		else:
			break
	if growth.get("_open"):
		await tap(KEY_B)
		await fr()


func maybe_shop() -> void:
	if DM.flow.state == DungeonFlow.State.GAME_OVER or play_sec - shop_last < 3.0:
		return
	if not EM.offers.is_empty() and EM.run_sp < cheapest_price():
		return
	if EM.run_sp < 3 and EM.offers.size() > 0:
		return
	await shop_visit()


func _gain(src: String, base: int) -> void:
	var v := roundi(base * (1.0 + EM.augment_bonus("sp_bonus")))
	ledger[src] += v
	cur["sp_" + src] += v


func new_stats(no: int) -> Dictionary:
	return {"no": no, "start_sec": play_sec, "sp_start": EM.run_sp, "battles": 0, "intake": 0, "stored": 0,
		"delivered": 0, "fallback_deliver": 0, "quest_ok": 0, "quest_fail": 0, "sale_ok": 0, "sale_fail": 0,
		"sp_battle": 0, "sp_clear": 0, "sp_quest": 0, "sp_sale": 0, "spent": 0, "rerolls": 0, "augments": [],
		"villages": [], "failures_start": DM.failures.count}


func audit() -> Dictionary:
	var c := {"stored": 0, "carried": 0, "floor": 0, "delivered": 0, "sold": 0, "bad": 0}
	for it: ItemInstance in IM.items.values():
		if it.state == ItemInstance.State.STORED:
			c["stored"] += 1
			var s = shelf_for_item(it)
			if s == null or not s.state.slot_items[it.slot_index].has(it.instance_id):
				c["bad"] += 1
		elif it.state == ItemInstance.State.CARRIED:
			c["carried"] += 1
			if not IM.carried_ids.has(it.instance_id):
				c["bad"] += 1
		elif it.state == ItemInstance.State.INCOMING:
			c["floor"] += 1
			if not room.views.has(it.instance_id):
				c["bad"] += 1
		elif it.state == ItemInstance.State.DELIVERED:
			c["delivered"] += 1
		elif it.state == ItemInstance.State.SOLD:
			c["sold"] += 1
	c["total"] = IM.items.size()
	return c


func slot_total() -> int:
	var n := 0
	for s in room.shelves:
		n += s.state.slot_count
	return n


func flush(no: int) -> void:
	cur["end_sec"] = play_sec
	cur["play_sec"] = snappedf(play_sec - cur["start_sec"], 0.1)
	cur["sp_end"] = EM.run_sp
	cur["bag"] = IM.bag_size
	cur["shelves"] = room.shelves.size()
	cur["slots"] = slot_total()
	cur["failures_end"] = DM.failures.count
	cur["audit"] = audit()
	cur["bought_total"] = EM.bought_count()
	dungeons.append(cur.duplicate(true))
	log_line("== 던전 %d 종료: 전투 %d, SP 획득 battle %d clear %d quest %d sale %d, 사용 %d, 증강 %s, 가방 %d, 선반 %d, 칸 %d, 실패 %d, 감사 %s" % [no, cur["battles"], cur["sp_battle"], cur["sp_clear"], cur["sp_quest"], cur["sp_sale"], cur["spent"], str(cur["augments"]), IM.bag_size, room.shelves.size(), slot_total(), DM.failures.count, str(cur["audit"])])
	var img := root.get_texture().get_image()
	img.save_png(OUT + "dungeon_%d_end.png" % no)


func check_village() -> void:
	var v: bool = ui.get("_village_active")
	if v and not was_village:
		village_open_sp = EM.run_sp
		log_line("마을 방문 시작: SP %d, 가방 %d, 선반 %d" % [EM.run_sp, IM.bag_size, room.shelves.size()])
	elif was_village and not v:
		cur["villages"].append([village_open_sp, EM.run_sp])
		log_line("마을 방문 끝: SP %d -> %d" % [village_open_sp, EM.run_sp])
	was_village = v


func _on_intake(count: int, _kinds: Array) -> void:
	cur["battles"] += 1
	cur["intake"] += count
	_gain("battle", int(MS.point_rule("battle_finished")))
	if DM.flow.state == DungeonFlow.State.DUNGEON_COMPLETE:
		_gain("clear", int(MS.point_rule("dungeon_clear")))
	log_line("전투 %d 끝: 입고 %d, SP %d" % [cur["battles"], count, EM.run_sp])


func _on_quest(r: Dictionary) -> void:
	if r["result"] == "success":
		cur["quest_ok"] += 1
		_gain("quest", int(r["sp"]))
	else:
		cur["quest_fail"] += 1
	log_line("요청 결과: %s (SP 기본 %s), 실패 누적 %d" % [r["result"], str(r.get("sp", "-")), DM.failures.count])


func _on_sale(r: Dictionary) -> void:
	if r["result"] == "success":
		cur["sale_ok"] += 1
		_gain("sale", int(r["sp"]))
	else:
		cur["sale_fail"] += 1
	log_line("판매 결과: %s (SP 기본 %s)" % [r["result"], str(r.get("sp", "-"))])


func _on_stored(_it: ItemInstance) -> void:
	cur["stored"] += 1


func _on_delivered() -> void:
	pass


func run() -> void:
	IM = root.get_node("ItemManager")
	EM = root.get_node("EconomyManager")
	DM = root.get_node("DungeonManager")
	MS = root.get_node("MetaService")
	SS = root.get_node("SaveService")
	Engine.time_scale = TIME_SCALE
	wall0 = Time.get_ticks_msec()
	# 새 플레이어: 메타 진행 · 저장 · 판 값을 처음으로 (메인 메뉴 새 게임과 같은 순서)
	MS.reset_all()
	SS.delete_save()
	DM.reset_run()
	IM.reset_run()
	EM.reset_run()
	room = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(room)
	for i in 3:
		await fr()
	ui = room.find_child("DungeonUi", true, false)
	growth = room.get_node("GrowthUi")
	DM.intake_ready.connect(_on_intake)
	DM.quest_result.connect(_on_quest)
	IM.item_stored.connect(_on_stored)
	ui.tutorial_sell_result.connect(_on_sale)
	cur_no = DM.flow.dungeon_no
	cur = new_stats(cur_no)
	log_line("새 게임 시작: 던전 %d, 가방 %d, 선반 %d, SP %d, 무료 리롤 %d" % [cur_no, IM.bag_size, room.shelves.size(), EM.run_sp, EM.free_rerolls])
	while not halt:
		await fr()
		var no: int = DM.flow.dungeon_no
		if no != cur_no:
			flush(cur_no)
			cur_no = no
			if no >= 5:
				break
			cur = new_stats(no)
		if DM.flow.state == DungeonFlow.State.GAME_OVER:
			flush(cur_no)
			log_line("게임오버")
			break
		check_village()
		await maybe_shop()
		await act()
	release_all()
	Engine.time_scale = 1.0
	var summary := {"dungeons": dungeons, "ledger": ledger, "bot": bot_stats, "final_sp": EM.run_sp,
		"bag": IM.bag_size, "shelves": room.shelves.size(), "slots": slot_total(), "play_sec": play_sec,
		"wall_ms": Time.get_ticks_msec() - wall0, "halt": halt, "meta_points": MS.points}
	var f := FileAccess.open(OUT + "fullplay_summary.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(summary, "  "))
	f.close()
	log_line("끝: play %.1fs, 원장 %s, 봇 %s" % [play_sec, str(ledger), str(bot_stats)])
	quit(0)
