# TEST-RENEW-STEP05 핵심 게임플레이의 예외 · 실패 분기.
# "실제 입력" 이라 적은 곳만 push_input 이고, 나머지는 화면이 부르는 함수를 직접 부른다.
extends TestBase

const AXE := preload("res://data/items/battle_hammer.tres")
const ORE := preload("res://data/items/copper_ore.tres")
const DIR := "user://step05/"
const GAME := "res://scenes/game/game.tscn"
const MENU := "res://scenes/main_menu.tscn"
const TUTORIAL := "res://scenes/storage/tutorial_storage.tscn"
const PrologueRoute := preload("res://scripts/prologue/prologue_route.gd")

var tree: SceneTree
var room: StorageRoom
var ui: DungeonUi
var shelf: StorageFacility
var _saved := {}


func _isolate() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"levels": MetaService.levels.duplicate(true), "size": tree.root.size}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "save.dat.bak", "save.dat.old", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.levels = {}
	GameSession.continue_requested = false


func _unisolate() -> void:
	SaveService.path = _saved["save"]
	SaveService.settle_path = _saved["settle"]
	MetaService.path = _saved["meta"]
	MetaService.levels = _saved["levels"]
	tree.root.size = _saved["size"]
	SaveService.notice = ""
	GameSession.continue_requested = false
	GameSession.after_tutorial_scene = ""
	tree.paused = false


## 실제 게임 화면을 열고 바닥 · 가방을 비운 상태에서 시작한다
func _setup() -> void:
	_isolate()
	DungeonManager.reset_run()
	room = load(GAME).instantiate()
	tree.root.add_child(room)
	ui = room.find_child("DungeonUi", true, false)
	shelf = room.shelves[0]
	ui.set_process(false)
	DungeonManager.set_process(false)
	for view in room.views.values():
		view.free()
	room.views.clear()
	var blocked := ItemManager.floor_blocked.duplicate()
	ItemManager.reset_run()
	ItemManager.floor_blocked = blocked
	ItemManager.bag_size = 24
	EconomyManager.augments = {}
	room.player.position = Vector2(260, 300)
	expect(EconomyManager.v22_mode, "precondition: a new game uses V2.2 augments")


func _teardown() -> void:
	room.free()
	DungeonManager.set_process(true)
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_unisolate()


func _spawn(data: ItemData = AXE, offset := Vector2.ZERO) -> ItemInstance:
	return room.add_item(data, room.player.position + offset)


func _carry(data: ItemData = AXE) -> ItemInstance:
	var item := _spawn(data)
	room._click_pick(item)
	return item


## 바닥 물건을 증강 · 집계 없이 선반 칸에 넣는다
func _shelve(data: ItemData = AXE, slot := 0, target: StorageFacility = null) -> ItemInstance:
	var item := _spawn(data)
	expect(ItemManager.floor_into(item, (target if target != null else shelf).state, slot), "precondition: stocked")
	return item


func _fill_slot(data: ItemData, slot := 0, target: StorageFacility = null) -> void:
	var st: FacilityState = (target if target != null else shelf).state
	while st.slot_items[slot].size() < st.slot_limit:
		_shelve(data, slot, target)


func _quest(data: ItemData, required := 1) -> void:
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": QuestRules.line_kind(data), "required": required}], "time_limit": 60.0, "sp": 3})


func _drop(target: String, from: String, item: ItemInstance) -> Dictionary:
	return room._inventory_drop(target, {"from": from, "ids": [item.instance_id]})


func _alive() -> int:
	return ItemManager.items.values().filter(func(i: ItemInstance) -> bool: return i.state != ItemInstance.State.SOLD).size()


func _slot_count(target: StorageFacility = null) -> int:
	return (target if target != null else shelf).state.total_items()


func _mouse(button: MouseButton, pos := Vector2(20, 20)) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	tree.root.push_input(move)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.position = pos
		ev.global_position = pos
		ev.pressed = pressed
		tree.root.push_input(ev)


# --- 창고 · 가방 조작 ---

func test_step05_right_click_toggles_the_bag_but_not_while_paused() -> void:
	_setup()
	tree.root.size = Vector2i(1280, 720)
	await tree.process_frame
	var item := _carry()
	_mouse(MOUSE_BUTTON_RIGHT)
	expect(room.inventory_open(), "real right click opens the bag")
	room.shelf_closed_by_key = false
	_mouse(MOUSE_BUTTON_RIGHT)
	expect(not room.inventory_open() and room.shelf_closed_by_key, "second right click closes it as a player close")
	tree.paused = true
	_mouse(MOUSE_BUTTON_RIGHT)
	room._right_click_bag()
	expect(not room.inventory_open(), "ignored while paused")
	tree.paused = false
	expect(ItemManager.carried_ids == [item.instance_id] and _alive() == 1, "bag content untouched")
	_teardown()


func test_step05_failed_shelf_and_take_out_moves_keep_every_item_in_place() -> void:
	_setup()
	_fill_slot(AXE, 0)
	var held := _carry(AXE)
	var total := _alive()
	room.shelf = shelf
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	var stored_before := _slot_count()
	var r := _drop("shelf:0", "bag", held)
	expect(r["moved"] == 0 and held.state == ItemInstance.State.CARRIED and _slot_count() == stored_before, "full slot refuses the item")
	ItemManager.bag_size = 1
	var stored: ItemInstance = ItemManager.items[shelf.state.slot_items[0][0]]
	r = _drop("bag", "shelf:0", stored)
	expect(r["moved"] == 0 and stored.state == ItemInstance.State.STORED and _slot_count() == stored_before, "full bag leaves it on the shelf")
	expect(ItemManager.carried_ids == [held.instance_id] and _alive() == total, "nothing lost or duplicated")
	ItemManager.bag_size = 2
	expect(_drop("bag", "shelf:0", stored)["moved"] == 1 and _slot_count() == stored_before - 1, "retry succeeds once there is room")
	expect(_drop("bag", "shelf:0", stored)["moved"] == 0 and ItemManager.carried_ids.count(stored.instance_id) == 1, "repeating the move does not duplicate")
	_teardown()


# --- 주문서 ---

func test_step05_clicked_scroll_is_consumed_once_and_never_enters_the_bag() -> void:
	_setup()
	var scroll_data: ItemData = load("res://data/items/%s.tres" % ScrollEffects.SCROLL_ITEM_ID)
	var scroll := _spawn(scroll_data)
	var other := _spawn(AXE, Vector2(30, 0))
	var used := EconomyManager.stat("scroll")
	ItemManager.bag_size = 0
	room._click_pick(scroll)
	expect(scroll.state == ItemInstance.State.SOLD and ItemManager.carried_ids.is_empty(), "consumed even with a full bag")
	expect(EconomyManager.stat("scroll") == used + 1, "counted once")
	await tree.process_frame
	var left: ItemView = room.views.get(scroll.instance_id)
	expect(left == null or not is_instance_valid(left) or left.item.state != ItemInstance.State.INCOMING, "no longer a clickable floor item, so a second click cannot eat it")
	expect(other.state != ItemInstance.State.SOLD, "the other item is not consumed")
	_teardown()


func test_step05_cleanup_scroll_moves_floor_items_only_and_wisdom_pays_exact_sp() -> void:
	_setup()
	var held := _carry(ORE)
	var floor_a := _spawn(AXE, Vector2(120, 0))
	var floor_b := _spawn(AXE, Vector2(140, 0))
	var total := _alive()
	room.debug_apply_scroll("floor_clear")
	expect(floor_a.state == ItemInstance.State.STORED and floor_b.state == ItemInstance.State.STORED, "floor items shelved")
	expect(held.state == ItemInstance.State.CARRIED and _alive() == total, "bag untouched, nothing lost")
	var stored := _slot_count()
	room.debug_apply_scroll("floor_clear")  # 치울 것이 없는 상태
	expect(_slot_count() == stored and _alive() == total, "nothing to sort changes nothing")
	var sp := EconomyManager.run_sp
	room.debug_apply_scroll("sp_gain")
	expect(EconomyManager.run_sp == sp + int(ScrollEffects.find("sp_gain")["sp"]), "wisdom pays its listed SP")
	_teardown()


# --- 증강 ---

func test_step05_d06_delivers_only_the_wanted_item_even_in_boss_fights() -> void:
	_setup()
	EconomyManager.augments = {"D06": 1}
	var wanted := _shelve(AXE)
	var spare := _shelve(AXE)
	var other := _shelve(ORE, 1)
	_quest(AXE)
	var sp := EconomyManager.run_sp
	room.shelf = shelf
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	_drop("bag", "shelf:1", other)
	expect(other.state == ItemInstance.State.CARRIED, "unrequested item just goes to the bag")
	DungeonManager.flow.battle_total = 3
	DungeonManager.flow.battle_index = 3
	_drop("bag", "shelf:0", wanted)
	expect(wanted.state == ItemInstance.State.SOLD and not ItemManager.carried_ids.has(wanted.instance_id), "taken out and delivered at once in a boss fight")
	_drop("bag", "shelf:0", spare)
	expect(spare.state == ItemInstance.State.CARRIED, "a finished request takes nothing more")
	expect(EconomyManager.run_sp == sp + 3, "request paid once")
	_teardown()


func test_step05_c06_ships_from_a_full_bag_only_to_a_shelf_with_the_same_kind() -> void:
	_setup()
	_shelve(AXE)
	ItemManager.bag_size = 1
	var held := _carry(ORE)
	var without := _spawn(AXE)
	room._click_pick(without)
	expect(without.state == ItemInstance.State.INCOMING, "control: a full bag cannot pick without C06")
	EconomyManager.augments = {"C06": 1}
	var stored := _slot_count()
	room._click_pick(without)
	expect(without.state == ItemInstance.State.STORED and _slot_count() == stored + 1, "sent to the shelf that holds axes")
	var lonely := _spawn(ORE)
	room._click_pick(lonely)
	expect(lonely.state == ItemInstance.State.INCOMING, "no shelf holds that kind: stays on the floor")
	var far := _spawn(AXE, Vector2(400, 0))
	room._click_pick(far)
	expect(far.state == ItemInstance.State.INCOMING, "normal pickup range still applies")
	expect(ItemManager.carried_ids == [held.instance_id], "bag unchanged")
	_teardown()


func test_step05_c05_stores_at_most_four_more_of_the_same_kind() -> void:
	_setup()
	EconomyManager.augments = {"C05": 1}
	var batch: Array = []
	for i in 7:
		batch.append(_carry(AXE))
	var odd := _carry(ORE)
	room.shelf = shelf
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	var stored := _slot_count()
	expect(_drop("shelf:0", "bag", batch[0])["moved"] == 1, "direct store")
	expect(_slot_count() == stored + 5, "one direct plus four extra (%d)" % (_slot_count() - stored))
	expect(ItemManager.carried_ids.size() == 3 and odd.state == ItemInstance.State.CARRIED, "two axes and the ore remain")
	_teardown()


