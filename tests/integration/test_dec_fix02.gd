extends TestBase
# INTEGRATED-QA-01-DEC-FIX-02 (DEC-B3-07 · 05 · 08-02 · 08-04): 증강 빌드 · 조합 12건 (RQA-0272~0283),
# R05 재발동 방지 (RQA-0263), 엔딩 · 메뉴 입력 보호 (RQA-0317), 주문서 안내 (RQA-0326). 제품 코드는 바꾸지 않는다.
# 조합은 증강을 실제로 함께 보유한 상태에서 발동 조건을 만들고, 합연산 · 개수 · 연쇄 여부를 본다.

const AXE := preload("res://data/items/battle_hammer.tres")
const ORE := preload("res://data/items/copper_ore.tres")
const EPIC := ["M06", "M07", "C06", "C07", "O06", "O07", "D06", "D07", "A06", "A07", "R06", "R07"]
var tree: SceneTree
var room: StorageRoom
var ui: DungeonUi
var shelf: StorageFacility
var _levels := {}


func _setup(ids: Array, levels := {}) -> void:
	_levels = MetaService.levels
	MetaService.levels = levels.duplicate()
	room = load("res://scenes/game/game.tscn").instantiate()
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
	room.player.position = Vector2(260, 300)
	for id: String in ids:
		EconomyManager.augments[id] = 1
	expect(EconomyManager.v22_mode and EconomyManager.augments.size() == ids.size(), "precondition: %s held together" % str(ids))


func _teardown() -> void:
	room.free()
	MetaService.levels = _levels
	DungeonManager.set_process(true)


func _spawn(data: ItemData = AXE, offset := Vector2.ZERO) -> ItemInstance:
	return room.add_item(data, room.player.position + offset)


func _carry(data: ItemData = AXE) -> ItemInstance:
	var item := _spawn(data)
	room._click_pick(item)
	return item


func _shelves(count: int) -> void:
	while room.shelves.size() < count:
		expect(room.grant_shelf(), "precondition: shelf %d" % room.shelves.size())


func _fill(s: StorageFacility, data: ItemData, count: int) -> void:
	var placed := 0
	for i in count:
		var item := _spawn(data)
		for slot in s.state.slot_count:
			if ItemManager.floor_into(item, s.state, slot):
				placed += 1
				break
	expect(placed == count, "precondition: %d on shelf" % count)


func _open_slot(s: StorageFacility, data: ItemData = AXE) -> int:
	var empty := -1
	for slot in s.state.slot_count:
		var held: Array = s.state.slot_items[slot]
		if held.is_empty():
			empty = slot if empty < 0 else empty
		elif held.size() < s.state.slot_limit and ItemManager.items[held[0]].data == data:
			return slot
	return maxi(empty, 0)


func _store(item: ItemInstance, index := 0) -> int:
	var s: StorageFacility = room.shelves[index]
	room.player.position = s.bounds().get_center() + Vector2(0, 60)
	return int(room._inventory_drop("shelf:%d" % _open_slot(s, item.data), {"from": "bag", "ids": [item.instance_id]})["moved"]) if _open(s) else 0


func _open(s: StorageFacility) -> bool:
	room.shelf = s
	return true


func _quest(data: ItemData = AXE, required := 1, limit := 20.0) -> void:
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": QuestRules.line_kind(data), "required": required}], "time_limit": limit, "sp": 3})


func _deliver(item: ItemInstance) -> int:
	room.player.position = WorldView.delivery_zone().get_center()
	room.open_inventory()
	var moved := int(room._inventory_drop("zone", {"from": "bag", "ids": [item.instance_id]})["moved"])
	room.close_inventory()
	return moved


func _speed() -> float:
	return room.player.current_speed() / room.player.move_speed


func _speed_is(mul: float, what: String) -> void:
	expect(is_equal_approx(_speed(), mul), "%s: speed x%.2f, got x%.3f" % [what, mul, _speed()])


## 보자기 · 선반 · 바닥 · 전달 어디든 물건은 한 곳에만 있다
func _no_loss() -> void:
	var stored := 0
	for s: StorageFacility in room.shelves:
		for slot: Array in s.state.slot_items:
			stored += slot.size()
	var states := {"carried": 0, "stored": 0}
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.CARRIED:
			states["carried"] += 1
		elif item.state == ItemInstance.State.STORED:
			states["stored"] += 1
	expect(states["carried"] == ItemManager.carried_ids.size() and states["stored"] == stored, "no lost or duplicated item: %s, bag %d shelves %d" % [states, ItemManager.carried_ids.size(), stored])


func _walk(frames: int) -> void:
	Input.action_press("move_right")
	for i in frames:
		await tree.physics_frame
	Input.action_release("move_right")


