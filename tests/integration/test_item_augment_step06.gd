# ITEM-ASSET-01-STEP06: 신규 아이템과 증강 V2.2 를 합친 뒤의 대표 결정 (DEC-16 ~ 19) 과 연계 검수.
# 실제 게임 씬에서 실제 보관 (_inventory_drop) · 실제 마법 (use_active_skill) · 실제 줍기 (_click_pick, interact) 경로를 쓴다.
# AUDIT=1 이면 "S06|ID|기대|실제|판정" 줄로 찍는다 (보고서용)
extends TestBase

const S := ItemInstance.State
var tree: SceneTree
var room: StorageRoom
var ui: DungeonUi
var shelf: StorageFacility
var _levels: Dictionary


func _setup() -> void:
	_levels = MetaService.levels
	MetaService.levels = {}
	room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	ui = room.find_child("DungeonUi", true, false)
	ui.set_process(false)
	DungeonManager.set_process(false)
	_fresh()


func _teardown() -> void:
	room.free()
	DungeonManager.set_process(true)
	DungeonManager.no_failures = false
	DungeonManager.reset_run()
	MetaService.levels = _levels


func _fresh(aug: Dictionary = {}) -> void:
	for v in room.views.values():
		v.free()
	room.views.clear()
	var blocked := ItemManager.floor_blocked.duplicate()
	ItemManager.reset_run()
	ItemManager.floor_blocked = blocked
	ItemManager.bag_size = 15
	DungeonManager.reset_run()
	DungeonManager.no_failures = true
	EconomyManager.reset_run()
	EconomyManager.v22_mode = true
	EconomyManager.augments = aug
	for s in room.shelves:
		for slot in s.state.slot_items:
			slot.clear()
	shelf = room.shelves[0]
	room.shelf = shelf
	room.player.position = Vector2(260, 300)


func _data(id: String) -> ItemData:
	return load("res://data/items/%s.tres" % id)


func _spawn(id: String, offset := Vector2.ZERO) -> ItemInstance:
	return room.add_item(_data(id), room.player.position + offset)


func _bag(id: String) -> ItemInstance:
	var it := _spawn(id)
	ItemManager.action_source = "augment"
	ItemManager.try_pick_up(it, it.world_position)
	ItemManager.action_source = "direct"
	return it


func _on_shelf(id: String, slot := 0, s: StorageFacility = null) -> ItemInstance:
	var it := _spawn(id)
	ItemManager.floor_into(it, (s if s != null else shelf).state, slot)
	return it


func _store(items: Array, slot := 0) -> void:
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	room._inventory_drop("shelf:%d" % slot, {"from": "bag", "ids": items.map(func(i: ItemInstance) -> int: return i.instance_id)})
	room.player.position = Vector2(260, 300)


## 실제 마법 (같은 아이템 찾기) 1회
func _cast() -> void:
	var held := _bag("potion_hp_l")
	MetaService.levels = {"find_same": 1}
	room._find_cd = 0.0
	room.use_active_skill("find_same")
	room._clear_find_highlight()
	MetaService.levels = {}
	ItemManager.carried_ids.erase(held.instance_id)
	ItemManager.items.erase(held.instance_id)


func _quest(lines: Dictionary) -> void:
	DungeonManager.spawn_quest_now({"fixed_lines": lines.keys().map(func(k: String) -> Dictionary: return {"item_kind": k, "required": lines[k]}), "time_limit": 20.0, "sp": 3})


func _states(items: Array) -> Array:
	return items.map(func(i: ItemInstance) -> int: return i.state)


func _count(items: Array, state: S) -> int:
	return _states(items).count(state)


func _check(id: String, expected: Variant, actual: Variant) -> void:
	expect(str(expected) == str(actual), "%s expected %s got %s" % [id, expected, actual])
	if OS.has_environment("AUDIT"):
		print("S06|%s|%s|%s|%s" % [id, expected, actual, "PASS" if str(expected) == str(actual) else "FAIL"])