func test_step05_o07_overflows_into_another_shelf_holding_the_same_kind() -> void:
	_setup()
	if room.shelves.size() < 2:
		expect(room.grant_shelf(), "precondition: second shelf")
	var second: StorageFacility = room.shelves[1]
	_fill_slot(AXE, 0)
	_shelve(AXE, 0, second)
	var held := _carry(AXE)
	room.shelf = shelf
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	expect(_drop("shelf:0", "bag", held)["moved"] == 0 and held.state == ItemInstance.State.CARRIED, "control: full slot refuses without O07")
	EconomyManager.augments = {"O07": 1}
	var there := _slot_count(second)
	var here := _slot_count()
	expect(_drop("shelf:0", "bag", held)["moved"] == 1, "accepted with O07")
	expect(held.facility_id == second.state.facility_id and _slot_count(second) == there + 1 and _slot_count() == here, "it went to the other shelf")
	_teardown()


func test_step05_r07_blocks_one_accident_then_waits_sixty_seconds() -> void:
	_setup()
	EconomyManager.augments = {"R07": 1}
	var fallen := _spawn(AXE)
	fallen.incident_id = 1
	fallen.origin_facility = shelf.state.facility_id
	fallen.origin_slot = 1
	room._click_pick(fallen)
	expect(fallen.state == ItemInstance.State.CARRIED and fallen.incident_id == 1, "R07 no longer returns it: picked up normally")
	expect(EconomyManager.v22_r07_try() and not EconomyManager.v22_r07_try(), "R07 blocks one accident, then waits")
	expect(EconomyManager.v22_timers["R07_CD"] == 60.0, "60 second shared cooldown")
	_teardown()


func test_step05_a01_cuts_the_longest_cooldown_by_two_within_the_forty_percent_cap() -> void:
	_setup()
	EconomyManager.augments = {"A01": 1}
	MetaService.levels = {"auto_pick": 1, "auto_sort": 1}
	var total: float = MetaService.auto_pick_cooldown()
	room._auto_cd = total
	room._sort_cd = 1.0
	EconomyManager.v22_a01_bonus = 1
	room._v22_a01_apply()
	expect(is_equal_approx(room._auto_cd, total - 2.0) and room._sort_cd == 1.0, "two seconds off the longest only (%.1f)" % room._auto_cd)
	room._auto_cd = 10.0
	room._sort_cd = 0.0
	EconomyManager.v22_a01_bonus = 1
	room._v22_a01_apply()
	expect(is_equal_approx(room._auto_cd, 8.0), "no cumulative cap: 2s cut again (DEC-04)")
	room._auto_cd = 0.0
	EconomyManager.v22_a01_bonus = 3
	room._v22_a01_apply()
	expect(EconomyManager.v22_a01_bonus == 0 and room._auto_cd == 0.0, "no cooldown running: nothing carried over")
	_teardown()


func test_step05_m06_picks_five_along_the_walked_path_only() -> void:
	_setup()
	EconomyManager.augments = {"M06": 1}
	var behind := Vector2(600, 300)
	EconomyManager.v22_record_path(behind, 0.2)
	EconomyManager.v22_record_path(room.player.position, 0.2)
	var trail: Array = []
	for i in 7:
		trail.append(room.add_item(AXE, behind))
	var away := room.add_item(AXE, Vector2(600, 600))
	_carry(AXE)
	expect(ItemManager.carried_ids.size() == 6, "one direct plus five from the path (%d)" % ItemManager.carried_ids.size())
	expect(trail.filter(func(i: ItemInstance) -> bool: return i.state == ItemInstance.State.CARRIED).size() == 5, "five of the seven")
	expect(away.state == ItemInstance.State.INCOMING, "off the path stays")
	_teardown()


# --- 마을 판매 · 흩뿌리기 ---

func test_step05_village_auto_sale_rejection_and_double_close() -> void:
	_setup()
	for i in 12:
		_spawn(AXE, Vector2(200, 0))
	ui._open_village()
	var village: VillageFlow = ui.village
	expect(village.state == VillageFlow.State.SELL and not village.sell_list.is_empty(), "precondition: selling")
	var cat: String = VillageRules.sell_key(village.config, ItemManager.items.values()[0])
	var listed := int(village.sell_list.get(cat, 0))
	expect(listed >= 3, "precondition: at least three axes listed (%d)" % listed)
	var alive := _alive()
	ui._auto_sell(0)
	expect(_alive() == alive, "zero sells nothing")
	ui._auto_sell(2)
	expect(_alive() == alive - 2 and village.sold == 2 and int(village.sell_list.get(cat, 0)) == listed - 2, "exactly two sold")
	var odd := _spawn(ORE)  # 방문 뒤에 생긴 물건: 판매 목록에 없다
	DungeonManager.put_in_delivery(odd)
	expect(odd.state == ItemInstance.State.INCOMING and DungeonManager.delivery.items.is_empty(), "rejected item is thrown back to the floor")
	expect(village.sold == 2 and _alive() == alive - 1, "rejection sells nothing")
	var finished := [0]
	village.sell_finished.connect(func(_r: Dictionary) -> void: finished[0] += 1)
	var sold_stat := EconomyManager.stat("sold")
	village.finish_now()
	village.finish_now()
	ui._on_village_end_pressed()
	expect(finished[0] == 1 and village.state != VillageFlow.State.SELL, "closes once")
	expect(EconomyManager.stat("sold") == sold_stat + 2, "sales recorded once")
	_teardown()


func test_step05_new_request_scatters_the_delivery_shelf_without_losing_items() -> void:
	_setup()
	var parked := _carry(ORE)
	ItemManager.carried_ids.erase(parked.instance_id)
	DungeonManager.put_in_delivery(parked)
	expect(DungeonManager.delivery.items.size() == 1, "precondition: waiting on the delivery shelf")
	var alive := _alive()
	_quest(AXE)
	expect(DungeonManager.delivery.items.is_empty() and parked.state == ItemInstance.State.INCOMING, "scattered back to the floor")
	expect(_alive() == alive and room.views.has(parked.instance_id), "still exists and is visible")
	_teardown()


# --- 튜토리얼 종료 · 이탈 ---

func _tutorial(next: String) -> Node:
	GameSession.after_tutorial_scene = next
	var t = load(TUTORIAL).instantiate()
	tree.root.add_child(t)
	await tree.process_frame
	return t


func _leave(t: Node) -> String:
	for i in 4:
		await tree.process_frame
	var path := "" if tree.current_scene == null else tree.current_scene.scene_file_path
	t.free()
	if tree.current_scene != null:
		tree.current_scene.free()
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	return path


func test_step05_skipping_with_the_bag_open_starts_one_clean_dungeon() -> void:
	_isolate()
	var t = await _tutorial(GAME)
	SaveService.save_point("dungeon_clear")
	var practice := ItemManager.create_item(AXE, 0)
	ItemManager.carried_ids.append(practice.instance_id)
	EconomyManager.run_sp = 9
	t.open_inventory()
	tree.paused = true
	t._on_skip_pressed()
	t._on_skip_pressed()
	for i in 4:
		await tree.process_frame
	expect(not tree.paused, "pause released")
	expect(ItemManager.carried_ids.is_empty() or not ItemManager.items.has(practice.instance_id), "practice bag discarded")
	expect(EconomyManager.run_sp == 0 and not GameSession.continue_requested, "no practice SP, no continue")
	var games := tree.root.get_children().filter(func(c: Node) -> bool: return c != t and c.scene_file_path == GAME)
	expect(games.size() == 1, "exactly one dungeon scene (%d)" % games.size())
	var path: String = await _leave(t)
	expect(path == GAME, "dungeon opened: %s" % path)
	expect(not DungeonManager.no_failures, "practice rule does not leak")
	_unisolate()


func test_step05_manual_replay_finishes_back_to_the_menu_keeping_the_run() -> void:
	_isolate()
	SaveService.save_point("dungeon_clear")
	var before := FileAccess.get_file_as_bytes(SaveService.path)
	var t = await _tutorial("")
	t._finish_tutorial()
	var path: String = await _leave(t)
	expect(path == MENU, "back to the menu: %s" % path)
	expect(FileAccess.get_file_as_bytes(SaveService.path) == before, "existing run untouched")
	_unisolate()


func test_step05_unremovable_run_file_returns_to_the_menu_with_a_notice() -> void:
	_isolate()
	var t = await _tutorial(GAME)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker"))
	t._on_skip_pressed()
	for i in 4:
		await tree.process_frame
	var path := "" if tree.current_scene == null else tree.current_scene.scene_file_path
	expect(path == MENU, "does not start a dungeon over an unremovable run: %s" % path)
	var label = tree.current_scene.get("_notice_label") if tree.current_scene != null else null
	expect(label != null and label.text.contains("지우지 못해"), "the player is told why")
	expect(DungeonManager.quests.quest == null, "practice request dropped")
	await _leave(t)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	_unisolate()


func test_step05_unfinished_practice_sale_reopens_but_a_finished_one_does_not() -> void:
	_isolate()
	var t = await _tutorial("")
	t.auto_return = false
	t._ui._village_pending = 0.0
	t._sell_ok = false
	t._on_tutorial_village_done()
	expect(t._ui._village_pending > 0.0, "another merchant visit is scheduled until one item is sold")
	t._ui._village_pending = 0.0
	t._on_tutorial_sell({"sold": 0})
	t._on_tutorial_village_done()
	expect(t._ui._village_pending > 0.0, "selling nothing does not count")
	t._ui._village_pending = 0.0
	t._on_tutorial_sell({"sold": 1})
	t._on_tutorial_village_done()
	expect(t._ui._village_pending == 0.0, "no further visit once practised")
	t.free()
	_unisolate()


# ---- R01 (BALANCE-POLICY-01-AUDIT-STEP03-R01): 실제 낙하 · 복원 · 거리 · 속도 · 쿨타임 · M06 경로 ----

func _r01_carry_n(n: int) -> Array:
	var ids: Array = []
	for i in n:
		var it: ItemInstance = ItemManager.create_item(AXE, 0)
		it.state = ItemInstance.State.CARRIED
		ItemManager.carried_ids.append(it.instance_id)
		ids.append(it.instance_id)
	return ids