## RQA-0272: 기동 집중 M01 · M02 · M03 · M05 · M07
func test_build_mobility() -> void:
	_setup(["M01", "M02", "M03", "M05", "M07"])
	_shelves(2)
	ItemManager.bag_size = 2
	_speed_is(1.25, "empty bag (M01)")
	var a := _carry()
	_speed_is(1.0, "carrying")
	expect(_store(a, 0) == 1, "store on shelf 1")
	_speed_is(1.45, "M01 + M02")
	var b := _carry()
	expect(_store(b, 1) == 1, "store on another shelf")
	_speed_is(1.85, "M01 + M02 + M05 add up")
	var held := EconomyManager.augments.duplicate()
	var reversed := {}
	var keys := held.keys()
	keys.reverse()
	for k in keys:
		reversed[k] = 1
	EconomyManager.augments = reversed
	_speed_is(1.85, "acquisition order does not matter")
	_carry()
	_carry()
	_speed_is(1.6, "full bag ends M01 only")
	expect(EconomyManager.v22_m07_ready(room.shelves[1].state.facility_id), "M07: the last stored shelf is marked")
	room.player.position = Vector2(260, 300)
	room.toggle_shelf()
	expect(room.shelf == room.shelves[1] and EconomyManager.v22_m07_remote, "M07 opens it from far")
	room.close_inventory()
	EconomyManager.v22_tick(5.0)
	_speed_is(1.0, "timers end")
	ItemManager.bag_size = 8
	room.player.position = Vector2(240, 300)
	Input.action_press("move_right")
	for i in 128:
		await tree.physics_frame
	expect(is_equal_approx(StorageService.pickup_range(), 36.0), "M03: walking 2s gives +50%% range, got %.1f" % StorageService.pickup_range())
	Input.action_release("move_right")
	expect(EconomyManager.v22_counts["store"] == 2, "only the two direct stores are counted")
	_no_loss()
	_teardown()


## RQA-0273: 운반 집중 C01 · C02 · C03 · C07
func test_build_carry() -> void:
	_setup(["C01", "C02", "C03", "C07"])
	_shelves(3)
	_fill(room.shelves[1], AXE, 1)
	_fill(room.shelves[2], AXE, 1)
	ItemManager.bag_size = 4
	var floor_items: Array[ItemInstance] = []
	for i in 4:
		floor_items.append(_spawn())
	room._click_pick(floor_items[0])
	expect(ItemManager.carried_ids.size() == 2 and EconomyManager.v22_counts["pick"] == 1, "C01 adds exactly one, not counted as direct")
	room._click_pick(floor_items.filter(func(i): return i.state == ItemInstance.State.INCOMING)[0])
	expect(ItemManager.carried_ids.size() == 4, "full bag")
	_speed_is(1.2, "C02")
	expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 0) == 1, "store one from the full bag")
	expect(ItemManager.carried_ids.is_empty() and room.shelves[0].state.total_items() == 1, "C07 spreads the rest")
	expect(room.shelves[1].state.total_items() + room.shelves[2].state.total_items() == 5, "3 moved to the two neighbour shelves once")
	expect(EconomyManager.v22_counts["store"] == 1, "no chain: one direct store")
	_speed_is(1.0, "C02 ends")
	var last := _carry()
	expect(ItemManager.carried_ids.size() == 1 and EconomyManager.v22_store_range_mul() == 2.0, "C03: one item left doubles the store range")
	_below(shelf, 90)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and last.state == ItemInstance.State.CARRIED, "C03: the shelf opens at 90px")
	room.close_inventory()
	_no_loss()
	_teardown()


## RQA-0274: 정리 집중 O01 · O03 · O05 · O06
func test_build_sort() -> void:
	_setup(["O01", "O03", "O05", "O06"])
	_fill(shelf, AXE, 4)
	var axe := _carry()
	var axe2 := _carry()
	var ore := _carry(ORE)
	var below := Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y)
	room.player.position = below + Vector2(0, 200)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == shelf, "O06 remote from 200px")
	var kept: int = shelf.state.slot_items.filter(func(s): return not s.is_empty())[0][0]
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [kept]})["moved"]) == 0, "remote cannot take (O05 does not reach 200px)")
	expect(int(room._inventory_drop("shelf:%d" % _open_slot(shelf), {"from": "bag", "ids": [ore.instance_id]})["moved"]) == 0, "remote never mixes kinds")
	expect(int(room._inventory_drop("shelf:%d" % _open_slot(shelf), {"from": "bag", "ids": [axe.instance_id]})["moved"]) == 1, "remote store")
	room.close_inventory()
	room.player.position = below + Vector2(0, 90)
	room.toggle_shelf()
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [kept]})["moved"]) == 1, "O05: take at 90px (2x)")
	room.close_inventory()
	room.player.position = below + Vector2(0, 70)
	room.toggle_shelf()
	expect(int(room._inventory_drop("shelf:%d" % _open_slot(shelf), {"from": "bag", "ids": [axe2.instance_id]})["moved"]) == 1, "O01: store at 70px (1.5x)")
	room.close_inventory()
	_speed_is(1.25, "O03 on the second store on the same shelf")
	_no_loss()
	_o01_mixed()
	_teardown()