## ---- DEC-16: A05 · A07 은 실제로 보관했을 때만 발동 횟수를 쓴다 ----

const NEED := {"A05": 8, "A07": 5}


func _progress(id: String) -> int:
	return EconomyManager.v22_a05_progress if id == "A05" else EconomyManager.v22_a07_casts


func _arm(id: String) -> void:
	if id == "A05":
		EconomyManager.v22_a05_progress = 7
	else:
		EconomyManager.v22_a07_casts = 4


## 발동 조건을 한 번 채운다. A05 는 새 물건 (잡템) 1개를 선반에 직접 보관, A07 은 마법 1회
func _step(id: String) -> void:
	if id == "A05":
		_store([_bag("cactus")], 2)
	else:
		_cast()


func test_dec16_nothing_storable_keeps_the_count() -> void:
	_setup()
	for id: String in NEED:
		# 보호 대상만
		_fresh({id: 1})
		_on_shelf("iron_sword")
		_quest({"cat:무기": 1})
		var asked := [_spawn("iron_sword"), _spawn("iron_sword")]
		_arm(id)
		_step(id)
		_check("%s-보호만" % id, [NEED[id], [S.INCOMING, S.INCOMING]], [_progress(id), _states(asked)])
		_step(id)  # 되풀이해도 쌓이지 않는다
		_check("%s-보호만-반복" % id, NEED[id], _progress(id))
		DungeonManager.quests.fail_active()  # 요청이 끝나면 다음 조건에서 바로 발동
		_step(id)
		_check("%s-요청종료" % id, [0, [S.STORED, S.STORED]], [_progress(id), _states(asked)])
		# 여러 분류 요청 가운데 무기만 채움: 보호가 남아 있으므로 보관하지 않고, 횟수도 쓰지 않는다
		_fresh({id: 1})
		_on_shelf("iron_sword")
		_quest({"cat:무기": 1, "cat:음식": 1})
		DungeonManager.put_in_delivery(_bag("wooden_sword"))
		asked = [_spawn("iron_sword"), _spawn("iron_sword"), _spawn("iron_sword")]
		_arm(id)
		_step(id)
		_check("%s-일부충족" % id, [NEED[id], 3, false], [_progress(id), _count(asked, S.INCOMING), ui.wants_for_quest(asked[0])])
		# 바닥이 비었음 · 같은 종류가 있는 선반이 없음
		_fresh({id: 1})
		_on_shelf("iron_sword")
		_arm(id)
		_step(id)
		_check("%s-바닥없음" % id, NEED[id], _progress(id))
		_spawn("ruby_ring")
		_spawn("scroll")
		_step(id)
		_check("%s-같은종류없음" % id, NEED[id], _progress(id))
		# 보관 공간 부족: 자리가 나면 다음 조건에서 발동
		_fresh({id: 1})
		var held: Array = []
		for k in 2:
			for i in shelf.state.slot_limit:
				held.append(_on_shelf("iron_sword", k))
		_on_shelf("cactus", 2)
		var late := _spawn("iron_sword")
		_arm(id)
		_step(id)
		_check("%s-공간부족" % id, [NEED[id], S.INCOMING], [_progress(id), late.state])
		ItemManager.take_out(held[0], shelf.state)
		_step(id)
		_check("%s-공간확보" % id, [0, S.STORED], [_progress(id), late.state])
	_teardown()