func test_r01_bag_overflow_drops_only_excess_last_acquired_max_three() -> void:
	_setup()
	# [보유, 정상 용량, 기대 낙하 수]
	for c in [[18, 15, 3], [17, 15, 2], [16, 15, 1], [15, 15, 0], [14, 12, 2], [12, 10, 2], [9, 10, 0]]:
		ItemManager.carried_ids.clear()
		ItemManager.bag_size = c[1]
		var ids := _r01_carry_n(c[0])
		var before := ItemManager.items.size()
		var dropped := ItemManager.drop_bag_overflow(room.player.global_position)
		expect(dropped == c[2], "carried %d, normal %d: dropped %d (want %d)" % [c[0], c[1], dropped, c[2]])
		expect(ItemManager.carried_ids.size() == c[0] - dropped, "carried count falls by exactly the drops")
		expect(ItemManager.items.size() == before, "no item created or destroyed")
		for k in dropped:
			var it: ItemInstance = ItemManager.items[ids[ids.size() - 1 - k]]
			expect(it.state == ItemInstance.State.INCOMING, "last-acquired item %d is on the floor" % k)
		expect(ItemManager.drop_bag_overflow(room.player.global_position) == 0, "a second call does nothing (no duplicate loss)")
	_teardown()


func test_r01_real_bag_light_expiry_drops_through_the_room_and_refresh_delays_it() -> void:
	_setup()
	ItemManager.bag_size = 15
	MagicService.clear()
	_r01_carry_n(18)
	MagicService._apply_timed(ScrollEffects.find("bag_light"))  # 가방 +3: 18 보유는 정상
	MagicService._process(29.0)
	expect(ItemManager.carried_ids.size() == 18, "no early drop while the scroll is active")
	MagicService._apply_timed(ScrollEffects.find("bag_light"))  # 재발동: 남은 시간에 더한다
	MagicService._process(20.0)
	expect(ItemManager.carried_ids.size() == 18, "refresh keeps the bag at 18 (no early drop)")
	MagicService._process(12.0)  # 만료
	expect(ItemManager.carried_ids.size() == 15, "expiry drops 3 through the room (got %d)" % ItemManager.carried_ids.size())
	MagicService._process(5.0)
	expect(ItemManager.carried_ids.size() == 15, "no repeat drop on later frames")
	MagicService.clear()
	_teardown()


func test_r01_load_with_active_bag_scroll_keeps_items_and_trims_once_position_is_known() -> void:
	_setup()
	ItemManager.bag_size = 15
	MagicService.clear()
	MagicService._apply_timed(ScrollEffects.find("bag_light"))
	var ids := _r01_carry_n(18)
	var total := ItemManager.items.size()
	var d := SaveData.capture(room.shelves, "", true, 0)
	MagicService.clear()  # 주문서는 저장하지 않는다
	ItemManager.carried_ids.clear()
	SaveData.restore(d)
	expect(ItemManager.carried_ids.size() == 18, "restore keeps all 18 carried ids in order")
	expect(ItemManager.bag_trim_pending, "trim waits for the player position (no zero-position drop)")
	room._process(0.0)
	expect(ItemManager.carried_ids.size() == 15 and not ItemManager.bag_trim_pending, "trimmed to normal 15 once the room is ready (got %d)" % ItemManager.carried_ids.size())
	expect(ItemManager.items.size() == total, "no item lost across save and load")
	expect(ItemManager.items[ids[17]].state == ItemInstance.State.INCOMING, "the last acquired item lands on the floor")
	_teardown()


func test_r02_shelf_distances_sum_and_respect_each_condition() -> void:
	_setup()
	ItemManager.carried_ids.clear()
	_r01_carry_n(1)  # C03: 가방에 1개일 때만
	EconomyManager.augments = {"C03": 1, "O01": 1, "O04": 1}
	_shelve(ORE, 0)
	_shelve(ORE, 0)
	var kind := str(ORE.item_id)
	var b := shelf.bounds()
	var mul: float = room._shelf_mul(shelf, "store", kind)
	expect(is_equal_approx(mul, 3.5), "C03 + O01 + O04 = 3.5x (168 px), got %f" % mul)
	expect(StorageService.near_rect(Vector2(b.end.x + 160.0, b.position.y + 10.0), b, mul), "160 px is inside 168 px")
	expect(not StorageService.near_rect(Vector2(b.end.x + 175.0, b.position.y + 10.0), b, mul), "175 px is outside 168 px")
	EconomyManager.augments = {"C03": 1, "O01": 1}
	expect(is_equal_approx(room._shelf_mul(shelf, "store", kind), 2.5), "C03 + O01 = 2.5x (120 px)")
	EconomyManager.augments = {"C03": 1, "O04": 1}
	expect(is_equal_approx(room._shelf_mul(shelf, "store", kind), 3.0), "C03 + O04 = 3.0x (144 px)")
	EconomyManager.augments = {"C03": 1, "O01": 1, "O04": 1}
	_r01_carry_n(1)  # 가방 2개가 되면 C03 해제
	expect(is_equal_approx(room._shelf_mul(shelf, "store", kind), 2.5), "C03 drops out when two items are carried (O01 + O04 = 2.5x)")
	EconomyManager.augments = {}
	expect(is_equal_approx(room._shelf_mul(shelf, "store", kind), 1.0), "no effect = 1.0x (48 px)")

	# 꺼내기: O05 + R03 (요청 잔여 25% 이하, 해당 품목)
	EconomyManager.augments = {"O05": 1, "R03": 1}
	_quest(ORE)
	var q = EconomyManager.v22_quest()
	q.remaining = 5.0
	var item: ItemInstance = ItemManager.items[shelf.state.slot_items[0][0]]
	room.player.global_position = Vector2(b.end.x + 120.0, b.position.y + 10.0)
	expect(room._take_ok(shelf, item), "O05 + R03 = 3x (144 px) reaches 120 px")
	room.player.global_position = Vector2(b.end.x + 150.0, b.position.y + 10.0)
	expect(not room._take_ok(shelf, item), "150 px is beyond 144 px")
	EconomyManager.augments = {}
	room.player.global_position = Vector2(b.end.x + 120.0, b.position.y + 10.0)
	expect(not room._take_ok(shelf, item), "without effects the take reach is 48 px")
	_teardown()


func test_r04_speed_real_path_adds_scroll_and_v22_without_cap() -> void:
	_setup()
	MagicService.clear()
	MetaService.levels["speed"] = 3  # +45%
	EconomyManager.augments = {"speed": 1}  # 구형 +10%
	var p = room.player
	var base: float = p.move_speed
	expect(is_equal_approx(p.current_speed(), base * 1.55), "skill 45 + augment 10 = x1.55 (got %f)" % p.current_speed())
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	expect(is_equal_approx(p.current_speed(), base * 2.55), "speed x2 adds +1.0 (x2.55)")
	MagicService._apply_timed(ScrollEffects.find("speed_half"))
	expect(is_equal_approx(p.current_speed(), base * 1.05), "same group: last (half) wins, -0.5 (x1.05)")
	MagicService._process(31.0)
	expect(is_equal_approx(p.current_speed(), base * 1.55), "expiry restores x1.55")
	EconomyManager.augments = {"speed": 1, "M02": 1, "M05": 1, "O03": 1}
	EconomyManager.v22_timers["M02"] = 2.0
	EconomyManager.v22_timers["M05"] = 4.0
	EconomyManager.v22_timers["O03"] = 3.0
	expect(is_equal_approx(p.current_speed(), base * (1.0 + 0.1 + 0.45 + 0.85)), "V2.2 move 0.85 is uncapped (got %f)" % p.current_speed())
	MagicService.clear()
	_teardown()


func test_r03_cooldown_a01_a04_same_target_order_invariant_and_no_cumulative_cap() -> void:
	# 같은 대상 (auto_pick, 최초 30초, 현재 20초), 같은 시점, 같은 발동 횟수
	for order in ["a01_first", "a04_first"]:
		_setup()
		MetaService.levels["auto_pick"] = 1
		EconomyManager.augments = {"A01": 1, "A04": 1}
		room._auto_cd = 20.0
		room._find_cd = 0.0
		room._sort_cd = 0.0
		EconomyManager.v22_a04_last = "auto_pick"
		EconomyManager.v22_a01_bonus = 1
		if order == "a01_first":
			room._v22_a01_apply()
			room._v22_a04_on_use("find_same")
		else:
			room._v22_a04_on_use("find_same")
			room._v22_a01_apply()
		expect(is_equal_approx(room._auto_cd, 12.0), "%s: 20 - 2 - 6 = 12 (got %f)" % [order, room._auto_cd])
		_teardown()

	_setup()
	MetaService.levels["auto_pick"] = 1
	EconomyManager.augments = {"A04": 1}
	room._auto_cd = 30.0
	for i in 3:  # 발동 3회: 누적 18초 (기존 40% = 12초 상한을 넘는다)
		EconomyManager.v22_a04_last = "auto_pick"
		room._v22_a04_on_use("find_same")
	expect(is_equal_approx(room._auto_cd, 12.0), "three cuts of 6 s go past 40 %% (got %f)" % room._auto_cd)
	for i in 5:
		EconomyManager.v22_a04_last = "auto_pick"
		room._v22_a04_on_use("find_same")
	expect(room._auto_cd == 0.0, "clamped at zero, never negative (got %f)" % room._auto_cd)
	_teardown()


func test_r05_m06_search_reaches_with_the_current_pickup_range() -> void:
	_setup()
	ItemManager.carried_ids.clear()
	EconomyManager.v22_mode = true
	MagicService.clear()
	EconomyManager.v22_path = [[0.0, Vector2(300.0, 300.0)]]
	var it: ItemInstance = room.add_item(ORE, Vector2(300.0, 300.0))
	it.world_position = Vector2(330.0, 300.0)  # 경로 점에서 30 px
	room._v22_m06_extra()
	expect(not ItemManager.carried_ids.has(it.instance_id), "base 24 px does not reach 30 px")
	MagicService._apply_timed(ScrollEffects.find("pickup_range_x2"))  # 현재 줍기 범위 48 px
	room._v22_m06_extra()
	expect(ItemManager.carried_ids.has(it.instance_id), "current range 48 px reaches 30 px")
	MagicService.clear()
	_teardown()


# ---- R01 최소 보완 (BALANCE-POLICY-01-AUDIT-STEP04): C04 조건부 줍기 거리와 M06 실제 경로 · 낙하 대기 전이 ----

func test_step04_m06_applies_c04_per_candidate_only_to_the_kind_being_carried() -> void:
	_setup()
	MagicService.clear()
	EconomyManager.v22_mode = true
	EconomyManager.augments = {"C04": 1, "M06": 1}
	ItemManager.carried_ids.clear()
	_r01_carry_n(0)
	var held: ItemInstance = ItemManager.create_item(ORE, 0)  # 보자기에 든 구리 광석 → 같은 종류 C04 대상
	held.state = ItemInstance.State.CARRIED
	ItemManager.carried_ids.append(held.instance_id)
	EconomyManager.v22_path = [[0.0, Vector2(300.0, 300.0)]]
	var same: ItemInstance = room.add_item(ORE, Vector2(300.0, 300.0))
	same.world_position = Vector2(330.0, 300.0)  # 경로 점에서 30 px (C04 적용 시 48 px 도달)
	var other: ItemInstance = room.add_item(AXE, Vector2(300.0, 300.0))
	other.world_position = Vector2(300.0, 330.0)  # 30 px (C04 미적용 시 24 px 미도달)
	ItemManager.action_source = "direct"
	room._v22_m06_extra()
	expect(ItemManager.carried_ids.has(same.instance_id), "same kind: C04 doubles the reach to 48 px and M06 takes it")
	expect(not ItemManager.carried_ids.has(other.instance_id), "other kind: no C04 bonus, 30 px is out of the 24 px reach")
	ItemManager.action_source = "auto"
	var auto_item: ItemInstance = room.add_item(ORE, Vector2(300.0, 300.0))
	auto_item.world_position = Vector2(330.0, 300.0)
	room._v22_m06_extra()
	expect(not ItemManager.carried_ids.has(auto_item.instance_id), "auto pick context: C04 is not applied, same as before")
	ItemManager.action_source = "direct"
	ItemManager.carried_ids.clear()
	_teardown()