## O01: 섞인 선반 (O04 · O05 · O06 대상 아님) 에서 같은 종류 보관 거리 1.5배 = 72px
func _o01_mixed() -> void:
	_shelves(3)
	var mixed: StorageFacility = room.shelves[2]
	for slot: Array in mixed.state.slot_items:
		for id: int in slot.duplicate():
			var old: ItemInstance = ItemManager.items[id]
			mixed.state.remove(old)
			ItemManager.mark_sold(old)
	_fill(mixed, AXE, 1)
	_fill(mixed, ORE, 1)
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	room.player.position = Vector2(260, 300)
	_carry()
	for row: Array in [[72, true], [73, false]]:
		_below(mixed, row[0])
		room.toggle_shelf()
		expect((room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == mixed) == row[1], "O01: open at %dpx should be %s" % row)
		room.close_inventory()


## RQA-0275: 배송 집중 D01 · D02 · D03 · D07
func test_build_delivery() -> void:
	_setup(["D01", "D02", "D03", "D07"])
	for i in 2:
		var item := _carry()
		_quest()
		expect(item.state == ItemInstance.State.SOLD, "D02 delivers the carried item")
	expect(EconomyManager.v22_d07_streak == 2 and EconomyManager.v22_d07_allowance() == 1, "streak 2 -> D07 gives 1")
	ItemManager.bag_size = 4
	var far: Array[ItemInstance] = []
	for i in 6:
		far.append(_spawn(ORE, Vector2(-60 - i * 30, 0)))
	_carry(ORE)
	expect(ItemManager.carried_ids.size() == 4 and not EconomyManager.v22_d03_ready, "D03 fills the bag once")
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	EconomyManager.v22_tick(5.0)
	_fill(shelf, AXE, 2)
	var own := _carry()
	var sp := EconomyManager.run_sp
	_quest(AXE, 3)
	expect(own.state == ItemInstance.State.DELIVERED, "D02 first (bag)")
	expect(shelf.state.total_items() == 1 and DungeonManager.delivery.items.size() == 2, "D07 then takes exactly 1 from the shelf")
	_speed_is(1.35, "D01")
	expect(DungeonManager.quests.is_active() and EconomyManager.run_sp == sp, "one still required, no early payment")
	var last := _carry()
	expect(_deliver(last) == 1 and EconomyManager.run_sp == sp + 3 and EconomyManager.v22_d07_streak == 3, "paid once, streak 3")
	expect(EconomyManager.v22_d03_ready, "D03 ready again")
	_no_loss()
	_teardown()


## RQA-0276: 마법 집중 A01 · A03 · A04 · A06
func test_build_magic() -> void:
	_setup(["A01", "A03", "A04", "A06"], {"auto_pick": 1, "find_same": 1})
	_shelves(2)
	for i in 6:
		_carry()
	expect(EconomyManager.v22_timers.has("A03") and is_equal_approx(StorageService.pickup_range(), 72.0), "A03: 6 new pickups -> range x3")
	var bag_before := ItemManager.carried_ids.size()
	room.use_active_skill("find_same")
	var find_cd := room._find_cd
	expect(find_cd > 0.0, "find cast")
	for i in 3:
		_spawn(ORE, Vector2(100, 0))
	room.use_active_skill("auto_pick")
	expect(ItemManager.carried_ids.size() > bag_before, "auto pick cast")
	expect(is_equal_approx(room._find_cd, find_cd - MetaService.find_same_cooldown() * 0.2), "A04 cuts the previous spell by 20%% of its base: %.2f -> %.2f" % [find_cd, room._find_cd])
	var longest := maxf(room._find_cd, room._auto_cd)
	var other := minf(room._find_cd, room._auto_cd)
	var ids := ItemManager.carried_ids.duplicate()
	var axes: Array = ids.filter(func(i): return ItemManager.items[i].data == AXE)
	while axes.size() < 10:
		axes.append(_carry().instance_id)
	for i in 10:
		expect(_store(ItemManager.items[axes[i]], 0 if i < 5 else 1) == 1, "store %d" % i)
		if i == 4:
			room._v22_a01_apply()
			expect(is_equal_approx(maxf(room._find_cd, room._auto_cd), maxf(longest - 2.0, other)), "A01: -2s on the longest cooldown after 5 new stores")
	expect(EconomyManager.v22_timers.has("A06") and EconomyManager.v22_a06_frac() > 0.0, "A06: 10 new stores -> remote pickup")
	var distant := _spawn(ORE, Vector2(300, 0))
	room._click_pick(distant)
	expect(distant.state == ItemInstance.State.CARRIED, "A06 picks from 300px")
	_no_loss()
	_teardown()


func _floor_to(n: int) -> void:
	while DungeonManager.floor_count() < n:
		room.add_item(AXE, Vector2(600, 300))