func test_dec16_success_uses_the_count_and_charge_rules_stay() -> void:
	_setup()
	for id: String in NEED:
		# 보호 대상과 비보호 대상이 섞임: 비보호만 보관하고 횟수를 쓴다
		_fresh({id: 1})
		_on_shelf("iron_sword")
		_on_shelf("herb", 1)
		_quest({"cat:무기": 1})
		var asked := [_spawn("iron_sword"), _spawn("iron_sword")]
		var free := [_spawn("herb"), _spawn("herb")]
		_arm(id)
		_step(id)
		_check("%s-혼재" % id, [0, 2, 2], [_progress(id), _count(asked, S.INCOMING), _count(free, S.STORED)])
		# 처음부터 세기: 정해진 횟수 전에는 발동하지 않고, 쓴 뒤에는 다시 처음부터
		_fresh({id: 1})
		_on_shelf("herb", 1)
		var fired := []
		for n in NEED[id] * 2:
			var it := _spawn("herb")
			_step(id)
			if it.state == S.STORED:
				fired.append(n + 1)
			else:
				ItemManager.items.erase(it.instance_id)
				if room.views.has(it.instance_id):
					room.views[it.instance_id].free()
					room.views.erase(it.instance_id)
			if shelf.state.slot_items[2].size() > 1:
				shelf.state.slot_items[2].resize(1)  # 잡템 칸을 비워 계속 보관할 수 있게 한다
		_check("%s-횟수" % id, [NEED[id], NEED[id] * 2], fired)
		# 증강이 없으면 세지도 발동하지도 않는다
		_fresh()
		_on_shelf("herb", 1)
		var idle := _spawn("herb")
		_arm(id)
		_step(id)
		_check("%s-미보유" % id, [NEED[id] - 1, S.INCOMING], [_progress(id), idle.state])
		# 못 쓴 발동은 저장 · 불러오기 뒤에도 남는다
		_fresh({id: 1})
		_arm(id)
		_step(id)
		EconomyManager.v22_run_from_dict(JSON.parse_string(JSON.stringify(EconomyManager.v22_run_to_dict())))
		_check("%s-저장" % id, NEED[id], _progress(id))
	# A05: 여러 개를 한 번에 보관하면서 8번째가 못 발동해도 남은 개수와 합쳐 8 을 넘지 않는다
	_fresh({"A05": 1})
	EconomyManager.v22_a05_progress = 6
	_store([_bag("herb"), _bag("herb"), _bag("herb"), _bag("herb")])
	_check("A05-묶음", 8, EconomyManager.v22_a05_progress)
	# A07: 최대 10개
	_fresh({"A07": 1})
	_on_shelf("herb")
	_arm("A07")
	var many := range(12).map(func(_i: int) -> ItemInstance: return _spawn("herb"))
	_step("A07")
	_check("A07-최대", [10, 0], [_count(many, S.STORED), _progress("A07")])
	_teardown()


## ---- DEC-17: C01 은 요청 물건도 더 줍는다 (C01 만의 예외, 공통 보호는 그대로) ----

func test_dec17_c01_picks_requested_items_too() -> void:
	_setup()
	for c in [["cat:무기", "iron_sword", "wooden_sword"], ["cat:방어구", "iron_helmet", "leather_armor"], ["cat:장신구", "ruby_ring", "copper_ring"], ["cat:음식", "camp_stew", "traveler_bread"], ["potion_hp", "potion_hp", "potion_hp_m"]]:
		_fresh({"C01": 1})
		_quest({c[0]: 3})
		var same := [_spawn(c[1]), _spawn(c[1]), _spawn(c[1])]
		var other := _spawn(c[2])
		room._click_pick(same[0])
		_check("C01-%s" % c[0], [2, S.INCOMING, 1, true], [_count(same, S.CARRIED), other.state, EconomyManager.v22_counts["pick"], DungeonManager.is_protected(same[2])])
	# 비발동: 가방이 참 · 거리 밖 · 다른 종류만 · 증강 없음
	_fresh({"C01": 1})
	_quest({"cat:무기": 3})
	ItemManager.bag_size = 1
	var a := [_spawn("iron_sword"), _spawn("iron_sword")]
	room._click_pick(a[0])
	_check("C01-가방참", 1, _count(a, S.CARRIED))
	_fresh({"C01": 1})
	_quest({"cat:무기": 3})
	a = [_spawn("iron_sword"), _spawn("iron_sword", Vector2(StorageService.PICKUP_RANGE + 1.0, 0)), _spawn("wooden_sword")]
	room._click_pick(a[0])
	_check("C01-거리밖", 1, _count(a, S.CARRIED))
	_fresh()
	_quest({"cat:무기": 3})
	a = [_spawn("iron_sword"), _spawn("iron_sword")]
	room._click_pick(a[0])
	_check("C01-미보유", 1, _count(a, S.CARRIED))
	# 같은 상황의 다른 추가 줍기 증강은 요청 물건을 건드리지 않는다 (예외가 번지지 않음)
	_fresh({"O02": 1, "A02": 1, "M04": 1})
	EconomyManager.v22_o02_charge = true
	EconomyManager.v22_a02_charge = true
	EconomyManager.v22_walk_sec = 0.5
	_quest({"cat:무기": 3})
	a = [_spawn("iron_sword"), _spawn("iron_sword"), _spawn("iron_sword")]
	room._click_pick(a[0])
	_check("C01-다른증강", 1, _count(a, S.CARRIED))
	_teardown()