## SIM-FIX-01 P02: M06 은 주문서를 줍지 않고, 선정과 실제 줍기가 같은 기준점 (경로 점) 을 쓴다
func test_sim_fix01_m06_skips_scroll_and_picks_from_the_path_point() -> void:
	_setup()
	MagicService.clear()
	EconomyManager.v22_mode = true
	EconomyManager.augments = {"M06": 1}
	ItemManager.carried_ids.clear()
	_r01_carry_n(0)
	ItemManager.action_source = "direct"
	var scroll_data: ItemData = load("res://data/items/%s.tres" % ScrollEffects.SCROLL_ITEM_ID)
	EconomyManager.v22_path = [[0.0, Vector2(300.0, 300.0)]]
	var scroll: ItemInstance = room.add_item(scroll_data, Vector2(300.0, 300.0))
	scroll.world_position = Vector2(300.0, 300.0)
	var ore: ItemInstance = room.add_item(ORE, Vector2(300.0, 300.0))
	ore.world_position = Vector2(300.0, 310.0)  # 경로 점에서 10 px (기본 반경 안)
	room._v22_m06_extra()
	expect(not ItemManager.carried_ids.has(scroll.instance_id), "M06 never takes a scroll item")
	expect(ItemManager.carried_ids.has(ore.instance_id), "M06 takes an in-range item from the path point")
	_teardown()


func test_step04_bag_trim_is_idempotent_and_leaves_no_pending_state_after_success() -> void:
	_setup()
	ItemManager.bag_size = 15
	ItemManager.carried_ids.clear()
	_r01_carry_n(17)
	ItemManager.bag_trim_pending = true
	var pos: Vector2 = room.player.global_position
	expect(ItemManager.apply_pending_bag_trim(pos) == 2, "17 over 15 drops 2 on the pending pass")
	expect(not ItemManager.bag_trim_pending, "successful pass clears the pending state")
	expect(ItemManager.apply_pending_bag_trim(pos) == 0, "no pending state means no second drop")
	expect(ItemManager.carried_ids.size() == 15, "bag ends at normal capacity 15")
	_teardown()


## ---- COVERAGE-IMPROVE-08: 창고 입력 (실제 입력 이벤트) ----

## push_input 은 헤드리스에서 마우스 위치를 갱신하지 않는다. Input 을 거쳐야 위치 · GUI · _unhandled_input 이 실제와 같다
func _send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _move_to(at: Vector2, mask := 0, relative := Vector2.ZERO) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	ev.button_mask = mask
	ev.relative = relative  # 끌기 시작 판정은 누른 채 움직인 거리로 한다
	_send(ev)


func _button(button: MouseButton, at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.position = at
	ev.global_position = at
	ev.pressed = pressed
	_send(ev)


func _click_at(button: MouseButton, at: Vector2) -> void:
	_move_to(at)
	_button(button, at, true)
	_button(button, at, false)


func _input_setup() -> void:
	_setup()
	tree.root.size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame


## 월드 좌표를 마우스 입력 좌표로 바꾼다
func _screen(world: Vector2) -> Vector2:
	return tree.root.get_final_transform() * room.get_canvas_transform() * world


func _left(world: Vector2) -> void:
	_click_at(MOUSE_BUTTON_LEFT, _screen(world))


func _key_event(key: Key, pressed: bool, echo := false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = pressed
	ev.echo = echo
	Input.parse_input_event(ev)
	await tree.process_frame
	await tree.process_frame


func _floor_item(offset := Vector2(0, 20)) -> ItemInstance:
	return _spawn(AXE, offset)


func _item_at(item: ItemInstance) -> Vector2:
	return room.to_global(room.views[item.instance_id].position)


func _front_shelf() -> void:
	room.player.position = Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y + 20)


func test_cov08_left_click_picks_floor_items_and_opens_shelf_and_zone_windows() -> void:
	await _input_setup()
	var near := _floor_item()
	var far := _floor_item(Vector2(300, 100))
	await tree.process_frame
	_left(_item_at(near))
	expect(near.state == ItemInstance.State.CARRIED and ItemManager.carried_ids == [near.instance_id], "click picks an item in range")
	_left(_item_at(far))
	expect(far.state == ItemInstance.State.INCOMING and ItemManager.carried_ids.size() == 1, "an item out of range stays on the floor")

	var target := shelf.bounds().get_center()
	_left(target)
	expect(not room.inventory_open(), "a shelf click from far away opens nothing")
	_front_shelf()
	await tree.process_frame
	_left(target)
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == shelf, "a click in front of the shelf opens its window")
	room.close_inventory()

	var zone := WorldView.delivery_zone().get_center()
	room.player.position = Vector2(260, 300)
	await tree.process_frame
	_left(zone)
	expect(not room.inventory_open(), "a zone click without standing on it opens nothing")
	room.player.position = zone
	await tree.process_frame
	_left(zone)
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.ZONE, "standing on the zone a click opens the zone window")
	expect(_alive() == 2 and ItemManager.carried_ids == [near.instance_id], "nothing lost or duplicated")
	_teardown()


func test_cov08_unrelated_and_repeated_input_does_not_act_twice() -> void:
	await _input_setup()
	var first := _floor_item()
	var second := _floor_item(Vector2(8, 20))
	await tree.process_frame
	var at := _screen(_item_at(first))
	for button in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_click_at(button, at)
	_button(MOUSE_BUTTON_LEFT, at, false)
	_move_to(at)
	expect(ItemManager.carried_ids.is_empty() and not room.inventory_open(), "other buttons, a lone release and motion do nothing")

	await _key_event(KEY_SPACE, true)
	for i in 3:
		await _key_event(KEY_SPACE, true, true)
	await _key_event(KEY_SPACE, false)
	expect(ItemManager.carried_ids.size() == 1, "a held Space picks one item, got %d" % ItemManager.carried_ids.size())

	_front_shelf()
	await tree.process_frame
	await _key_event(KEY_E, true)
	for i in 3:
		await _key_event(KEY_E, true, true)
	expect(room.inventory_open(), "a held E opens once and does not flicker shut")
	await _key_event(KEY_E, false)
	expect(room.inventory.mode == InventoryMode.Mode.SHELF, "precondition: shelf window")
	var carried := ItemManager.carried_ids.duplicate()
	var rest := second if first.state == ItemInstance.State.CARRIED else first
	rest.world_position = room.player.position
	room.views[rest.instance_id].position = room.player.position
	await _key_event(KEY_SPACE, true)
	await _key_event(KEY_SPACE, false)
	expect(ItemManager.carried_ids == carried and rest.state == ItemInstance.State.INCOMING, "Space does not pick up while the shelf window is open")
	_left(shelf.bounds().get_center())
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.SHELF, "clicking the shelf again keeps the window")
	room.close_inventory()
	room.player.position = Vector2(260, 300)
	rest.world_position = Vector2(260, 320)
	room.views[rest.instance_id].position = room.to_local(Vector2(260, 320))
	await tree.process_frame
	_left(_item_at(rest))
	expect(rest.state == ItemInstance.State.CARRIED, "control: a left click does reach the room")
	expect(_alive() == 2 and ItemManager.carried_ids.size() == 2, "nothing lost or duplicated")
	_teardown()


func test_cov08_input_taken_by_the_window_or_pause_does_not_reach_the_room() -> void:
	await _input_setup()
	var beside := _floor_item()
	await tree.process_frame
	room.open_inventory()
	await tree.process_frame
	var panel: Control = room.inventory.find_child("BagPanel", true, false)
	expect(not panel.get_global_rect().has_point(_screen(_item_at(beside))), "precondition: the item is beside the panel")
	_left(_item_at(beside))
	expect(beside.state == ItemInstance.State.CARRIED and room.inventory_open(), "a click beside the window reaches the room")
	var under := _floor_item()
	await tree.process_frame
	var spot := panel.get_global_rect().get_center() + Vector2(0, 60)
	var world: Vector2 = room.get_canvas_transform().affine_inverse() * spot
	room.player.position = world + Vector2(0, -20)
	under.world_position = world
	room.views[under.instance_id].position = room.to_local(world)
	await tree.process_frame
	_left(world)
	expect(under.state == ItemInstance.State.INCOMING and room.inventory_open(), "a click on the bag panel does not pick the item under it")

	tree.paused = true
	room.close_inventory()
	_left(world)
	await _key_event(KEY_SPACE, true)
	await _key_event(KEY_SPACE, false)
	await _key_event(KEY_E, true)
	await _key_event(KEY_E, false)
	expect(under.state == ItemInstance.State.INCOMING and not room.inventory_open(), "while paused nothing reaches the room")
	tree.paused = false
	await tree.process_frame
	await tree.process_frame
	expect(under.state == ItemInstance.State.INCOMING and not room.inventory_open(), "paused input is not replayed afterwards")
	_left(world)
	expect(under.state == ItemInstance.State.CARRIED, "control: the same click picks it once nothing is in the way")
	_teardown()


## ---- COVERAGE-IMPROVE-09: 인벤토리 창 위 우클릭 ----

func _right_on(control: Control, offset := Vector2.ZERO) -> void:
	_click_at(MOUSE_BUTTON_RIGHT, control.get_global_rect().get_center() + offset)


