# TEST-RENEW-STEP05 핵심 게임플레이의 예외 · 실패 분기.
# "실제 입력" 이라 적은 곳만 push_input 이고, 나머지는 화면이 부르는 함수를 직접 부른다.
extends TestBase

const AXE := preload("res://data/items/battle_hammer.tres")
const ORE := preload("res://data/items/copper_ore.tres")
const DIR := "user://step05/"
const GAME := "res://scenes/game/game.tscn"
const MENU := "res://scenes/main_menu.tscn"
const TUTORIAL := "res://scenes/storage/tutorial_storage.tscn"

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

func test_step05_d06_delivers_only_the_wanted_item_and_not_in_boss_fights() -> void:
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
	expect(wanted.state == ItemInstance.State.CARRIED and EconomyManager.run_sp == sp, "no express delivery in a boss fight")
	DungeonManager.flow.battle_index = 1
	_drop("bag", "shelf:0", spare)
	expect(spare.state == ItemInstance.State.SOLD and not ItemManager.carried_ids.has(spare.instance_id), "taken out and delivered at once")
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


func test_step05_r07_returns_fallen_items_to_their_shelf_up_to_eight_per_incident() -> void:
	_setup()
	EconomyManager.augments = {"R07": 1}
	var fallen := _spawn(AXE)
	fallen.incident_id = 1
	fallen.origin_facility = shelf.state.facility_id
	fallen.origin_slot = 1
	room._click_pick(fallen)
	expect(fallen.state == ItemInstance.State.STORED and fallen.slot_index == 1 and fallen.incident_id == 0, "back to its original slot")
	expect(EconomyManager.v22_r07_count.get(1) == 1 and ItemManager.carried_ids.is_empty(), "counted, not carried")
	EconomyManager.v22_r07_count[1] = 8
	var ninth := _spawn(AXE)
	ninth.incident_id = 1
	ninth.origin_facility = shelf.state.facility_id
	room._click_pick(ninth)
	expect(ninth.state == ItemInstance.State.CARRIED, "ninth is picked up normally")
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
	EconomyManager.v22_cd_cut["auto_pick"] = total * 0.4
	room._auto_cd = 10.0
	room._sort_cd = 0.0
	EconomyManager.v22_a01_bonus = 1
	room._v22_a01_apply()
	expect(room._auto_cd == 10.0, "no further cut past 40%")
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