## ---- DEC-18: C06 의 Space 자동 보관은 요청 물건을 빼고, 직접 클릭 · 직접 보관은 막지 않는다 ----

func _full_bag() -> void:
	ItemManager.bag_size = 1
	_bag("cactus")


func test_dec18_c06_space_skips_requested_items() -> void:
	_setup()
	for c in [["cat:무기", "iron_sword"], ["cat:음식", "camp_stew"], ["cat:장신구", "ruby_ring"], ["potion_hp", "potion_hp"]]:
		_fresh({"C06": 1})
		_on_shelf(c[1])
		_on_shelf("herb", 1)
		_quest({c[0]: 1})
		_full_bag()
		var asked := _spawn(c[1])
		room.interact()
		_check("C06-보호만-%s" % c[0], S.INCOMING, asked.state)
		var free := _spawn("herb", Vector2(10, 0))  # 요청 물건보다 멀다
		room.interact()
		_check("C06-혼재-%s" % c[0], [S.INCOMING, S.STORED], [asked.state, free.state])
		DungeonManager.quests.fail_active()
		room.interact()
		_check("C06-요청종료-%s" % c[0], [S.STORED, 1], [asked.state, ItemManager.carried_ids.size()])
	# 직접 클릭한 요청 물건 · 직접 끌어 놓은 요청 물건은 그대로 보관된다
	_fresh({"C06": 1})
	_on_shelf("iron_sword")
	_quest({"cat:무기": 1})
	_full_bag()
	var clicked := _spawn("iron_sword")
	room._click_pick(clicked)
	_check("C06-클릭", S.STORED, clicked.state)
	ItemManager.bag_size = 2
	var held := _bag("iron_sword")
	_store([held])
	_check("C06-직접보관", S.STORED, held.state)
	# 비발동: 가방에 자리가 있음 (보통 줍기) · 같은 종류 선반 없음 · 증강 없음
	_fresh({"C06": 1})
	_on_shelf("herb")
	var it := _spawn("herb")
	room.interact()
	_check("C06-자리있음", S.CARRIED, it.state)
	_fresh({"C06": 1})
	_full_bag()
	it = _spawn("herb")
	room.interact()
	_check("C06-선반없음", S.INCOMING, it.state)
	_fresh()
	_on_shelf("herb")
	_full_bag()
	it = _spawn("herb")
	room.interact()
	_check("C06-미보유", S.INCOMING, it.state)
	_teardown()


## ---- DEC-19: 자동 줍기 안내 문구 ----