func test_cov09_right_click_on_panels_and_cells_closes_once_and_moves_nothing() -> void:
	await _input_setup()
	var signals := [0]
	room.inventory.right_clicked.connect(func() -> void: signals[0] += 1)
	var held := _carry(AXE)
	var stored := _shelve(AXE)
	var places := func() -> Array:
		return [held.state, held.instance_id in ItemManager.carried_ids, stored.state, _slot_count(), _alive()]
	var before: Array = places.call()
	var win := room.inventory

	room.player.position = Vector2(260, 300)
	var spots := {
		"bag cell with an item": func() -> Control: return win.bag_slot(0),
		"empty bag cell": func() -> Control: return win.bag_slot(1),
		"close button": func() -> Control: return win.find_child("BagCloseFrame", true, false).get_child(0),
	}
	for name: String in spots:
		room.open_inventory()
		await tree.process_frame
		var count: int = signals[0]
		_right_on(spots[name].call())
		expect(not room.inventory_open() and signals[0] == count + 1, "%s: closes once" % name)

	_front_shelf()
	await tree.process_frame
	for name in ["shelf panel", "shelf cell with an item"]:
		room.toggle_shelf()
		await tree.process_frame
		await tree.process_frame
		expect(win.mode == InventoryMode.Mode.SHELF, "precondition: shelf window")
		var count: int = signals[0]
		if name == "shelf panel":
			var panel: Control = win.find_child("ShelfPanel", true, false)
			_click_at(MOUSE_BUTTON_RIGHT, panel.get_global_rect().position + Vector2(8, 8))
		else:
			_right_on(win.shelf_cell(0, 0))
		expect(not room.inventory_open() and signals[0] == count + 1, "%s: closes once" % name)
		await tree.process_frame
		expect(not room.player.locked, "%s: the player can move again" % name)
	expect(places.call() == before, "no item moved: %s -> %s" % [str(before), str(places.call())])
	_teardown()


func test_cov09_right_click_on_the_zone_window_closes_and_it_reopens_cleanly() -> void:
	await _input_setup()
	var signals := [0]
	room.inventory.right_clicked.connect(func() -> void: signals[0] += 1)
	var held := _carry(AXE)
	var given := _carry(AXE)
	_quest(AXE, 2)
	room.player.position = WorldView.delivery_zone().get_center()
	await tree.process_frame
	expect(int(_drop("zone", "bag", given)["moved"]) == 1, "precondition: one item waits in the zone")
	var waiting := DungeonManager.delivery.items.size()
	var win := room.inventory
	for name in ["zone panel", "zone cell with an item"]:
		room.toggle_shelf()
		await tree.process_frame
		await tree.process_frame
		expect(win.mode == InventoryMode.Mode.ZONE and room.player.locked, "precondition: zone window")
		var count: int = signals[0]
		if name == "zone panel":
			var panel: Control = win.find_child("ZonePanel", true, false)
			_click_at(MOUSE_BUTTON_RIGHT, panel.get_global_rect().position + Vector2(8, 8))
		else:
			_right_on(win.zone_cell(0))
		expect(not room.inventory_open() and room.shelf_closed_by_key and signals[0] == count + 1, "%s: closes once" % name)
		await tree.process_frame
		expect(not room.player.locked, "%s: unlocked" % name)
	expect(DungeonManager.delivery.items.size() == waiting and held.state == ItemInstance.State.CARRIED and _alive() == 2, "zone and bag unchanged")

	room.player.position = Vector2(260, 300)
	await tree.process_frame
	_click_at(MOUSE_BUTTON_RIGHT, Vector2(20, 20))
	await tree.process_frame
	expect(room.inventory_open() and win.mode == InventoryMode.Mode.BAG, "the next right click reopens the bag")
	await _key_event(KEY_E, true)
	await _key_event(KEY_E, false)
	expect(not room.inventory_open(), "E works right after a right-click close")
	_teardown()


## 실제 우클릭은 엔진 GUI 가 끌기를 취소하며 먹으므로 방의 gui_is_dragging() 검사까지 오지 않는다. 결과만 본다
func test_cov09_right_click_during_a_drag_keeps_the_window_and_the_item() -> void:
	await _input_setup()
	var item := _carry(AXE)
	room.open_inventory()
	await tree.process_frame
	await tree.process_frame
	var from := room.inventory.bag_slot(0).get_global_rect().get_center()
	var to := room.inventory.bag_slot(2).get_global_rect().get_center()
	_move_to(from)
	_button(MOUSE_BUTTON_LEFT, from, true)
	for at in [from + Vector2(20, 0), to]:
		_move_to(at, MOUSE_BUTTON_MASK_LEFT, at - from)
		await tree.process_frame
	expect(tree.root.gui_is_dragging(), "precondition: a real drag is in progress")
	_button(MOUSE_BUTTON_RIGHT, to, true)
	_button(MOUSE_BUTTON_RIGHT, to, false)
	await tree.process_frame
	expect(room.inventory_open(), "right click during a drag does not close the window")
	_button(MOUSE_BUTTON_LEFT, to, false)
	await tree.process_frame
	await tree.process_frame
	expect(not tree.root.gui_is_dragging(), "the drag ends")
	expect(item.state == ItemInstance.State.CARRIED and ItemManager.carried_ids == [item.instance_id] and _alive() == 1, "one item, still in the bag")
	_right_on(room.inventory.bag_slot(0))
	expect(not room.inventory_open(), "the next right click closes normally")
	_teardown()


## ---- COVERAGE-IMPROVE-10: 마우스 끌어 놓기 (실제 입력, 1280×720 · 1920×1080) ----

func _ui_at(control: Control) -> Vector2:
	return tree.root.get_final_transform() * control.get_global_rect().get_center()


func _drag(from: Vector2, to: Vector2) -> void:
	_move_to(from)
	_button(MOUSE_BUTTON_LEFT, from, true)
	for at in [from + Vector2(30, 0), to]:
		_move_to(at, MOUSE_BUTTON_MASK_LEFT, at - from)
		await tree.process_frame
	_button(MOUSE_BUTTON_LEFT, to, false)
	await tree.process_frame
	await tree.process_frame


func _resize(size: Vector2i) -> void:
	tree.root.size = size
	await tree.process_frame
	await tree.process_frame
	expect(is_equal_approx(tree.root.get_final_transform().get_scale().x, size.x / 1280.0), "precondition: stretched to %s" % str(size))


## UI-STORAGE-SIZE-01: 선반 칸은 아이콘 밖 가장자리를 눌러도 그 아이템만 고르고, 두 개를 골라 끌어 꺼낸다. 닫았다 열면 고름이 없다
func test_shelf_cell_edges_select_and_take_out_two_items() -> void:
	await _input_setup()
	await _resize(Vector2i(1920, 1080))
	_front_shelf()
	_fill_slot(ORE, 0)
	room.toggle_shelf()
	await tree.process_frame
	await tree.process_frame
	var win := room.inventory
	var xf := tree.root.get_final_transform()
	var last: ItemSlot = win.shelf_cell(0, 5)
	var beside: ItemSlot = win.shelf_cell(0, 4)
	var want := [last.item_id, beside.item_id]
	_click_at(MOUSE_BUTTON_LEFT, xf * (last.get_global_rect().position + Vector2(2, 2)))
	expect(win.selected_ids() == [want[0]], "cell corner outside the icon picks that item: %s" % [win.selected_ids()])
	_click_at(MOUSE_BUTTON_LEFT, xf * (beside.get_global_rect().end - Vector2(2, 2)))
	expect(win.selected_ids() == want, "second pick from the opposite corner: %s" % [win.selected_ids()])
	await _drag(_ui_at(win.shelf_cell(0, 5)), _ui_at(win.bag_slot(0)))
	expect(ItemManager.carried_ids.size() == 2 and want.all(func(id: int) -> bool: return ItemManager.carried_ids.has(id)), "both taken out: %s" % [ItemManager.carried_ids])
	_click_at(MOUSE_BUTTON_LEFT, _ui_at(win.bag_slot(0)))
	expect(win.selected_ids().size() == 1, "precondition: something selected")
	room.close_inventory()
	room.toggle_shelf()
	await tree.process_frame
	expect(win.selected_ids().is_empty(), "reopened without a selection")


func test_cov10_mouse_drag_moves_items_between_bag_and_shelf_at_both_sizes() -> void:
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		await _input_setup()
		await _resize(size)
		var a := _carry(AXE)
		var b := _carry(AXE)
		var places := func() -> Array:
			return [a.state, b.state, ItemManager.carried_ids.size(), _slot_count(), _alive()]
		_front_shelf()
		room.toggle_shelf()
		await tree.process_frame
		await tree.process_frame
		var win := room.inventory
		_click_at(MOUSE_BUTTON_LEFT, _ui_at(win.bag_slot(0)))
		_click_at(MOUSE_BUTTON_LEFT, _ui_at(win.bag_slot(1)))
		expect(win.selected_ids().size() == 2, "%s: two cells picked by clicking" % str(size))
		await _drag(_ui_at(win.bag_slot(0)), _ui_at(win._shelf_row(0)))  # 빈 줄은 줄 전체가 놓는 자리
		expect(places.call() == [ItemInstance.State.STORED, ItemInstance.State.STORED, 0, 2, 2], "%s: both stored %s" % [str(size), str(places.call())])
		await _drag(_ui_at(win.shelf_cell(0, 0)), _ui_at(win.bag_slot(0)))
		expect(ItemManager.carried_ids.size() == 1 and _slot_count() == 1 and _alive() == 2, "%s: one taken back %s" % [str(size), str(places.call())])

		_fill_slot(ORE, 0)
		room._show_inventory_shelf()
		await tree.process_frame
		var before: Array = places.call()
		await _drag(_ui_at(win.bag_slot(0)), _ui_at(win._shelf_row(0)))
		expect(places.call() == before, "%s: a full row refuses and nothing moves %s" % [str(size), str(places.call())])
		await _drag(_ui_at(win.bag_slot(0)), tree.root.get_final_transform() * Vector2(8, 8))
		expect(places.call() == before and not tree.root.gui_is_dragging(), "%s: released outside every target" % str(size))
		_teardown()


func test_cov10_mouse_drag_drops_to_the_floor_and_into_the_zone() -> void:
	await _input_setup()
	var item := _carry(AXE)
	var other := _carry(AXE)
	room.player.position = Vector2(260, 300)
	room.open_inventory()
	await tree.process_frame
	await tree.process_frame
	var win := room.inventory
	await _drag(_ui_at(win.bag_slot(0)), Vector2(900, 400))
	expect(item.state == ItemInstance.State.INCOMING and ItemManager.carried_ids == [other.instance_id] and _alive() == 2, "dropped on the map")
	room.close_inventory()

	var keep := _carry(ORE)  # 보자기가 비면 전달 창이 닫히므로 하나를 남긴다 (전달 영역 위에는 물건이 놓이지 않는다)
	expect(keep.state == ItemInstance.State.CARRIED, "precondition: second item in the bag")
	_quest(AXE, 3)
	room.player.position = WorldView.delivery_zone().get_center()
	await tree.process_frame
	room.toggle_shelf()
	await tree.process_frame
	await tree.process_frame
	expect(win.mode == InventoryMode.Mode.ZONE, "precondition: zone window")
	await _drag(_ui_at(win.bag_slot(0)), _ui_at(win.find_child("Drop_zone", true, false)))
	expect(ItemManager.carried_ids == [keep.instance_id] and DungeonManager.delivery.items.size() == 1 and _alive() == 3 and room.inventory_open(), "put into the zone")
	await _drag(_ui_at(win.zone_cell(0)), _ui_at(win.bag_slot(1)))
	expect(ItemManager.carried_ids == [keep.instance_id, other.instance_id] and DungeonManager.delivery.items.is_empty() and _alive() == 3, "taken back from the zone: %s" % str(ItemManager.carried_ids))
	_teardown()