## RQA-0277: 위기 집중 R01 · R05 · R06 · R07
func test_build_crisis() -> void:
	_setup(["R01", "R05", "R06", "R07"])
	DungeonManager.no_failures = false
	DungeonManager.start_dungeon(1)
	DungeonManager.start_battle()
	var limit := DungeonManager.floor_limit()
	_floor_to(ceili(limit * 0.7))
	_speed_is(1.25, "R01 at 70%")
	DungeonManager._process(0.01)
	expect(not EconomyManager.v22_timers.has("R05"), "below 80% no R05")
	_floor_to(ceili(limit * 0.8))
	DungeonManager._process(0.01)
	expect(EconomyManager.v22_r05_left() > 0.0, "R05 stops intake at 80%")
	_floor_to(limit + 1)
	DungeonManager._process(0.01)
	expect(EconomyManager.v22_r06_active and is_equal_approx(EconomyManager.v22_r06_left, 15.0), "R06 grace over the limit")
	expect(EconomyManager.v22_r05_left() > 0.0, "R05 and R06 are active together")
	for i in 4:
		_fill(shelf, ORE, 1)
	var stored := shelf.state.total_items()
	DungeonManager.hero_collapsed.emit(1)
	expect(shelf.state.total_items() == stored and EconomyManager.v22_timers.has("R07_CD"), "R07 blocks the drop while R05 and R06 run")
	_no_loss()
	DungeonManager.no_failures = true
	_teardown()


## RQA-0263 (DEC-B3-08-02): 활성 · 재사용 대기 중에는 조건을 다시 채워도 발동 · 중복 · 시간 초기화가 없다
func test_r05_does_not_retrigger_while_active_or_cooling() -> void:
	_setup(["R05"])
	DungeonManager.no_failures = false
	DungeonManager.start_dungeon(1)
	DungeonManager.start_battle()
	var limit := DungeonManager.floor_limit()
	_floor_to(ceili(limit * 0.8) - 1)
	DungeonManager._process(0.01)
	expect(not EconomyManager.v22_timers.has("R05"), "79% or less: nothing")
	_floor_to(ceili(limit * 0.8))
	DungeonManager._process(0.01)
	expect(is_equal_approx(EconomyManager.v22_timers["R05"], 10.0) and is_equal_approx(EconomyManager.v22_timers["R05_CD"], 60.0), "80%: 10s stop, 60s cooldown")
	EconomyManager.v22_tick(3.0)
	expect(not EconomyManager.v22_r05_check(DungeonManager.floor_count(), limit), "active: refused")
	DungeonManager._process(0.01)
	expect(is_equal_approx(EconomyManager.v22_timers["R05"], 7.0) and is_equal_approx(EconomyManager.v22_timers["R05_CD"], 57.0), "active: time not reset or stacked")
	EconomyManager.v22_tick(8.0)
	expect(not EconomyManager.v22_timers.has("R05"), "stop over")
	DungeonManager._process(0.01)
	expect(not EconomyManager.v22_timers.has("R05") and is_equal_approx(EconomyManager.v22_timers["R05_CD"], 49.0), "cooling: no retrigger, cooldown not reset")
	DungeonManager.no_failures = true
	_teardown()


## RQA-0278: 기동 + 운반 M01 · M02 · M04 + C01 · C02 (이동 속도와 추가 줍기가 겹치는 대표 조합)
func test_combo_move_carry() -> void:
	_setup(["M01", "M02", "M04", "C01", "C02"])
	ItemManager.bag_size = 6
	_speed_is(1.25, "M01")
	room.player.position = Vector2(200, 300)
	await _walk(24)
	Input.action_press("move_right")
	await tree.physics_frame
	var near: Array[ItemInstance] = []
	for i in 6:
		near.append(_spawn())
	expect(near.all(func(i): return i.world_position.distance_to(room.player.position) <= StorageService.PICKUP_RANGE), "precondition: within reach")
	room._pick_nearest()
	Input.action_release("move_right")
	expect(ItemManager.carried_ids.size() == 4, "1 direct + C01 1 + M04 2, no chain: %d" % ItemManager.carried_ids.size())
	expect(EconomyManager.v22_counts["pick"] == 1, "extras are not direct picks")
	_carry()
	expect(ItemManager.carried_ids.size() == 6, "capacity respected")
	_speed_is(1.2, "C02 replaces M01 when full")
	expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 0) == 1, "store")
	_speed_is(1.2, "M02 after store")
	_no_loss()
	_teardown()


## RQA-0279: 정리 + 마법 O01 · O03 + A03 · A05 (보관 거리 · 속도와 신규 보관 집계가 겹치는 대표 조합)
func test_combo_sort_magic() -> void:
	_setup(["O01", "O03", "A03", "A05"])
	for i in 8:
		_carry()
	expect(is_equal_approx(StorageService.pickup_range(), 72.0), "A03 active")
	var loose: Array[ItemInstance] = []
	for i in 2:
		loose.append(_spawn(AXE, Vector2(300, 0)))
	var ids := ItemManager.carried_ids.duplicate()
	_shelves(2)
	for i in 8:
		expect(_store(ItemManager.items[ids[i]], 0 if i < 6 else 1) == 1, "store %d" % i)
	expect(loose.all(func(i): return i.state == ItemInstance.State.STORED), "A05: the 8th new store summons the same kind")
	expect(EconomyManager.v22_counts["store"] == 8 and EconomyManager.v22_a05_progress == 0, "summoned items are not counted again")
	_speed_is(1.25, "O03")
	_no_loss()
	_o01_mixed()
	_teardown()