func test_dec19_auto_pick_message_tells_blocked_from_empty() -> void:
	_setup()
	var empty := "주울 게 없다냥!"
	var blocked := "지금은 주울 수 있는\n물건이 없다냥!"
	var said := func() -> Array:
		room.keeper.clear()
		room._auto_cd = 0.0
		MetaService.levels = {"auto_pick": 1}
		room.use_active_skill("auto_pick")
		MetaService.levels = {}
		return [room.keeper.current_text, room._auto_cd]
	_check("문구-바닥없음", [empty, 0.0], said.call())
	_on_shelf("herb")
	_check("문구-선반에만", [empty, 0.0], said.call())
	var asked := _spawn("iron_sword")
	_quest({"cat:무기": 1})
	_check("문구-요청물건만", [blocked, 0.0], said.call())
	_check("문구-물건유지", S.INCOMING, asked.state)
	DungeonManager.quests.fail_active()
	var ok: Array = said.call()
	_check("문구-요청종료", [S.CARRIED, true], [asked.state, float(ok[1]) > 0.0])
	_fresh()
	_spawn("scroll")
	_check("문구-주문서만", [blocked, 0.0], said.call())
	_fresh()
	_full_bag()
	_spawn("herb")
	_check("문구-가방참", ["더는 못 들겠다냥!", 0.0], said.call())
	_teardown()


## ---- P03: D02 · D07 · D06 자동 전달의 수량 · 분류 · 완료 · 보상 ----

const MIX := {"무기": ["iron_sword", "wooden_sword"], "방어구": ["iron_helmet", "leather_armor"], "장신구": ["ruby_ring", "copper_ring"], "음식": ["camp_stew", "traveler_bread"]}


func test_p03_auto_delivery_counts_match_the_request() -> void:
	_setup()
	for c: String in MIX:
		var a: String = MIX[c][0]
		var b: String = MIX[c][1]
		var wrong: String = MIX["음식" if c != "음식" else "무기"][0]
		# D02 1개 + D07 (연속 3회 → 2개). 섞인 종류를 받고, 다른 분류 · 잡템은 남는다. 모자란 만큼은 요청이 계속된다
		_fresh({"D02": 1, "D07": 1})
		EconomyManager.v22_d07_streak = 3
		var stored := [_on_shelf(a, 0), _on_shelf(b, 0), _on_shelf(a, 0)]
		var others := [_on_shelf(wrong, 1), _on_shelf("herb", 1), _bag("copper_ore")]
		var held := [_bag(a), _bag(b)]
		_quest({"cat:" + c: 4})
		var q: Quest = DungeonManager.quests.quest
		_check("D02D07-%s" % c, [3, 1, 2, 3, true], [int(q.lines[0]["delivered"]), _count(held, S.DELIVERED), _count(stored, S.DELIVERED), _count(others, S.STORED) + _count(others, S.CARRIED), DungeonManager.quests.is_active()])
		var sp := EconomyManager.run_sp
		room.player.position = WorldView.delivery_zone().get_center()
		room.open_inventory()
		room._inventory_drop("zone", {"from": "bag", "ids": [held[1].instance_id]})
		room.close_inventory()
		_check("D02D07-완료-%s" % c, [Quest.Status.SUCCESS, false, 3, 4], [q.status, DungeonManager.quests.is_active(), EconomyManager.run_sp - sp, EconomyManager.v22_d07_streak])
		# 필요한 수보다 많이 있어도 요청 수량까지만
		_fresh({"D02": 1, "D07": 1})
		EconomyManager.v22_d07_streak = 9
		stored = [_on_shelf(a, 0), _on_shelf(b, 0), _on_shelf(a, 0), _on_shelf(b, 1)]
		held = [_bag(b), _bag(a)]
		sp = EconomyManager.run_sp
		_quest({"cat:" + c: 3})
		_check("D02D07-초과없음-%s" % c, [1, 2, 3, false], [_count(held, S.CARRIED), _count(stored, S.STORED), EconomyManager.run_sp - sp, DungeonManager.quests.is_active()])
		# 요청 분류가 전혀 없으면 아무것도 나가지 않는다
		_fresh({"D02": 1, "D07": 1})
		EconomyManager.v22_d07_streak = 3
		others = [_on_shelf(wrong, 0), _bag(wrong), _bag("herb")]
		_quest({"cat:" + c: 1})
		_check("D02D07-다른분류-%s" % c, [1, 2, 0], [_count(others, S.STORED), _count(others, S.CARRIED), int(DungeonManager.quests.quest.lines[0]["delivered"])])
	# 회복약 줄은 단계까지 같아야 한다
	_fresh({"D02": 1})
	var pots := [_bag("potion_hp"), _bag("potion_hp_m")]
	_quest({"potion_hp_m": 2})
	_check("D02-회복약단계", [S.CARRIED, S.DELIVERED], _states(pots))
	_teardown()