## ---- COVERAGE-IMPROVE-12 P06: 새 게임 버튼 경로 (실제 입력 · 실제 장면 전환) ----

func _menu_with_new_game() -> Button:
	var menu: Control = load(MENU).instantiate()
	tree.root.add_child(menu)
	tree.current_scene = menu
	for i in 3:
		await tree.process_frame
	return menu.find_child("NewGameButton", true, false) as Button


func _tap_key(key: Key) -> void:
	await _key_event(key, true)
	await _key_event(key, false)
	for i in 3:
		await tree.process_frame


func _scene_path() -> String:
	return "" if tree.current_scene == null else tree.current_scene.scene_file_path


func _drop_current_scene() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()


func test_cov12_new_game_button_routes_by_player_history() -> void:
	var settings := SaveService.settings_path
	var meta := {"points": MetaService.points, "rebirths": MetaService.rebirths, "codex_items": MetaService.codex_items,
		"codex_skills": MetaService.codex_skills, "codex_augments": MetaService.codex_augments, "codex_scrolls": MetaService.codex_scrolls}
	var cases := [
		["new player", {}, 0, PrologueRoute.HOST_SCENE, GAME],
		["prologue seen", {"prologue_seen": true}, 0, TUTORIAL, GAME],
		["prologue and tutorial done", {"prologue_seen": true, "tutorial_done": true}, 0, GAME, ""],
		["player with points, never saw the prologue", {}, 5, GAME, ""],
	]
	for c in cases:
		_isolate()
		SaveService.settings_path = DIR + "settings_cov12.cfg"
		var cfg := ConfigFile.new()
		for key: String in c[1]:
			cfg.set_value("progress", key, c[1][key])
		cfg.save(SaveService.settings_path)
		MetaService.points = c[2]
		MetaService.rebirths = 0
		for field in ["codex_items", "codex_skills", "codex_augments", "codex_scrolls"]:
			MetaService.set(field, [])
		GameSession.after_tutorial_scene = "leftover"
		var button := await _menu_with_new_game()
		button.grab_focus()
		await _tap_key(KEY_ENTER)
		# 튜토리얼 씬은 넘겨받은 값을 next_scene 으로 옮기고 비운다
		var after: String = GameSession.after_tutorial_scene
		if _scene_path() == TUTORIAL:
			after = tree.current_scene.next_scene
		expect(_scene_path() == c[3] and after == c[4], "%s -> %s / %s" % [c[0], _scene_path(), after])
		_drop_current_scene()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "settings_cov12.cfg"))
		SaveService.settings_path = settings
		_unisolate()

	# 진행 중인 판이 있으면 확인창: 기본은 취소, 확정해야 시작한다
	_isolate()
	MetaService.points = 7
	SaveService.save_point("dungeon_clear")
	var before := FileAccess.get_file_as_bytes(SaveService.path)
	var button := await _menu_with_new_game()
	button.grab_focus()
	await _tap_key(KEY_ENTER)
	var dialogs := tree.current_scene.find_children("*", "NewGameConfirm", true, false)
	expect(dialogs.size() == 1 and dialogs[0].visible and _scene_path() == MENU, "a run in progress asks first")
	await _tap_key(KEY_ENTER)
	expect(not dialogs[0].visible and _scene_path() == MENU and FileAccess.get_file_as_bytes(SaveService.path) == before, "the default answer keeps the run")
	button.grab_focus()
	await _tap_key(KEY_ENTER)
	await tree.create_timer(NewGameConfirm.ARM_SECONDS + 0.15).timeout
	await _tap_key(KEY_TAB)
	await _tap_key(KEY_ENTER)
	expect(_scene_path() == GAME and not GameSession.continue_requested and MetaService.points == 7, "confirming starts a new run and keeps the points: %s" % _scene_path())
	_drop_current_scene()
	_unisolate()
	for field: String in meta:
		MetaService.set(field, meta[field])


## ---- COVERAGE-IMPROVE-13·14·15: 핵심 플레이 잔여 경로 ----

func test_cov13_dragging_between_shelf_slots_never_loses_or_copies_an_item() -> void:
	_setup()
	_front_shelf()
	room.shelf = shelf
	var moving := _shelve(ORE, 1)
	_fill_slot(AXE, 0)
	expect(room._take_ok(shelf, moving), "precondition: in reach, so only the slot rules decide")
	var full := _slot_count()
	var alive := _alive()
	expect(_drop("shelf:0", "shelf:1", moving)["moved"] == 0, "a full slot refuses the item")
	expect(moving.state == ItemInstance.State.STORED and moving.slot_index == 1 and _slot_count() == full and _alive() == alive, "it stays where it was")
	_drop("shelf:1", "shelf:1", moving)
	expect(moving.slot_index == 1 and shelf.state.slot_items[1] == [moving.instance_id], "dropping on its own slot changes nothing")
	expect(_drop("shelf:2", "shelf:1", moving)["moved"] == 1, "control: an empty slot takes it")
	expect(moving.slot_index == 2 and shelf.state.slot_items[1].is_empty() and shelf.state.slot_items[2] == [moving.instance_id] and _slot_count() == full, "moved exactly once")
	_teardown()


func test_cov14_collapse_protections_block_one_drop_each() -> void:
	for guard in ["skill", "R07"]:
		_setup()
		if guard == "skill":
			MetaService.levels = {"guard": 1}
		else:
			EconomyManager.augments = {"R07": 1}
		for i in 4:
			_shelve(ORE, i % 3)
		var stored := _slot_count()
		DungeonManager.hero_collapsed.emit(1)
		expect(_slot_count() == stored and stored == 4, "%s: nothing falls the first time" % guard)
		DungeonManager.hero_collapsed.emit(2)
		var expected := stored - int(round(stored * MetaService.collapse_drop_ratio()))
		expect(_slot_count() == expected and expected < stored and _alive() == stored, "%s: the next collapse drops, nothing is lost (%d -> %d)" % [guard, stored, _slot_count()])
		_teardown()


func test_cov14_enter_ends_village_selling_once_and_advances_one_dungeon() -> void:
	_setup()
	for i in 6:
		_spawn(AXE, Vector2(200, 0))
	var before: int = DungeonManager.flow.dungeon_no
	ui._open_village()
	expect(ui.village.state == VillageFlow.State.SELL, "precondition: selling")
	var finished := [0]
	ui.village.sell_finished.connect(func(_r: Dictionary) -> void: finished[0] += 1)
	ui.set_process(true)
	for i in 3:
		await tree.process_frame
	expect(ui.village.state == VillageFlow.State.SELL, "control: selling does not end by itself this soon")
	await _tap_key(KEY_ENTER)
	expect(finished[0] == 1 and not ui._village_active and ui.village.state == VillageFlow.State.CLOSED, "Enter ends and closes the sale at once")
	await _tap_key(KEY_ENTER)
	await _tap_key(KEY_ENTER)
	expect(finished[0] == 1, "one result, got %d" % finished[0])
	expect(not ui._village_active and DungeonManager.flow.dungeon_no == before + 1, "exactly one dungeon later: %d -> %d" % [before, DungeonManager.flow.dungeon_no])
	ui.set_process(false)
	_teardown()


func test_cov14_dungeon_clear_closes_an_open_shelf_window_before_the_offer() -> void:
	_setup()
	_front_shelf()
	await tree.process_frame
	await _tap_key(KEY_E)
	expect(room.inventory_open(), "precondition: shelf window open")
	EconomyManager.v22_mark_pending(1)
	DungeonManager.dungeon_completed.emit(1)
	await tree.process_frame
	expect(not room.inventory_open() and room.growth._open and tree.paused, "only the offer is open")
	room.growth.close()
	_teardown()


func test_cov15_space_eats_a_floor_scroll_even_with_a_full_bag() -> void:
	_setup()
	ItemManager.bag_size = 1
	while ItemManager.has_room():
		_carry(ORE)
	var bag := ItemManager.carried_ids.duplicate()
	var scroll := _spawn(load("res://data/items/%s.tres" % ScrollEffects.SCROLL_ITEM_ID))
	var used := EconomyManager.stat("scroll")
	await _tap_key(KEY_SPACE)
	expect(scroll.state == ItemInstance.State.SOLD and EconomyManager.stat("scroll") == used + 1, "read once on the spot")
	expect(ItemManager.carried_ids == bag, "it never enters the bag")
	await _tap_key(KEY_SPACE)
	expect(EconomyManager.stat("scroll") == used + 1, "a second press finds nothing to read")
	var effect: Dictionary = ScrollEffects.find("sp_random")
	for i in 8:
		var sp := EconomyManager.run_sp
		room.debug_apply_scroll("sp_random")
		var got := EconomyManager.run_sp - sp
		expect(got >= int(effect["sp_min"]) and got <= int(effect["sp_max"]), "inspiration pays within its range: %d" % got)
	_teardown()


func test_cov15_skill_keys_respect_locks_and_cooldowns() -> void:
	_setup()
	await _tap_key(KEY_4)
	await _tap_key(KEY_SHIFT)
	expect(DungeonManager.stop_left == 0.0 and DungeonManager.stop_cd == 0.0 and room.player.dash_wait() == 0.0, "locked skills do nothing")
	MetaService.levels = {"time_stop": 1, "dash": 1}
	await _tap_key(KEY_4)
	expect(DungeonManager.stop_left > 0.0 and DungeonManager.stop_cd > 0.0, "key 4 stops time")
	DungeonManager.stop_left = 1.0
	await _tap_key(KEY_4)
	expect(DungeonManager.stop_left == 1.0, "pressing again does not restart the stop")
	DungeonManager.stop_left = 0.0
	await _tap_key(KEY_4)
	expect(DungeonManager.stop_left == 0.0, "still cooling down")
	await _tap_key(KEY_SHIFT)
	var wait: float = room.player.dash_wait()
	expect(wait > 0.0, "Shift dashes")
	await tree.create_timer(0.4).timeout
	await _tap_key(KEY_SHIFT)
	expect(room.player.dash_wait() < wait, "a press during cooldown does not restart it: %f / %f" % [room.player.dash_wait(), wait])
	_teardown()


func test_cov15_restoring_an_expanded_shelf_keeps_every_item() -> void:
	_setup()
	var slots := shelf.state.slot_count
	expect(room.add_slot_next() and shelf.state.slot_count == slots + 1, "precondition: one extra slot")
	var first := _shelve(ORE, 0)
	var extra := _shelve(AXE, slots)
	var layout: Array = room._capture_shelves()
	room.restore_layout(layout)
	await tree.process_frame
	var st: FacilityState = room.shelves[0].state
	expect(st.slot_count == slots + 1, "the extra slot comes back: %d" % st.slot_count)
	expect(st.slot_items[0] == [first.instance_id] and st.slot_items[slots] == [extra.instance_id], "items are in the same slots")
	expect(room.views.has(extra.instance_id) and _alive() == 2, "nothing lost or copied")
	_teardown()