## RQA-0280: 배송 + 위기 D01 · D05 + R01 · R03 (속도 합연산과 요청 꺼내기 거리가 겹치는 대표 조합)
func test_combo_delivery_crisis() -> void:
	_setup(["D01", "D05", "R01", "R03"])
	_fill(shelf, AXE, 2)
	_carry()
	_floor_to(ceili(DungeonManager.floor_limit() * 0.7))
	_quest(AXE, 3)
	_speed_is(2.05, "D01 0.35 + D05 0.45 + R01 0.25 add up")
	var below := Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y)
	var kept: int = shelf.state.slot_items.filter(func(s): return not s.is_empty())[0][0]
	DungeonManager.quests.quest.remaining = 4.0
	room.player.position = below + Vector2(0, 90)
	room.toggle_shelf()
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [kept]})["moved"]) == 1, "R03: request item from 90px at 20% time")
	room.close_inventory()
	_no_loss()
	_teardown()


## RQA-0281: 자동 줍기 (영구 스킬) + 추가 수거 C01 · O02 · A02
func test_combo_auto_skill_extra_pick() -> void:
	_setup(["C01", "O02", "A02"], {"auto_pick": 1})
	for i in 8:
		_spawn(AXE, Vector2(0, 0))
	room.use_active_skill("auto_pick")
	var auto := ItemManager.carried_ids.size()
	expect(auto == MetaService.auto_pick_count() and EconomyManager.v22_counts["pick"] == 0, "auto pick takes its own count only (C01 does not chain): %d" % auto)
	expect(EconomyManager.v22_a02_charge, "the cast arms A02")
	for i in 8:
		_spawn()
	_carry()
	expect(ItemManager.carried_ids.size() == auto + 5, "next direct pick: 1 + C01 1 + A02 3, got %d" % (ItemManager.carried_ids.size() - auto))
	expect(not EconomyManager.v22_a02_charge, "A02 used once")
	var before := ItemManager.carried_ids.size()
	_carry()
	expect(ItemManager.carried_ids.size() == before + 2, "then only C01")
	_no_loss()
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING or item.state == ItemInstance.State.CARRIED:
			ItemManager.mark_sold(item)
	ItemManager.carried_ids.clear()
	_fill(shelf, AXE, shelf.state.max_items() - 1)
	room.player.position = Vector2(260, 300)
	var closing := _spawn()
	ItemManager.try_pick_up(closing, closing.world_position)
	expect(_store(closing, 0) == 1 and EconomyManager.v22_o02_charge, "O02: filling the shelf arms it")
	room.player.position = Vector2(260, 300)
	for i in 6:
		_spawn()
	_carry()
	expect(ItemManager.carried_ids.size() == 4 and not EconomyManager.v22_o02_charge, "O02: 1 + C01 1 + O02 2, got %d" % ItemManager.carried_ids.size())
	_no_loss()
	_teardown()


## RQA-0282: 자동 정리 (영구 스킬) + 추가 적재 C05 · C07 · O07
func test_combo_auto_skill_extra_store() -> void:
	_setup(["C05", "C07", "O07"], {"auto_sort": 1})
	_shelves(2)
	ItemManager.bag_size = 4
	for i in 4:
		_carry()
	room.use_active_skill("auto_sort")
	expect(ItemManager.carried_ids.is_empty() and EconomyManager.v22_counts["store"] == 0, "auto sort stores itself, extras do not chain onto it")
	var total := 0
	for s: StorageFacility in room.shelves:
		total += s.state.total_items()
	expect(total == 4, "4 in, 4 stored: %d" % total)
	for i in 4:
		_carry()
	expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 0) == 1 and ItemManager.carried_ids.is_empty(), "manual store: extras move the rest")
	expect(EconomyManager.v22_counts["store"] == 1, "one direct store")
	total = 0
	for s: StorageFacility in room.shelves:
		total += s.state.total_items()
	expect(total == 8, "nothing lost or duplicated: %d" % total)
	_no_loss()
	_teardown()