## ---- P03: 물건 종류 · 분류 · 보호를 보지 않는 증강. 신규 아이템으로 그대로 발동하는지만 본다 ----

func test_p03_item_neutral_augments_still_work_with_new_items() -> void:
	_setup()
	var E := EconomyManager
	var one := func(id: String, extra := {}) -> void:
		var a := {id: 1}
		a.merge(extra)
		_fresh(a)
	one.call("M01")
	var idle := E.v22_move_bonus()
	_bag("camp_stew")
	_check("M01", [0.25, 0.0], [idle, E.v22_move_bonus()])
	one.call("M02")
	_store([_bag("ruby_ring")])
	_check("M02", 0.2, E.v22_move_bonus())
	one.call("M03")
	E.v22_walk_sec = 1.9
	idle = E.v22_pickup_bonus()
	E.v22_walk_sec = 2.0
	_check("M03", [0.0, 0.5], [idle, E.v22_pickup_bonus()])
	one.call("M05")
	_store([_bag("ruby_ring")])
	idle = E.v22_move_bonus()
	shelf = room.shelves[1]
	room.shelf = shelf
	_store([_bag("camp_stew")])
	_check("M05", [0.0, 0.4], [idle, E.v22_move_bonus()])
	one.call("M07")
	_store([_bag("copper_ore")])
	ItemManager.bag_size = 2
	_bag("camp_stew")
	idle = 1.0 if E.v22_m07_ready(shelf.state.facility_id) else 0.0
	room._click_pick(_spawn("iron_sword"))
	_check("M07", [0.0, true, false], [idle, E.v22_m07_ready(shelf.state.facility_id), E.v22_m07_ready(room.shelves[1].state.facility_id)])
	one.call("C02")
	ItemManager.bag_size = 2
	_bag("camp_stew")
	idle = E.v22_move_bonus()
	_bag("herb")
	_check("C02", [0.0, 0.2], [idle, E.v22_move_bonus()])
	one.call("C03")
	_bag("ruby_ring")
	idle = E.v22_store_range_mul()
	_bag("herb")
	_check("C03", [2.0, 1.0], [idle, E.v22_store_range_mul()])
	one.call("O03")
	_store([_bag("camp_stew")])
	idle = E.v22_move_bonus()
	_store([_bag("ruby_ring")], 1)
	_check("O03", [0.0, 0.25], [idle, E.v22_move_bonus()])
	one.call("D01")
	idle = E.v22_move_bonus()
	_quest({"cat:음식": 1})
	_check("D01", [0.0, 0.35], [idle, E.v22_move_bonus()])
	one.call("A01")
	room._auto_cd = 10.0
	MetaService.levels = {"auto_pick": 1}
	var five: Array = ["camp_stew", "ruby_ring", "herb", "copper_ore", "slime_gel"].map(func(k: String) -> ItemInstance: return _bag(k))
	_store(five.slice(0, 4))
	room._v22_a01_apply()
	idle = room._auto_cd
	_store([five[4]], 1)
	room._v22_a01_apply()
	_check("A01", [10.0, 8.0], [idle, snappedf(room._auto_cd, 0.01)])
	one.call("A03")
	for k in ["camp_stew", "ruby_ring", "herb", "copper_ore", "slime_gel"]:
		room._click_pick(_spawn(k))
	idle = E.v22_pickup_mul()
	room._click_pick(_spawn("iron_sword"))
	_check("A03", [1.0, 3.0], [idle, E.v22_pickup_mul()])
	one.call("A04")
	room._auto_cd = 0.0
	MetaService.levels = {"find_same": 1, "auto_pick": 1}
	_bag("camp_stew")
	_spawn("ruby_ring")
	room._find_cd = 0.0
	room.use_active_skill("find_same")
	var before: float = room._find_cd
	room.use_active_skill("auto_pick")
	_check("A04", 0.8, snappedf(room._find_cd / before, 0.001))
	MetaService.levels = {}
	for id in ["R01", "R05"]:
		one.call(id)
		var need := ceili(DungeonManager.floor_limit() * (0.7 if id == "R01" else 0.8))
		var ids := ["camp_stew", "ruby_ring", "herb", "copper_ore", "slime_gel", "iron_sword", "potion_hp"]
		for i in need - 1:
			_spawn(ids[i % ids.size()])
		var hit := func() -> bool: return E.v22_move_bonus() == 0.25 if id == "R01" else E.v22_r05_check(DungeonManager.floor_count(), DungeonManager.floor_limit())
		idle = 1.0 if hit.call() else 0.0
		_spawn("camp_stew")
		_check(id, [0.0, true], [idle, hit.call()])
	one.call("R06")
	_check("R06", [true, false], [E.v22_r06_start(), E.v22_r06_start()])
	one.call("R07")
	_check("R07", [true, false], [E.v22_r07_try(), E.v22_r07_try()])
	_teardown()