## ---- COVERAGE-IMPROVE-16: 잔여 위험 ----

func test_cov16_delayed_intake_arrives_once_after_the_hold() -> void:
	DungeonManager.reset_run()
	EconomyManager.reset_run(true)
	EconomyManager.augments = {"R05": 1}
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	var got: Array = []
	var record := func(count: int, _kinds: Array) -> void: got.append(count)
	DungeonManager.intake_ready.connect(record)

	EconomyManager.v22_timers["R05"] = 10.0
	DungeonManager.request_intake(2, [])
	DungeonManager.intake_tick(5.0)
	expect(got.is_empty() and DungeonManager.intake_due.size() == 1, "held intake waits")
	EconomyManager.v22_timers.erase("R05")
	DungeonManager.intake_tick(0.1)
	DungeonManager.intake_tick(1.0)
	expect(got == [2] and DungeonManager.intake_due.is_empty(), "then arrives once: %s" % str(got))

	got.clear()
	EconomyManager.v22_timers["R05"] = 10.0
	DungeonManager.intake_tick(3.0)  # 입고 예정 전에 멈춘 시간
	EconomyManager.v22_timers.erase("R05")
	DungeonManager.request_intake(1, [])
	DungeonManager.intake_tick(2.0)
	expect(got.is_empty(), "it is late by the time spent on hold")
	DungeonManager.intake_tick(1.1)
	expect(got == [1], "and then arrives: %s" % str(got))

	got.clear()
	EconomyManager.v22_timers["R05"] = 10.0
	DungeonManager.request_intake(1, [])
	DungeonManager.request_intake(4, [])
	EconomyManager.v22_timers.erase("R05")
	DungeonManager.intake_tick(0.1)
	DungeonManager.intake_tick(1.5)
	expect(got == [1], "two queued intakes do not pour in together: %s" % str(got))
	DungeonManager.intake_tick(0.6)
	expect(got == [1, 4], "the second follows, nothing is lost: %s" % str(got))
	DungeonManager.intake_ready.disconnect(record)
	DungeonManager.reset_run()
	EconomyManager.reset_run()


func test_cov16_leaving_the_prologue_moves_on_exactly_once() -> void:
	var settings := SaveService.settings_path
	for tutorial_done in [false, true]:
		_isolate()
		SaveService.settings_path = DIR + "settings_cov16.cfg"
		var cfg := ConfigFile.new()
		cfg.set_value("progress", "tutorial_done", tutorial_done)
		cfg.save(SaveService.settings_path)
		GameSession.after_tutorial_scene = "leftover"
		var host: Node = load(PrologueRoute.HOST_SCENE).instantiate()
		tree.root.add_child(host)
		tree.current_scene = host
		await tree.create_timer(0.6).timeout
		for i in 2:  # 같은 프레임의 연타
			for pressed in [true, false]:
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.physical_keycode = KEY_ESCAPE
				ev.pressed = pressed
				Input.parse_input_event(ev)
		for i in 5:
			await tree.process_frame
		var want := GAME if tutorial_done else TUTORIAL
		expect(_scene_path() == want, "tutorial done=%s -> %s" % [str(tutorial_done), _scene_path()])
		expect(SaveService.prologue_seen_saved(), "the prologue is marked as seen")
		if tutorial_done:
			expect(GameSession.after_tutorial_scene == "", "no leftover destination")
		_drop_current_scene()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "settings_cov16.cfg"))
		SaveService.settings_path = settings
		_unisolate()


func test_cov16_taking_back_from_the_portal_with_a_full_bag_keeps_the_item() -> void:
	_setup()
	_quest(ORE, 3)
	var sent := _carry(ORE)
	var filler := _carry(AXE)
	room.player.position = WorldView.delivery_zone().get_center()
	expect(_drop("zone", "bag", sent)["moved"] == 1 and DungeonManager.delivery.items == [sent], "precondition: one in the portal")
	ItemManager.bag_size = 1
	var alive := _alive()
	expect(_drop("bag", "zone", sent)["moved"] == 0, "dragging back into a full bag is refused")
	await _tap_key(KEY_SPACE)
	expect(DungeonManager.delivery.items == [sent] and ItemManager.carried_ids == [filler.instance_id] and _alive() == alive, "Space with a full bag keeps it in the portal")
	ItemManager.bag_size = 2
	await _tap_key(KEY_SPACE)
	await _tap_key(KEY_SPACE)
	expect(DungeonManager.delivery.items.is_empty() and sent.state == ItemInstance.State.CARRIED, "with room it comes back")
	expect(ItemManager.carried_ids == [filler.instance_id, sent.instance_id] and _alive() == alive, "exactly once")
	_teardown()


func test_cov16_the_portal_window_follows_the_portal_and_closes_when_left() -> void:
	_setup()
	_quest(ORE, 3)
	_carry(ORE)
	room.player.position = WorldView.delivery_zone().get_center()
	await tree.process_frame
	await _tap_key(KEY_E)
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.ZONE and room.inventory.zone_is_open(), "precondition: portal window, open")
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	ui._intake_open = 0.0  # 입고 연출로 열린 시간은 끝난 것으로 (UI 진행을 멈춰 둔 테스트)
	for i in 2:
		await tree.process_frame
	expect(room.inventory_open() and not room.inventory.zone_is_open(), "the request is gone, so the window shows a closed portal")
	room.player.position = Vector2(260, 300)
	for i in 2:
		await tree.process_frame
	expect(not room.inventory_open() and not room.player.locked and ItemManager.carried_ids.size() == 1, "away from the portal it closes and the keeper can move")
	_teardown()


func test_cov16_last_request_ignores_mouse_and_window_keys() -> void:
	await _input_setup()
	_front_shelf()
	var item := _spawn(AXE, Vector2(0, 20))
	await tree.process_frame
	var lr = room.enter_last_request()
	for i in 2:
		await tree.process_frame
	var points: Array = [_screen(shelf.bounds().get_center()), _screen(_item_at(item)), _screen(WorldView.delivery_zone().get_center())]
	for at in points:
		_click_at(MOUSE_BUTTON_LEFT, at)
		await tree.process_frame
		_click_at(MOUSE_BUTTON_RIGHT, at)
		await tree.process_frame
	await _tap_key(KEY_E)
	await _tap_key(KEY_SPACE)
	expect(not room.inventory_open() and item.state == ItemInstance.State.INCOMING and not lr.is_completed(), "no window, no pickup, no completion")
	room.exit_last_request()
	await tree.process_frame
	_click_at(MOUSE_BUTTON_RIGHT, points[0])
	await tree.process_frame
	expect(room.inventory_open(), "control: the same right click opens the bag afterwards")
	_teardown()


func test_cov16_menu_tutorial_button_opens_the_tutorial() -> void:
	_isolate()
	var menu: Control = load(MENU).instantiate()
	tree.root.add_child(menu)
	tree.current_scene = menu
	for i in 3:
		await tree.process_frame
	GameSession.continue_requested = true
	var button := menu.find_child("TutorialButton", true, false) as Button
	button.grab_focus()
	await _tap_key(KEY_ENTER)
	expect(_scene_path() == TUTORIAL and not GameSession.continue_requested, "-> %s" % _scene_path())
	_drop_current_scene()
	_unisolate()


func test_cov16_a_new_shelf_never_traps_the_keeper_or_a_floor_item() -> void:
	_setup()
	var spot: Vector2 = WorldView.shelf_positions()[room.shelves.size()]
	room.player.position = spot
	var item := _spawn(AXE)
	expect(room.grant_shelf(), "precondition: a shelf is added")
	var added: StorageFacility = room.shelves[-1]
	var area := added.bounds().grow(12)
	expect(area.has_point(spot), "precondition: the keeper stood where it appeared")
	expect(not area.has_point(room.player.position), "the keeper is moved out")
	expect(item.state == ItemInstance.State.INCOMING and not area.has_point(item.world_position), "the floor item is moved out, not lost")
	var from := room.player.position
	await _key_event(KEY_S, true)
	for i in 6:
		await tree.physics_frame
	await _key_event(KEY_S, false)
	expect(room.player.position.y > from.y, "and the keeper can walk away")
	_teardown()


## ---- COVERAGE-IMPROVE-17 · 18 · 20 ----

func _meta_snapshot() -> Dictionary:
	var out := {}
	for k in ["points", "sp_residual", "banked_runs", "rebirths", "codex_endings", "ending_fragments"]:
		var v = MetaService.get(k)
		out[k] = v.duplicate() if v is Array else v
	return out


func _meta_restore(snap: Dictionary) -> void:
	for k in snap:
		MetaService.set(k, snap[k])


func test_cov17_a_drag_in_progress_is_cancelled_when_the_run_ends() -> void:
	for outcome in ["gameover", "clear"]:
		await _input_setup()
		var meta := _meta_snapshot()
		var previous := tree.current_scene
		tree.current_scene = room
		var item := _carry(AXE)
		room.open_inventory()
		await tree.process_frame
		await tree.process_frame
		var from := room.inventory.bag_slot(0).get_global_rect().get_center()
		var to := room.inventory.bag_slot(2).get_global_rect().get_center()
		_move_to(from)
		_button(MOUSE_BUTTON_LEFT, from, true)
		for at in [from + Vector2(20, 0), to]:
			_move_to(at, MOUSE_BUTTON_MASK_LEFT, at - from)
			await tree.process_frame
		expect(tree.root.gui_is_dragging(), "%s precondition: a real drag is in progress" % outcome)
		if outcome == "gameover":  # 실제 판정: 바닥 한도 초과
			for i in DungeonManager.floor_limit() + 1:
				_spawn(ORE, Vector2(i % 10 * 6, 40))
			DungeonManager._process(0.01)
		else:  # 실제 판정: 마지막 던전의 마지막 전투 종료
			DungeonManager.flow.dungeon_no = DungeonManager.LAST_DUNGEON
			DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
			DungeonManager.flow.battle_index = DungeonManager.flow.battle_total
			DungeonManager.finish_battle()
		expect(not tree.root.gui_is_dragging(), "%s: the drag is cancelled at once, with the button still held" % outcome)
		expect(item.state == ItemInstance.State.CARRIED and ItemManager.carried_ids == [item.instance_id], "%s: the item is not moved or copied" % outcome)
		for i in 5:
			await tree.process_frame
		expect(_scene_path() == "res://scenes/ending/ending.tscn", "%s: the ending opens, got %s" % [outcome, _scene_path()])
		_button(MOUSE_BUTTON_LEFT, to, false)
		await tree.process_frame
		expect(item.state == ItemInstance.State.CARRIED and not tree.root.gui_is_dragging(), "%s: letting go afterwards changes nothing" % outcome)
		# 전환 뒤 정상 조작: 키로 엔딩을 넘겨 메뉴로, 마우스로 설정 창을 연다
		await tree.create_timer(0.7).timeout
		for i in 40:
			if _scene_path() == MENU:
				break
			await _tap_key(KEY_ENTER)
		expect(_scene_path() == MENU, "%s: back to the menu, got %s" % [outcome, _scene_path()])
		if _scene_path() == MENU:
			await tree.create_timer(0.6).timeout
			var menu = tree.current_scene
			var button := menu.find_child("SettingsButton", true, false) as Button
			_click_at(MOUSE_BUTTON_LEFT, _ui_at(button))
			await tree.process_frame
			await tree.process_frame
			expect(menu._settings != null and menu._settings.visible, "%s: a click works in the next scene" % outcome)
		_drop_current_scene()
		tree.current_scene = previous
		if is_instance_valid(room):
			room.free()
		load("res://scripts/ui/main_menu.gd").guard_next_entry = false
		EndingPlayback.request = {}
		DungeonManager.set_process(true)
		DungeonManager.reset_run()
		ItemManager.reset_run()
		EconomyManager.reset_run()
		_meta_restore(meta)
		_unisolate()