## RQA-0283: 전설 (data rarity "epic") 12종 동시 보유
func test_combo_all_epics() -> void:
	for id in EPIC:
		expect(str(AugmentV22Round.card_by_id(id).get("rarity", "")) == "epic", "%s is epic" % id)
	_setup(EPIC, {"find_same": 1, "auto_pick": 1})
	_shelves(3)
	ItemManager.bag_size = 4
	_fill(room.shelves[0], AXE, 4)
	for i in 8:
		_spawn()
	var first := _carry()
	expect(ItemManager.carried_ids.size() >= 1 and first.state != ItemInstance.State.INCOMING, "a pick works with M06 · C06 held")
	while ItemManager.has_room():
		var rest: Array = ItemManager.items.values().filter(func(i): return i.state == ItemInstance.State.INCOMING)
		if rest.is_empty():
			break
		room._click_pick(rest[0])
	_no_loss()
	if not ItemManager.carried_ids.is_empty():
		expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 1) == 1, "a store works with C07 · O07 held")
	_no_loss()
	for id in ItemManager.carried_ids.duplicate():
		ItemManager.mark_sold(ItemManager.items[id])
	var ore := _spawn(ORE)
	expect(ItemManager.floor_into(ore, room.shelves[2].state, 0), "precondition: request item on a shelf")
	_quest(ORE)
	expect(DungeonManager.quests.is_active(), "request starts")
	room.player.position = room.shelves[2].bounds().get_center() + Vector2(0, 60)
	room.shelf = room.shelves[2]
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [ore.instance_id]})["moved"]) == 1, "take the request item")
	expect(ore.state == ItemInstance.State.SOLD or ore.state == ItemInstance.State.DELIVERED, "D06 sends it to the delivery zone by itself: %d" % ore.state)
	expect(not DungeonManager.quests.is_active() and EconomyManager.v22_d07_streak == 1, "one delivery counted once")
	expect(ItemManager.carried_ids.size() <= ItemManager.capacity(), "capacity respected")
	_no_loss()
	_spawn(ORE, Vector2(60, 0))
	room.use_active_skill("auto_pick")
	room.use_active_skill("find_same")
	expect(room._auto_cd > 0.0 and room._find_cd > 0.0 and ItemManager.carried_ids.size() <= ItemManager.capacity(), "both spells cast once, no runaway chain")
	_no_loss()
	expect(EconomyManager.augments.size() == 12, "all 12 still held")
	_teardown()


## RQA-0282 보충: 세 가지를 모두 가진 채 C05 · C07 · O07 을 각각 발동시킨다
func test_combo_extra_store_each_effect() -> void:
	_setup(["C05", "C07", "O07"])
	_shelves(3)
	ItemManager.bag_size = 8
	for i in 3:
		_carry()
	expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 0) == 1 and ItemManager.carried_ids.is_empty() and room.shelves[0].state.total_items() == 3, "C05: same kind follows into the same shelf (bag not full)")
	_no_loss()
	_teardown()
	_setup(["C05", "C07", "O07"])
	_shelves(3)
	ItemManager.bag_size = 4
	_fill(room.shelves[1], ORE, 1)
	_fill(room.shelves[2], ORE, 1)
	var axe := _carry()
	for i in 3:
		_carry(ORE)
	expect(_store(axe, 0) == 1 and ItemManager.carried_ids.is_empty() and room.shelves[1].state.total_items() + room.shelves[2].state.total_items() == 5, "C07: other kinds go to the neighbour shelves")
	_no_loss()
	_teardown()
	_setup(["C05", "C07", "O07"])
	_shelves(2)
	for i in shelf.state.slot_limit:
		ItemManager.floor_into(_spawn(), shelf.state, 0)
	_fill(room.shelves[1], AXE, 1)
	var one := _carry()
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	room.shelf = shelf
	expect(int(room._inventory_drop("shelf:0", {"from": "bag", "ids": [one.instance_id]})["moved"]) == 1 and one.facility_id == room.shelves[1].state.facility_id, "O07: full slot forwards")
	_no_loss()
	_teardown()


## RQA-0283: 12종을 모두 가진 상태에서 하나씩 실제 발동시킨다 (전설 = data rarity "epic")
func _epics() -> void:
	_setup(EPIC, {"find_same": 1})
	_shelves(3)
	ItemManager.bag_size = 4


func _below(s: StorageFacility, gap: float) -> void:
	room.player.position = Vector2(s.bounds().get_center().x, s.bounds().end.y + gap)


func _bag(data: ItemData, count: int) -> void:
	for i in count:
		var item := _spawn(data)
		ItemManager.try_pick_up(item, item.world_position)


func test_all_epics_pick_effects_c06_m06() -> void:
	_epics()
	_fill(room.shelves[0], AXE, 1)
	_bag(ORE, 4)
	var loose := _spawn(AXE)
	room._pick_nearest()
	expect(loose.state == ItemInstance.State.STORED, "C06: full bag sends the item straight to its shelf")
	_no_loss()
	_teardown()
	_epics()
	ItemManager.bag_size = 12
	room.player.position = Vector2(200, 240)  # y=300 은 증강 HUD 낙하 금지 영역 (0.46.0). 물건이 옮겨지지 않는 자리에서 걷는다
	var behind := _spawn(ORE, Vector2(0, 0))
	await _walk(48)
	expect(behind.state == ItemInstance.State.INCOMING, "precondition: left behind on the path")
	var here := _spawn()
	room._click_pick(here)
	expect(here.state == ItemInstance.State.CARRIED and behind.state == ItemInstance.State.CARRIED, "M06: the pick also takes the item on the last 3s path")
	_no_loss()
	_teardown()