## ---- P03: 영구 스킬 × 증강 동시 적용 ----

func test_p03_skills_and_augments_together() -> void:
	_setup()
	# 자동 정리로 선반이 가득 차면 O02 가 준비되고, 요청 물건은 보자기에 남는다
	_fresh({"O02": 1})
	for k in shelf.state.slot_count:
		for i in shelf.state.slot_limit - (1 if k == 0 else 0):
			_on_shelf("herb", k)
	EconomyManager.v22_o02_charge = false
	_quest({"cat:음식": 1})
	var bag := [_bag("herb"), _bag("camp_stew")]
	room.auto_sort()
	_check("자동정리+O02", [S.STORED, S.CARRIED, true], [bag[0].state, bag[1].state, EconomyManager.v22_o02_charge])
	# 자동 정리는 새 물건 직접 보관이 아니므로 A05 · A06 횟수를 올리지 않는다
	_fresh({"A05": 1, "A06": 1})
	_bag("herb")
	room.auto_sort()
	_check("자동정리+A05A06", [0, 0], [EconomyManager.v22_a05_progress, EconomyManager.v22_a06_progress])
	# 임시 보관은 요청 물건을 두고 나머지만 분리한다. A07 이 남은 물건을 정리해도 분리된 물건은 건드리지 않는다
	_fresh({"A07": 1})
	_on_shelf("herb")
	_quest({"cat:장신구": 1})
	var floor_items := [_spawn("ruby_ring"), _spawn("herb"), _spawn("herb")]
	MetaService.levels = {"temp_store": 1}
	DungeonManager.temp_cd = 0.0
	DungeonManager.try_temp_store()
	MetaService.levels = {}
	var parted := _states(floor_items)
	_arm("A07")
	_cast()
	_check("임시보관+A07", [[S.INCOMING, S.TEMP, S.TEMP], [S.INCOMING, S.TEMP, S.TEMP], 5], [parted, _states(floor_items), EconomyManager.v22_a07_casts])
	DungeonManager._return_temp()
	_cast()
	_check("임시보관+A07-복귀", [[S.INCOMING, S.STORED, S.STORED], 0], [_states(floor_items), EconomyManager.v22_a07_casts])
	# 요청 물건 표시는 필요한 개수 (줄마다 1개, 모두 3개) 만큼이고, 모두 보호 대상이다
	_fresh()
	MetaService.levels = {"quest_mark": 1}
	for id: String in room.ITEM_IDS:
		_spawn(id)
	_quest({"cat:음식": 1, "cat:장신구": 1, "potion_hp": 1})
	ui._mark_quest_items()
	var marked := room.views.values().filter(func(v: ItemView) -> bool: return v.quest_outline)
	_check("요청표시", [3, true], [marked.size(), marked.all(func(v: ItemView) -> bool: return DungeonManager.is_protected(v.item))])
	MetaService.levels = {}
	_teardown()