func test_cov18_a_refused_shelf_delivery_keeps_the_item_where_it_was() -> void:
	_setup()
	var first := _shelve(AXE)
	var second := _shelve(AXE)
	var other := _shelve(ORE, 1)
	_quest(AXE)
	var sp := EconomyManager.run_sp
	var alive := _alive()
	var slots := func() -> Array: return shelf.state.slot_items.duplicate(true)
	var before: Array = slots.call()

	expect(not ui._deliver_stored(other, shelf), "an unrequested kind is refused")
	DungeonManager.flow.state = DungeonFlow.State.GAME_OVER
	expect(not ui._deliver_stored(first, shelf), "nothing is delivered after game over")
	DungeonManager.flow.state = DungeonFlow.State.READY
	if room.shelves.size() > 1:
		expect(not ui._deliver_stored(first, room.shelves[1]), "a shelf that does not hold it refuses")
	expect(slots.call() == before and first.state == ItemInstance.State.STORED and other.state == ItemInstance.State.STORED, "refusals move nothing")
	expect(DungeonManager.delivery.items.is_empty() and EconomyManager.run_sp == sp and _alive() == alive, "and pay nothing")

	expect(ui._deliver_stored(first, shelf), "the requested one is sent")
	expect(not ui._deliver_stored(first, shelf), "the same one is not sent twice")
	expect(not ui._deliver_stored(second, shelf), "a finished request takes no more")
	expect(first.state == ItemInstance.State.SOLD and second.state == ItemInstance.State.STORED, "one left the shelf, one stayed")
	expect(EconomyManager.run_sp == sp + 3 and shelf.state.total_items() == 2, "paid once")
	_teardown()


func test_cov20_the_codex_opened_in_game_cannot_start_a_replay() -> void:
	await _input_setup()
	var saved_codex: Array = MetaService.codex_endings
	MetaService.codex_endings = ["N00", "T00"]
	var item := _carry(AXE)
	var pause = room.get_node("PauseMenu")
	await _tap_key(KEY_ESCAPE)
	var open: Button = null
	for b: Button in pause.find_children("*", "Button", true, false):
		if b.text == "도감":
			open = b
	_click_at(MOUSE_BUTTON_LEFT, _ui_at(open))
	await tree.process_frame
	await tree.process_frame
	var codex: CodexPanel = pause._codex
	expect(codex != null and codex.visible and tree.paused, "precondition: the codex is open over the paused game")
	var scene := _scene_path()
	for key in ["prologue", "N00"]:
		codex.open_at(CodexPanel.STORY_TAB, 0)
		var index := -1
		for i in codex._entries.size():
			var e: Dictionary = codex._entries[i]
			if str(e.get("kind", "")) == key or str(e.get("id", "")) == key:
				index = i
		codex.open_at(CodexPanel.STORY_TAB, index)
		await tree.process_frame
		await tree.process_frame
		expect(codex._replay_btn.visible and codex._replay_btn.disabled, "%s: replay is shown but disabled" % key)
		_click_at(MOUSE_BUTTON_LEFT, _ui_at(codex._replay_btn))
		await tree.process_frame
		await _tap_key(KEY_ENTER)
		codex._on_replay(false)  # 버튼을 거치지 않아도 막힌다
		for i in 3:
			await tree.process_frame
		expect(not codex._playing and _scene_path() == scene and EndingPlayback.request.is_empty(), "%s: nothing starts" % key)
	expect(codex.visible and tree.paused and ItemManager.carried_ids == [item.instance_id], "the run is untouched")
	MetaService.codex_endings = saved_codex
	_teardown()


# IMPROVE-22: 쿨타임 단축 (A01 · A04) 은 자동 정리 · 시간 정지에도 적용된다
func test_imp22_cooldown_cuts_reach_auto_sort_and_time_stop() -> void:
	_setup()
	EconomyManager.augments = {"A01": 1}
	MetaService.levels = {"auto_pick": 1, "auto_sort": 1, "time_stop": 1}
	room._auto_cd = 1.0
	room._sort_cd = 9.0
	DungeonManager.stop_cd = 5.0
	EconomyManager.v22_a01_bonus = 1
	room._v22_a01_apply()
	expect(is_equal_approx(room._sort_cd, 7.0) and room._auto_cd == 1.0 and DungeonManager.stop_cd == 5.0, "auto sort is the longest: only it is cut")
	DungeonManager.stop_cd = 20.0
	EconomyManager.v22_a01_bonus = 1
	room._v22_a01_apply()
	expect(is_equal_approx(DungeonManager.stop_cd, 18.0) and is_equal_approx(room._sort_cd, 7.0), "then time stop is the longest")
	EconomyManager.augments = {"A04": 1}
	EconomyManager.v22_a04_last = "time_stop"
	var total := float(room._active_cooldown("time_stop")[1])
	DungeonManager.stop_cd = total
	room._v22_a04_on_use("auto_sort")
	expect(total > 0.0 and is_equal_approx(DungeonManager.stop_cd, total * 0.8), "A04 takes 20%% off the time stop used just before (%.1f of %.1f)" % [DungeonManager.stop_cd, total])
	DungeonManager.stop_cd = 0.0
	_teardown()


# IMPROVE-28: 끄는 중에 타이머가 아이템을 옮기는 경우 (쓰러짐 · 새 요청 · 주문서 만료). 실제 마우스 끌기
func _imp28_hold(from: Vector2, to: Vector2) -> void:
	_move_to(from)
	_button(MOUSE_BUTTON_LEFT, from, true)
	for at in [from + Vector2(20, 0), to]:
		_move_to(at, MOUSE_BUTTON_MASK_LEFT, at - from)
		await tree.process_frame
	expect(tree.root.gui_is_dragging(), "precondition: a real drag is in progress")


func _imp28_release(at: Vector2) -> void:
	_button(MOUSE_BUTTON_LEFT, at, false)
	for i in 2:
		await tree.process_frame


func test_imp28_a_shelf_item_knocked_down_mid_drag_is_not_taken_into_the_bag() -> void:
	await _input_setup()
	var item := _shelve(AXE, 0)
	_front_shelf()
	room.toggle_shelf()
	await tree.process_frame
	await tree.process_frame
	var win := room.inventory
	var from := _ui_at(win.shelf_cell(0, 0))
	var to := _ui_at(win.bag_slot(0))
	var alive := _alive()
	await _imp28_hold(from, to)
	ui._on_hero_collapsed(1)
	expect(item.state == ItemInstance.State.INCOMING and _slot_count() == 0, "precondition: the collapse knocked it down")
	await _imp28_release(to)
	expect(item.state == ItemInstance.State.INCOMING and ItemManager.carried_ids.is_empty() and _alive() == alive, "it stays on the floor, once")
	expect(not tree.root.gui_is_dragging() and room.inventory_open() and win.shown_item_ids().is_empty(), "the drag is over and the window shows the truth")
	var next := _shelve(ORE, 1)
	room._show_inventory_shelf()
	await tree.process_frame
	await _drag(_ui_at(win.shelf_cell(1, 0)), _ui_at(win.bag_slot(0)))
	expect(next.state == ItemInstance.State.CARRIED, "the window still works afterwards")
	_teardown()


func test_imp28_a_portal_item_scattered_mid_drag_is_not_taken_back() -> void:
	await _input_setup()
	var parked := _carry(ORE)
	ItemManager.carried_ids.erase(parked.instance_id)
	DungeonManager.put_in_delivery(parked)
	room.player.position = WorldView.delivery_zone().get_center()
	await tree.process_frame
	await _tap_key(KEY_E)
	expect(room.inventory_open() and room.inventory.mode == InventoryMode.Mode.ZONE, "precondition: the portal window")
	var win := room.inventory
	var from := _ui_at(win.zone_cell(0))
	var to := _ui_at(win.bag_slot(0))
	var alive := _alive()
	await _imp28_hold(from, to)
	_quest(AXE)  # 새 요청이 시작되면 전달 선반의 물건은 바닥으로 흩어진다
	expect(parked.state == ItemInstance.State.INCOMING and DungeonManager.delivery.items.is_empty(), "precondition: scattered")
	await _imp28_release(to)
	expect(parked.state == ItemInstance.State.INCOMING and ItemManager.carried_ids.is_empty() and _alive() == alive, "it stays on the floor, once")
	expect(not tree.root.gui_is_dragging(), "the drag is over")
	_teardown()


func test_imp28_a_bag_item_dropped_by_scroll_expiry_mid_drag_is_not_shelved() -> void:
	await _input_setup()
	MagicService.clear()
	ItemManager.bag_size = 3
	MagicService._apply_timed(ScrollEffects.find("bag_light"))
	var held: Array = []
	for i in 6:
		held.append(_carry(AXE))
	expect(ItemManager.carried_ids.size() == 6, "precondition: the scroll holds three extra (%d)" % ItemManager.carried_ids.size())
	var last: ItemInstance = held[5]
	_front_shelf()
	room.toggle_shelf()
	await tree.process_frame
	await tree.process_frame
	var win := room.inventory
	var from := _ui_at(win.bag_slot(5))
	var to := _ui_at(win._shelf_row(0))
	var alive := _alive()
	await _imp28_hold(from, to)
	MagicService._process(31.0)
	expect(last.state == ItemInstance.State.INCOMING and ItemManager.carried_ids.size() == 3, "precondition: the last three fell")
	await _imp28_release(to)
	expect(last.state == ItemInstance.State.INCOMING and _slot_count() == 0 and ItemManager.carried_ids.size() == 3 and _alive() == alive, "the fallen item is not shelved or copied")
	expect(not tree.root.gui_is_dragging(), "the drag is over")
	MagicService.clear()
	_teardown()