func test_all_epics_store_effects_c07_o07_o06_m07_a06() -> void:
	_epics()
	_fill(room.shelves[1], AXE, 1)
	_fill(room.shelves[2], AXE, 1)
	_bag(AXE, 4)
	expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 0) == 1 and ItemManager.carried_ids.is_empty(), "C07: the rest is spread to the neighbour shelves")
	_no_loss()
	_teardown()
	_epics()
	var first: StorageFacility = room.shelves[0]
	for i in first.state.slot_limit:
		ItemManager.floor_into(_spawn(), first.state, 0)
	_fill(room.shelves[1], AXE, 1)
	_bag(AXE, 1)
	_below(first, 20)
	room.shelf = first
	var id: int = ItemManager.carried_ids[0]
	expect(int(room._inventory_drop("shelf:0", {"from": "bag", "ids": [id]})["moved"]) == 1 and ItemManager.items[id].facility_id != first.state.facility_id and ItemManager.items[id].state == ItemInstance.State.STORED, "O07: a full slot forwards to another shelf with the same kind")
	_no_loss()
	_teardown()
	_epics()
	_fill(room.shelves[0], AXE, 4)
	_bag(AXE, 1)
	_below(room.shelves[0], 200)
	room.toggle_shelf()
	expect(room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == room.shelves[0], "O06: remote store window from 200px")
	var far_item: ItemInstance = ItemManager.items[ItemManager.carried_ids[0]]
	expect(int(room._inventory_drop("shelf:%d" % _open_slot(room.shelves[0]), {"from": "bag", "ids": [far_item.instance_id]})["moved"]) == 1 and far_item.state == ItemInstance.State.STORED and far_item.facility_id == room.shelves[0].state.facility_id and room.shelves[0].state.total_items() == 5, "O06: the remote store really moves the item")
	var on_shelf: int = room.shelves[0].state.slot_items.filter(func(a): return not a.is_empty())[0][0]
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [on_shelf]})["moved"]) == 0, "O06: no remote take")
	_no_loss()
	room.close_inventory()
	_teardown()
	_epics()
	_bag(ORE, 1)
	expect(_store(ItemManager.items[ItemManager.carried_ids[0]], 0) == 1, "direct store marks shelf 1")
	for i in 4:
		_carry()
	while ItemManager.has_room():
		_carry(ORE)
	expect(EconomyManager.v22_m07_ready(room.shelves[0].state.facility_id), "M07: ready on a full bag")
	_below(room.shelves[0], 200)
	room.toggle_shelf()
	expect(room.shelf == room.shelves[0] and EconomyManager.v22_m07_remote, "M07: opens the marked shelf from far")
	var marked: StorageFacility = room.shelves[0]
	var kept: int = marked.state.slot_items.filter(func(a): return not a.is_empty())[0][0]
	var out_axe: int = ItemManager.carried_ids.filter(func(i): return ItemManager.items[i].data == AXE)[0]
	var before: int = marked.state.total_items()
	expect(int(room._inventory_drop("shelf:%d" % _open_slot(marked), {"from": "bag", "ids": [out_axe]})["moved"]) == 1 and ItemManager.items[out_axe].facility_id == marked.state.facility_id and marked.state.total_items() == before + 1, "M07: remote store really moves the item")
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [kept]})["moved"]) == 1 and ItemManager.items[kept].state == ItemInstance.State.CARRIED, "M07: remote take really moves the item")
	_no_loss()
	room.close_inventory()
	expect(not EconomyManager.v22_m07_remote and EconomyManager.v22_m07_shelf == "", "M07: closing the window consumes it")
	room.toggle_shelf()
	expect(not EconomyManager.v22_m07_remote and not (room.inventory.mode == InventoryMode.Mode.SHELF and room.shelf == marked), "M07: no second remote use")
	room.close_inventory()
	_teardown()
	_epics()
	ItemManager.bag_size = 24
	for i in 10:
		_carry()
	var ids := ItemManager.carried_ids.duplicate()
	for i in ids.size():
		if ItemManager.carried_ids.has(ids[i]):
			_store(ItemManager.items[ids[i]], 0 if i < 5 else 1)
		if EconomyManager.v22_timers.has("A06"):
			break
	if not EconomyManager.v22_timers.has("A06"):
		for i in 10 - EconomyManager.v22_a06_progress:
			_store(_carry(), 2)
	expect(EconomyManager.v22_timers.has("A06"), "A06: after 10 new direct stores (progress %d)" % EconomyManager.v22_a06_progress)
	ItemManager.bag_size = ItemManager.carried_ids.size() + 4
	var distant := _spawn(ORE, Vector2(300, 0))
	room._click_pick(distant)
	expect(distant.state != ItemInstance.State.INCOMING, "A06: remote pick from 300px")
	_no_loss()
	_teardown()


func test_all_epics_spell_delivery_crisis_a07_d06_d07_r06_r07() -> void:
	_epics()
	_fill(room.shelves[0], AXE, 1)
	_bag(ORE, 1)
	var floor_axe := _spawn(AXE, Vector2(200, 0))
	EconomyManager.v22_a07_casts = 4  # 준비: 4회 시전한 상태
	room.use_active_skill("find_same")
	expect(floor_axe.state == ItemInstance.State.STORED and EconomyManager.v22_a07_casts == 0, "A07: the 5th cast shelves floor items")
	_no_loss()
	_teardown()
	_epics()
	_fill(room.shelves[0], ORE, 4)
	EconomyManager.v22_d07_streak = 2  # 준비: 연속 배달 2회
	var stored: int = room.shelves[0].state.total_items()
	_quest(ORE, 2)
	expect(room.shelves[0].state.total_items() == stored - 1 and DungeonManager.delivery.items.size() == 1, "D07: one item delivered from the shelf")
	var left: int = room.shelves[0].state.slot_items.filter(func(a): return not a.is_empty())[0][0]
	_below(room.shelves[0], 20)
	room.shelf = room.shelves[0]
	expect(int(room._inventory_drop("bag", {"from": "shelf", "ids": [left]})["moved"]) == 1, "take the request item")
	expect(not DungeonManager.quests.is_active() and EconomyManager.v22_d07_streak == 3, "D06: it goes to the zone by itself and the request ends once")
	_teardown()
	_epics()
	DungeonManager.no_failures = false
	DungeonManager.start_dungeon(1)
	DungeonManager.start_battle()
	_fill(room.shelves[0], ORE, 4)
	_floor_to(DungeonManager.floor_limit() + 1)
	DungeonManager._process(0.01)
	expect(EconomyManager.v22_r06_active, "R06: grace over the floor limit")
	var held: int = room.shelves[0].state.total_items()
	DungeonManager.hero_collapsed.emit(1)
	expect(room.shelves[0].state.total_items() == held and EconomyManager.v22_timers.has("R07_CD"), "R07: no drop")
	DungeonManager.no_failures = true
	_teardown()


## RQA-0317: 유효 입력 1회당 1컷 · 누르고 있기 무시 · 최초 진입 0.4초 · 메뉴 복귀 0.4초 보호
func test_ending_input_one_cut_per_press_and_guards() -> void:
	EndingPlayback.request = {"id": "G00", "source": "gameover", "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	tree.root.add_child(scene)
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	scene._unhandled_input(press)
	expect(scene._index == 0 and scene.ENTRY_GUARD_MSEC == 400, "entry: ignored for 0.4s")
	scene._started_ms -= 401
	scene._unhandled_input(press)
	expect(scene._index == 1, "one press, one cut")
	var echo: InputEventKey = press.duplicate()
	echo.echo = true
	for i in 5:
		scene._unhandled_input(echo)
	expect(scene._index == 1, "holding the key does not advance")
	scene._unhandled_input(press)
	expect(scene._index == 2, "a second deliberate press is accepted")
	expect(scene.EPI_GUARD_MSEC == 500, "epilogue guard 0.5s")
	scene.free()
	var menu_script = load("res://scripts/ui/main_menu.gd")
	menu_script.guard_next_entry = true
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	expect(menu.RETURN_QUIET_MSEC == 400 and menu._guard_until > Time.get_ticks_msec(), "menu return: guarded for 0.4s")
	var focused: Control = menu.get_viewport().gui_get_focus_owner()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	tree.root.push_input(enter)
	await tree.process_frame
	expect(is_instance_valid(menu) and menu.is_inside_tree() and menu.get_viewport().gui_get_focus_owner() == focused, "Enter right after returning does nothing")
	menu.free()


## RQA-0326 (DEC-B3-08-04): 주문서 안내. 지속형은 통일 대사, 정리는 성공 문구 없이 대상이 없을 때만 안내
func test_scroll_guidance_lines() -> void:
	_setup([])
	var line := func() -> String: return room.keeper.current_text if room.keeper.is_showing() else ""
	_spawn(AXE, Vector2(120, 0))
	room.debug_apply_scroll("floor_clear")
	expect(DungeonManager.floor_count() == 0 and line.call() == "", "cleanup success: no message, got '%s'" % line.call())
	room.debug_apply_scroll("floor_clear")
	expect(line.call() == room.KEEPER_TEXT["nothing_to_sort"], "nothing to tidy: '%s'" % line.call())
	room.keeper_clear()
	var timed: Array = ScrollEffects.EFFECTS.filter(func(e): return e["id"] not in ["floor_clear", "sp_gain", "sp_random"])
	expect(not timed.is_empty(), "precondition: timed scrolls")
	for e: Dictionary in timed:
		room.keeper_clear()
		room.debug_apply_scroll(e["id"])
		expect(line.call() == room.KEEPER_TEXT["scroll_effect"], "%s: '%s'" % [e["id"], line.call()])
	MagicService.clear()
	_teardown()
