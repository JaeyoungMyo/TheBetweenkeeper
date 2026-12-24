# ITEM-ASSET-01-STEP05-R01: 신규 카테고리와 긴급 요청 · 영구 스킬 · 런 증강 연계 검수.
# 증강 기대값은 증강 V2.2 최신 사양 (0.43.0, AUGMENT-BALANCE-01) 이다 (STEP06 P01 갱신).
# 실제 게임 씬 · 실제 입고 함수 · 실제 요청 생성 (전투 시작 → 조우) · 포탈 전달 경로를 쓴다.
# AUDIT=1 이면 항목별 기대값 · 실제값을 "R01|ID|기대|실제|판정" 줄로 찍는다 (보고서용)
extends TestBase

const REQUEST_CATS := ["무기", "방어구", "장신구", "음식"]
## 분류마다 [A, 같은 분류의 다른 종류 B]
const PAIRS := {
	"무기": ["wooden_sword", "iron_sword"], "방어구": ["leather_armor", "iron_helmet"], "장신구": ["copper_ring", "ruby_ring"],
	"음식": ["traveler_bread", "camp_stew"], "물약": ["potion_hp", "potion_hp_m"], "광물": ["copper_ore", "iron_ore"],
	"자연물": ["herb", "cactus"], "전리품": ["slime_gel", "dark_slime_gel"],
}
const JUNK := ["copper_ore", "herb", "slime_gel"]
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
	ItemManager.bag_size = 24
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
	ItemManager.action_source = "augment"  # 준비 동작은 직접 줍기로 세지 않는다
	ItemManager.try_pick_up(it, it.world_position)
	ItemManager.action_source = "direct"
	return it


func _on_shelf(id: String, slot := 0, s: StorageFacility = null) -> ItemInstance:
	var it := _spawn(id)
	ItemManager.floor_into(it, (s if s != null else shelf).state, slot)
	return it


func _store(it: ItemInstance, slot := 0) -> int:
	room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
	return int(room._inventory_drop("shelf:%d" % slot, {"from": "bag", "ids": [it.instance_id]})["moved"])


func _deliver(it: ItemInstance) -> void:
	room.player.position = WorldView.delivery_zone().get_center()
	room.open_inventory()
	room._inventory_drop("zone", {"from": "bag", "ids": [it.instance_id]})


func _quest(kind: String, required := 1) -> void:
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": kind, "required": required}], "time_limit": 20.0, "sp": 3})


func _check(id: String, expected: Variant, actual: Variant) -> void:
	expect(str(expected) == str(actual), "%s expected %s got %s" % [id, expected, actual])
	if OS.has_environment("AUDIT"):
		print("R01|%s|%s|%s|%s" % [id, expected, actual, "PASS" if str(expected) == str(actual) else "FAIL"])


func _in_bag(items: Array) -> int:
	return items.filter(func(i: ItemInstance) -> bool: return i.state == ItemInstance.State.CARRIED).size()


## 실제 마법 (같은 아이템 찾기) 을 n 번 성공시킨다. 빈손이면 발동하지 않으므로 잠깐 물건을 든다
func _cast_magic(n: int) -> void:
	var levels: Dictionary = MetaService.levels
	MetaService.levels = levels.merged({"find_same": 1})
	var held := _bag("potion_hp_l")
	for i in n:
		room._find_cd = 0.0
		room.use_active_skill("find_same")
	room._clear_find_highlight()
	ItemManager.carried_ids.erase(held.instance_id)
	ItemManager.items.erase(held.instance_id)
	MetaService.levels = levels


## 실제 입고 함수로 창고를 채우고, 전투 시작 → 조우 (실제 경로) 로 일반 요청을 낸다
func _natural_request(no: int, seed_value: int) -> void:
	_fresh()
	seed(seed_value)
	room._magic_rng.seed = seed_value  # 주문서 추첨도 고정해 매번 같은 결과가 나오게 한다
	DungeonManager.rng.seed = seed_value
	DungeonManager.start_dungeon(no)
	for i in 3:
		ui._on_intake(15, [])
	DungeonManager.flow.battle_index = int(DungeonManager.flow.quest_battles[0]) - 1
	DungeonManager.start_battle()
	DungeonManager.battle_tick(DungeonFlow.ENCOUNTER_SECONDS)


func test_natural_requests_in_every_dungeon_use_only_provided_categories() -> void:
	_setup()
	var seen := {}
	for no in range(1, 11):
		var pool := DungeonTable.items_for(no)
		var cats := DungeonTable.categories_for(no)
		var got := {}
		var bad := []
		for t in 25:
			_natural_request(no, no * 1000 + t)
			for it: ItemInstance in ItemManager.items.values():
				if not (it.data.item_id in pool) and it.data.item_id != "scroll":
					bad.append("intake " + it.data.item_id)
			if not DungeonManager.quests.is_active():
				bad.append("no request (seed %d)" % t)
				continue
			for l in DungeonManager.quests.quest.lines:
				var kind := str(l["item_kind"])
				var c := QuestRules.kind_label(kind) if kind.begins_with("cat:") else String(_data(kind).category)
				got[c] = int(got.get(c, 0)) + 1
				if not (c in cats) or not (c in QuestRules.QUEST_CATEGORIES) or (c == "물약" and kind != DungeonRules.potion_for(no)):
					bad.append(kind)
		_check("REQ-NAT-D%02d" % no, [], bad)
		if no > 1:  # 던전 1 은 고정 요청 (회복약 · 무기 · 방어구)
			var want: Array = QuestRules.QUEST_CATEGORIES.filter(func(c: String) -> bool: return c in cats)
			_check("REQ-NAT-SEEN-D%02d" % no, want, want.filter(func(c: String) -> bool: return got.has(c)))
		for c in got:
			seen[c] = true
	_check("REQ-NAT-ALL5", 5, seen.size())
	_teardown()


## 보스전 요청 (보스 시각 경로) 도 그 던전 분류만 쓰고, 여러 번 내면 다섯 분류가 모두 나온다
func test_natural_boss_requests_use_only_provided_categories() -> void:
	_setup()
	for no in [2, 4, 10]:
		var cats := DungeonTable.categories_for(no)
		var got := {}
		var bad := []
		# 보스 요청은 회복약만인 때가 많다. 40번 뒤에도 안 나온 분류가 있으면 나올 때까지 (최대 300번) 더 낸다
		for t in 300:
			if t >= 40 and cats.filter(func(c: String) -> bool: return c in QuestRules.QUEST_CATEGORIES).all(func(c: String) -> bool: return got.has(c)):
				break
			_natural_request(no, no * 5000 + t)
			DungeonManager.start_dungeon(no)
			DungeonManager.quests.quest = null
			DungeonManager.flow.battle_index = DungeonManager.flow.battle_total - 1
			DungeonManager.start_battle()
			DungeonManager.boss_tick(1000.0)
			if not DungeonManager.quests.is_active():
				bad.append("no request (seed %d)" % t)
				continue
			for l in DungeonManager.quests.quest.lines:
				var kind := str(l["item_kind"])
				var c := QuestRules.kind_label(kind) if kind.begins_with("cat:") else String(_data(kind).category)
				got[c] = true
				if not (c in cats) or not (c in QuestRules.QUEST_CATEGORIES):
					bad.append(kind)
		_check("REQ-BOSS-D%02d" % no, [], bad)
		var want: Array = QuestRules.QUEST_CATEGORIES.filter(func(c: String) -> bool: return c in cats)
		_check("REQ-BOSS-SEEN-D%02d" % no, want, want.filter(func(c: String) -> bool: return got.has(c)))
	_teardown()


## 자연 발생 요청 전체 흐름: 생성 → UI → 틀린 분류 거부 → 전달 → 보상 · 종료
func test_natural_request_full_flow_for_each_category() -> void:
	_setup()
	for c: String in ["물약"] + REQUEST_CATS:
		var found := false
		for t in 60:
			_natural_request(4, 7000 + t)
			var kind := DungeonRules.potion_for(4) if c == "물약" else "cat:" + c
			if not DungeonManager.quests.is_active() or not DungeonManager.quests.quest.lines.any(func(l: Dictionary) -> bool: return l["item_kind"] == kind):
				continue
			found = true
			var q: Quest = DungeonManager.quests.quest
			ui._show_quest(DungeonManager.quests, "긴급 요청")
			var label := c if c != "물약" else String(_data(kind).display_name)
			_check("REQ-UI-%s" % c, true, ui._quest_text.text.contains("%s (0/" % label) and ui._quest_box.visible)
			var sp := EconomyManager.run_sp
			var ok := int(EconomyManager.run_stats.get("quest_success", 0))
			for id in JUNK:
				_deliver(_bag(id))
			_check("REQ-WRONG-%s" % c, 0, q.lines.reduce(func(a: int, l: Dictionary) -> int: return a + int(l["delivered"]), 0))
			for l in q.lines.duplicate(true):
				for i in int(l["required"]):
					var have: Array = ItemManager.items.values().filter(func(it: ItemInstance) -> bool: return it.state == ItemInstance.State.INCOMING and QuestRules.line_matches(l["item_kind"], it.data))
					var it: ItemInstance = have[0]
					ItemManager.try_pick_up(it, it.world_position)
					_deliver(it)
			_check("REQ-DONE-%s" % c, [Quest.Status.SUCCESS, false, int(DungeonManager.flow.config["quest_reward_sp"]), 1], [q.status, DungeonManager.quests.is_active(), EconomyManager.run_sp - sp, int(EconomyManager.run_stats.get("quest_success", 0)) - ok])
			break
		_check("REQ-FOUND-%s" % c, true, found)
	_teardown()


func test_category_line_takes_any_kind_and_rejects_other_categories() -> void:
	_setup()
	for c: String in REQUEST_CATS:
		_fresh()
		_quest("cat:" + c, 2)
		var q: Quest = DungeonManager.quests.quest
		for other: String in PAIRS:
			if other != c:
				var it := _bag(PAIRS[other][0])
				_deliver(it)
				if int(q.lines[0]["delivered"]) != 0 or it.state != ItemInstance.State.INCOMING:
					expect(false, "%s line took %s" % [c, other])
		_check("REQ-REJECT-%s" % c, 0, q.lines[0]["delivered"])
		_deliver(_bag(PAIRS[c][0]))
		_check("REQ-ALT-FIRST-%s" % c, [1, true], [q.lines[0]["delivered"], DungeonManager.quests.is_active()])
		_deliver(_bag(PAIRS[c][1]))
		_check("REQ-ALT-BOTH-%s" % c, Quest.Status.SUCCESS, q.status)
	# 회복약은 그 던전 단계만 (기존 규칙 유지)
	_fresh()
	_quest("potion_hp_m")
	_deliver(_bag("potion_hp"))
	_check("REQ-REJECT-물약", 0, DungeonManager.quests.quest.lines[0]["delivered"])
	var done: Quest = DungeonManager.quests.quest
	_deliver(_bag("potion_hp_m"))
	_check("REQ-ALT-물약", Quest.Status.SUCCESS, done.status)
	_teardown()


## 앞에서 남은 물건이 있어도 그 던전에 없는 분류 (던전 1 ~ 3 의 장신구) 는 요청하지 않는다
func test_leftover_of_a_missing_category_is_never_requested() -> void:
	_setup()
	for no in [2, 3, 4]:
		var hit := 0
		for t in 40:
			_fresh()
			DungeonManager.rng.seed = t
			DungeonManager.start_dungeon(no)
			for id in ["copper_ring", "copper_ring", "ruby_ring", "ruby_ring", DungeonRules.potion_for(no), "wooden_sword", "iron_sword", "leather_armor", "traveler_bread", "camp_stew", "copper_ore", "herb", "slime_gel"]:
				_spawn(id)
			DungeonManager.flow.battle_index = int(DungeonManager.flow.quest_battles[0]) - 1
			DungeonManager.start_battle()
			DungeonManager.battle_tick(DungeonFlow.ENCOUNTER_SECONDS)
			if DungeonManager.quests.is_active() and DungeonManager.quests.quest.lines.any(func(l: Dictionary) -> bool: return l["item_kind"] == "cat:장신구"):
				hit += 1
		_check("REQ-MISSING-D%02d" % no, no == 4, hit > 0)
	_teardown()


## 같은 품목 (item_id) 효과: 8개 분류 모두에서 같은 종류에만 걸리고, 같은 분류의 다른 종류로 번지지 않는다
func test_same_kind_effects_in_every_category() -> void:
	_setup()
	for c: String in PAIRS:
		var a: String = PAIRS[c][0]
		var b: String = PAIRS[c][1]
		# C01 끼워 담기: 1개 더, 다른 종류는 그대로
		_fresh({"C01": 1})
		var first := _spawn(a)
		var set_a := [first, _spawn(a), _spawn(a)]
		var set_b := [_spawn(b)]
		room._click_pick(first)
		_check("AUG-C01-%s" % c, [2, 0], [_in_bag(set_a), _in_bag(set_b)])
		_fresh({"C01": 1})
		first = _spawn(a)
		set_b = [_spawn(b), _spawn(b)]
		room._click_pick(first)
		_check("AUG-C01-OFF-%s" % c, [1, 0], [_in_bag([first]), _in_bag(set_b)])
		# C04 묶음 배송: 가방에 든 품목만 두 배
		_fresh({"C04": 1})
		_bag(a)
		_check("AUG-C04-%s" % c, [2.0, 1.0], [EconomyManager.v22_item_pick_mul(_spawn(a)), EconomyManager.v22_item_pick_mul(_spawn(b))])
		# C05 일괄 하역: 같은 물건만 최대 4개 더
		_fresh({"C05": 1})
		set_a = []
		for i in 6:
			set_a.append(_bag(a))
		set_b = [_bag(b)]
		_store(set_a[0])
		_check("AUG-C05-%s" % c, [5, 1, 1], [shelf.state.total_items(), _in_bag(set_a), _in_bag(set_b)])
		# C06 직송 계약: 만차일 때 선반에 있는 품목만
		_fresh({"C06": 1})
		_on_shelf(a)
		ItemManager.bag_size = 2
		room.player.position = Vector2(260, 300)
		_bag(a)
		_bag(a)
		var pa := _spawn(a)
		var pb := _spawn(b)
		room._click_pick(pb)
		room._click_pick(pa)
		_check("AUG-C06-%s" % c, [ItemInstance.State.STORED, ItemInstance.State.INCOMING], [pa.state, pb.state])
		# O01 · O04 · O05 · O06 진열 거리
		_fresh({"O01": 1})
		_on_shelf(a)
		_check("AUG-O01-%s" % c, [1.5, 1.0], [room._shelf_mul(shelf, "store", a), room._shelf_mul(shelf, "store", b)])
		_fresh({"O04": 1, "O05": 1, "O06": 1})
		var old_limit := shelf.state.slot_limit
		shelf.state.slot_limit = 6
		_on_shelf(a)
		_on_shelf(a)
		_check("AUG-O04-%s" % c, [2.0, 1.0], [room._shelf_mul(shelf, "store", a), room._shelf_mul(shelf, "store", b)])
		_check("AUG-O05-%s" % c, 2.0, room._shelf_mul(shelf, "take", ""))
		_on_shelf(a)
		_check("AUG-O06-3-%s" % c, false, EconomyManager.v22_o06_ok(shelf.state, a))
		_on_shelf(a)
		_check("AUG-O06-%s" % c, [true, false], [EconomyManager.v22_o06_ok(shelf.state, a), EconomyManager.v22_o06_ok(shelf.state, b)])
		_on_shelf(b)
		_check("AUG-O05-O06-OFF-%s" % c, [1.0, false], [room._shelf_mul(shelf, "take", ""), EconomyManager.v22_o06_ok(shelf.state, a)])
		shelf.state.slot_limit = old_limit
		# O07 연결된 선반
		_fresh({"O07": 1})
		_on_shelf(a, 0, room.shelves[1])
		_check("AUG-O07-%s" % c, [true, false], [not room._v22_o07_alt(_bag(a), shelf).is_empty(), not room._v22_o07_alt(_bag(b), shelf).is_empty()])
		# A06 마법 도서관: 5초 동안 클릭한 물건 1개씩 (같은 종류가 딸려 오지 않는다)
		_fresh({"A06": 1})
		EconomyManager.v22_timers["A06"] = EconomyManager.A06_SECONDS
		set_a = [_spawn(a, Vector2(140, 0)), _spawn(a, Vector2(140, 0))]
		set_b = [_spawn(b, Vector2(140, 0))]
		room._click_pick(set_a[0])
		_check("AUG-A06-%s" % c, [1, 0, true], [_in_bag(set_a), _in_bag(set_b), EconomyManager.v22_a06_frac() > 0.0])
		# A07 아공간 공명: 5번째 마법에서 바닥 물건을 같은 품목이 든 선반으로만
		_fresh({"A07": 1})
		_on_shelf(a)
		set_a = [_spawn(a, Vector2(140, 0)), _spawn(a, Vector2(140, 0))]
		set_b = [_spawn(b, Vector2(140, 0))]
		_cast_magic(4)
		var early := shelf.state.total_items()
		_cast_magic(1)
		_check("AUG-A07-%s" % c, [1, 3, ItemInstance.State.INCOMING], [early, shelf.state.total_items(), set_b[0].state])
		# A05 마법진 각인: 8번째 신규 보관에서 그 선반에 있는 품목만 (거리 제한 없음)
		_fresh({"A05": 1})
		set_a = [_spawn(a, Vector2(140, 0)), _spawn(a, Vector2(140, 0))]
		set_b = [_spawn(b, Vector2(140, 0))]
		EconomyManager.v22_a05_progress = 6
		_store(_bag(a))
		early = shelf.state.total_items()
		_store(_bag(a))
		_check("AUG-A05-%s" % c, [1, 4, ItemInstance.State.INCOMING], [early, shelf.state.total_items(), set_b[0].state])
		# D04 정시 배송 · C07 하역장: 같은 품목이 이미 있는 선반에만
		_fresh({"D04": 1})
		_on_shelf(a, 0, room.shelves[1])
		set_a = [_bag(a), _bag(a)]
		set_b = [_bag(b)]
		room.v22_sort_bag()
		_check("AUG-D04-%s" % c, [3, 1], [room.shelves[1].state.total_items(), _in_bag(set_b)])
		_fresh({"C07": 1})
		_on_shelf(a, 0, room.shelves[1])
		ItemManager.bag_size = 4
		set_a = [_bag(a), _bag(a), _bag(a)]
		set_b = [_bag(b)]
		_store(set_a[0])
		_check("AUG-C07-%s" % c, [1, 3, 1], [shelf.state.total_items(), room.shelves[1].state.total_items(), _in_bag(set_b)])
		# 스킬: 같은 아이템 찾기
		_fresh()
		_bag(a)
		_spawn(a)
		_spawn(b)
		room.find_same()
		_check("SKL-find_same-%s" % c, [1, a], [room._find_views.size(), room._find_views[0].item.data.item_id if not room._find_views.is_empty() else ""])
		room._clear_find_highlight()
		# 스킬: 자동 정리 (같은 종류 없음 → 같은 분류 칸). 다른 분류 칸 (0) 은 건너뛴다
		_fresh()
		var other: String = PAIRS["음식" if c != "음식" else "무기"][0]
		_on_shelf(other, 0)
		_on_shelf(a, 1)
		var sorted_item := _bag(b)
		room.auto_sort()
		_check("SKL-auto_sort-%s" % c, [ItemInstance.State.STORED, 1], [sorted_item.state, sorted_item.slot_index])
	_teardown()


## 요청 물건 효과: 요청 대상 분류에서 켜지고, 잡템 · 다른 분류로는 켜지지 않는다
func test_request_effects_in_every_requestable_category() -> void:
	_setup()
	for c: String in REQUEST_CATS + ["물약"]:
		var a: String = PAIRS[c][0]
		var b: String = PAIRS[c][1] if c != "물약" else "potion_hp"
		var kind := "cat:" + c if c != "물약" else a
		for id in [b] + JUNK:
			var hit: bool = id == b
			var tag := "%s-%s" % [c, "대상" if hit else _data(id).category]
			_fresh({"D02": 1})
			_bag(id)
			_quest(kind)
			_check("AUG-D02-%s" % tag, [ItemInstance.State.SOLD if hit else ItemInstance.State.CARRIED, not hit], [ItemManager.items.values()[-1].state, DungeonManager.quests.is_active()])
			_fresh({"D07": 1})
			EconomyManager.v22_d07_streak = 2
			var on_shelf := _on_shelf(id)
			_quest(kind)
			_check("AUG-D07-%s" % tag, [ItemInstance.State.SOLD if hit else ItemInstance.State.STORED, not hit], [on_shelf.state, DungeonManager.quests.is_active()])
			_fresh({"D05": 1, "R03": 1})
			var held := _bag(id)
			_check("AUG-D05-IDLE-%s" % tag, false, EconomyManager.v22_d05_active())
			_quest(kind)
			var q: Quest = DungeonManager.quests.quest
			_check("AUG-D05-%s" % tag, [hit, 0.45 if hit else 0.0], [EconomyManager.v22_d05_active(), EconomyManager.v22_move_bonus()])
			q.remaining = q.time_limit * 0.25 + 0.1
			var before := EconomyManager.v22_r03_mul(held)
			q.remaining = q.time_limit * 0.25
			_check("AUG-R03-%s" % tag, [1.0, 2.0 if hit else 1.0], [before, EconomyManager.v22_r03_mul(held)])
			_fresh({"D06": 1})
			DungeonManager.start_dungeon(2)
			DungeonManager.flow.battle_index = 1
			var stored := _on_shelf(id)
			_quest(kind)
			room.player.position = shelf.bounds().get_center() + Vector2(0, 60)
			room._inventory_drop("bag", {"from": "shelf:0", "ids": [stored.instance_id]})
			_check("AUG-D06-%s" % tag, ItemInstance.State.SOLD if hit else ItemInstance.State.CARRIED, stored.state)
			_fresh()
			MetaService.levels = {"quest_mark": 1}
			_spawn(id)
			_spawn(id)
			_quest(kind)
			ui._mark_quest_items()
			_check("SKL-quest_mark-%s" % tag, 1 if hit else 0, room.views.values().filter(func(v: ItemView) -> bool: return v.quest_outline).size())
			MetaService.levels = {}
			_fresh()
			held = _bag(id)
			_quest(kind)
			room.auto_sort()
			_check("SKL-auto_sort-KEEP-%s" % tag, ItemInstance.State.CARRIED if hit else ItemInstance.State.STORED, held.state)
	_teardown()


## 분류를 가리지 않는 추가 줍기 · 추가 적재: 8개 분류가 섞여도 정해진 개수만, 주문서는 제외
func test_category_neutral_extras_take_mixed_items_but_never_scrolls() -> void:
	_setup()
	var arm := {
		"O02": [2, func() -> void: EconomyManager.v22_o02_charge = true],
		"A02": [3, func() -> void: EconomyManager.v22_a02_charge = true],
		"D03": [8, func() -> void: EconomyManager.v22_d03_ready = true],
		"M04": [2, func() -> void: EconomyManager.v22_walk_sec = 0.5],
		"M06": [5, func() -> void: EconomyManager.v22_record_path(room.player.position, 0.1)],
		"R02": [3, func() -> void: pass],
	}
	for id: String in arm:
		_fresh({id: 1})
		var first := _spawn("traveler_bread")
		var scroll := _spawn("scroll")
		first.incident_id = 1
		for c: String in PAIRS:
			_spawn(PAIRS[c][1]).incident_id = 1
		(arm[id][1] as Callable).call()
		room._click_pick(first)
		_check("AUG-%s-MIX" % id, [1 + arm[id][0], ItemInstance.State.INCOMING, 1], [ItemManager.carried_ids.size(), scroll.state, EconomyManager.v22_counts["pick"]])
	# C07: 다른 두 선반에 있는 품목을 나눠 넣는다 (직접 보관은 1회로만 센다)
	_fresh({"C07": 1})
	var kinds: Array = PAIRS.values().map(func(p: Array) -> String: return p[0])
	ItemManager.bag_size = 7
	var held: Array = []
	for i in 7:
		held.append(_bag(kinds[i]))
		if i > 0:
			_on_shelf(kinds[i], (i - 1) % 3, room.shelves[1 + (i - 1) / 3])
	_store(held[0])
	_check("AUG-C07-MIX", [0, 1, 6, 6, 1], [ItemManager.carried_ids.size(), shelf.state.total_items(), room.shelves[1].state.total_items(), room.shelves[2].state.total_items(), EconomyManager.v22_counts["store"]])
	# R04: 떨어진 물건 가운데 가까운 5개만 보자기로
	_fresh({"R04": 1})
	var fallen: Array = kinds.map(func(id: String) -> Array: return [_spawn(id), Vector2.ZERO])
	room.v22_r04_rescue(fallen)
	_check("AUG-R04-MIX", [5, 0], [ItemManager.carried_ids.size(), EconomyManager.v22_counts["pick"]])
	# A05 · A07: 선반에 있는 품목 3종만, 주문서 제외
	for id: String in ["A05", "A07"]:
		_fresh({id: 1})
		_on_shelf("traveler_bread", 1)
		_on_shelf("copper_ore", 2)
		if id == "A07":
			_on_shelf("herb", 0)
		var scroll := _spawn("scroll")
		for k: String in kinds:
			_spawn(k, Vector2(140, 0))
		if id == "A05":
			EconomyManager.v22_a05_progress = 7
			_store(_bag("herb"))
		else:
			_cast_magic(5)
		_check("AUG-%s-MIX" % id, [6, ItemInstance.State.INCOMING], [shelf.state.total_items(), scroll.state])
	_teardown()


## 자동 줍기 · 임시 보관 · 판매 자동화: 새 분류를 모두 다룬다
func test_auto_skills_cover_every_category() -> void:
	_setup()
	for c: String in PAIRS:
		_fresh()
		MetaService.levels = {"auto_pick": 3, "temp_store": 1, "sell_auto": 3}
		var scroll := _spawn("scroll")
		var it := _spawn(PAIRS[c][0])
		var picked := room.auto_pick()
		_check("SKL-auto_pick-%s" % c, [1, ItemInstance.State.CARRIED, ItemInstance.State.INCOMING], [picked, it.state, scroll.state])
		_fresh()
		it = _spawn(PAIRS[c][0])
		var kept := DungeonManager.try_temp_store()
		_check("SKL-temp_store-%s" % c, [true, ItemInstance.State.TEMP], [kept, it.state])
		DungeonManager._return_temp()
		_check("SKL-temp_store-BACK-%s" % c, ItemInstance.State.INCOMING, it.state)
		# 판매 자동화: 보관 최소 수 (던전 4 뒤 설정) 를 남기고 나머지를 판다
		_fresh()
		DungeonManager.start_dungeon(4)
		var id: String = PAIRS[c][1]
		var keep := int(VillageRules.reserve_for(VillageRules.load_config(4), ItemInstance.new(0, _data(id), 0)))
		for i in keep + 2:
			_spawn(id)
		ui._open_village()
		_check("SKL-sell_auto-%s" % c, [2, keep], [ui.village.sold, ItemManager.items.values().filter(func(x: ItemInstance) -> bool: return x.state != ItemInstance.State.SOLD).size()])
		ui._village_active = false
		ui.village = null
	MetaService.levels = {}
	_teardown()


## 동시 적용: 한 번 줍기 · 적재에 여러 효과가 겹쳐도 정해진 합만큼, 직접 행동은 1회로만 센다
func test_stacked_effects_neither_repeat_nor_drop() -> void:
	_setup()
	for c: String in PAIRS:
		_fresh({"C01": 1, "O02": 1, "A02": 1, "M04": 1})
		EconomyManager.v22_o02_charge = true
		EconomyManager.v22_a02_charge = true
		EconomyManager.v22_walk_sec = 0.5
		var first := _spawn(PAIRS[c][0])
		for i in 14:
			_spawn(PAIRS[c][0])
		room._click_pick(first)
		# 직접 1 + O02 2 + A02 3 + C01 1 + M04 2
		_check("MIX-PICK-%s" % c, [9, 1, false, false], [ItemManager.carried_ids.size(), EconomyManager.v22_counts["pick"], EconomyManager.v22_o02_charge, EconomyManager.v22_a02_charge])
		_fresh({"C05": 1, "A05": 1, "C07": 1})
		ItemManager.bag_size = CarryRules.MAX_BAG
		_on_shelf(PAIRS[c][0], 0, room.shelves[1])
		for i in 3:
			_spawn(PAIRS[c][0], Vector2(140, 0))
		EconomyManager.v22_a05_progress = 7
		var held: Array = []
		for i in CarryRules.MAX_BAG:
			held.append(_bag(PAIRS[c][0]))
		_store(held[0])
		# 이 선반: 직접 1 + C05 4 + A05 바닥 3. C07: 다른 선반에 최대 8개
		_check("MIX-STORE-%s" % c, [8, 9, 2, 1, 0], [shelf.state.total_items(), room.shelves[1].state.total_items(), ItemManager.carried_ids.size(), EconomyManager.v22_counts["store"], EconomyManager.v22_a05_progress])
	# O01 + O04 + C03 은 더하지 않고 큰 값만 (기존 정책)
	_fresh({"O01": 1, "O04": 1, "C03": 1})
	_on_shelf("copper_ring")
	_on_shelf("copper_ring")
	_bag("copper_ring")
	_check("MIX-RANGE", 3.5, room._shelf_mul(shelf, "store", "copper_ring"))  # DEC-03 합연산: 1 + O01 0.5 + O04 1 + C03 1
	# D05 (45%) + D01 (35%): 합산, 상한 없음 (DEC-05)
	_fresh({"D01": 1, "D05": 1})
	_bag("ruby_ring")
	_quest("cat:장신구")
	_check("MIX-D01-D05", 0.8, EconomyManager.v22_move_bonus())
	_teardown()


## ---- R02: 요청 보호 (DungeonManager.is_protected) · 마을 보관 수량 ----

## 이 아이템을 포탈에 넣으면 실제로 세는 요청 줄이 있는가 (전달 판정 그대로)
func _deliverable(it: ItemInstance) -> bool:
	var space := DeliverySpace.new()
	space.items.append(it)
	var c := space.counts()
	return DungeonManager.quests.quest.lines.any(func(l: Dictionary) -> bool: return int(c.get(l["item_kind"], 0)) > 0)


func _protected_ids(ids: Array) -> Array:
	return ids.filter(func(id: String) -> bool: return DungeonManager.is_protected(ItemInstance.new(0, _data(id), 0)))


func _all_on(items: Array, state: ItemInstance.State) -> bool:
	return items.all(func(i: ItemInstance) -> bool: return i.state == state)


## 요청 분류별 [줄 종류, 보호될 물건들, 보호되지 않는 물건들]. 회복약은 아이템 id 단위라 다른 단계는 보호하지 않는다
func _protect_cases() -> Dictionary:
	var out := {}
	for c: String in REQUEST_CATS:
		out[c] = ["cat:" + c, PAIRS[c], ["herb"]]
	out["물약"] = ["potion_hp_m", ["potion_hp_m"], ["potion_hp", "herb"]]
	return out


## 보호 판정 = 전달 판정 (46종 전부, 자연 발생 요청 포함), 요청이 끝나면 풀린다
func test_protection_equals_what_the_request_accepts() -> void:
	_setup()
	var cases := _protect_cases()
	for c: String in cases:
		for ending in ["성공", "시간 초과", "던전 종료", "판 초기화"]:
			_fresh()
			var target := _bag(cases[c][1][0])
			_quest(cases[c][0])
			var wrong := []
			for id: String in room.ITEM_IDS:
				var it := ItemInstance.new(0, _data(id), 0)
				if DungeonManager.is_protected(it) != _deliverable(it):
					wrong.append(id)
			match ending:
				"성공":
					DungeonManager.put_in_delivery(target)
				"시간 초과":
					DungeonManager.quests.tick(999.0)
				"던전 종료":
					DungeonManager.quests.fail_active()
				"판 초기화":
					DungeonManager.reset_run()
			_check("PROT-MATCH-%s-%s" % [c, ending], [[], []], [wrong, _protected_ids(room.ITEM_IDS)])
	for no in range(1, 11):
		_natural_request(no, no * 7000)
		var bad := ItemManager.items.values().filter(func(it: ItemInstance) -> bool: return DungeonManager.is_protected(it) != _deliverable(it))
		_check("PROT-NATURAL-D%02d" % no, [true, 0], [DungeonManager.quests.is_active(), bad.size()])
	# 여러 줄 요청: 줄마다 보호. 대기 중인 요청은 시작한 뒤부터 보호
	_fresh()
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}, {"item_kind": "cat:무기", "required": 2}, {"item_kind": "cat:음식", "required": 1}], "time_limit": 20.0, "sp": 3})
	_check("PROT-LINES", ["potion_hp", "iron_sword", "camp_stew"], _protected_ids(["potion_hp", "potion_hp_m", "iron_sword", "iron_helmet", "ruby_ring", "camp_stew", "herb", "scroll"]))
	_fresh()
	_quest("cat:무기")
	_quest("cat:음식")
	var before := _protected_ids(["iron_sword", "camp_stew"])
	DungeonManager.quests.tick(999.0)
	DungeonManager.quests.activate_pending([], DungeonManager.rng)
	_check("PROT-QUEUE", [["iron_sword"], ["camp_stew"]], [before, _protected_ids(["iron_sword", "camp_stew"])])
	_teardown()


## 자동 줍기 · 임시 보관 · 판매 자동화: 요청 물건은 남기고, 나머지는 그대로 처리하고, 요청이 끝나면 다시 다룬다
func test_auto_skills_leave_requested_items_alone() -> void:
	_setup()
	var cases := _protect_cases()
	for c: String in cases:
		for skill in ["auto_pick", "temp_store"]:
			_fresh()
			MetaService.levels = {"auto_pick": 3, "temp_store": 1}
			var kept: Array = cases[c][1].map(func(id: String) -> ItemInstance: return _spawn(id))
			var free: Array = cases[c][2].map(func(id: String) -> ItemInstance: return _spawn(id))
			var run := func() -> void:
				if skill == "auto_pick":
					room.auto_pick()
				else:
					DungeonManager.temp_cd = 0.0
					DungeonManager.try_temp_store()
			var done := ItemInstance.State.CARRIED if skill == "auto_pick" else ItemInstance.State.TEMP
			_quest(cases[c][0])
			run.call()
			_check("SKL-%s-PROT-%s" % [skill, c], [true, true], [_all_on(kept, ItemInstance.State.INCOMING), _all_on(free, done)])
			DungeonManager.quests.fail_active()
			DungeonManager._return_temp()
			run.call()
			_check("SKL-%s-END-%s" % [skill, c], true, _all_on(kept, done))
		_fresh()
		DungeonManager.start_dungeon(4)
		MetaService.levels = {"sell_auto": 3}
		var reserve := int(VillageRules.reserve_for(VillageRules.load_config(4), ItemInstance.new(0, _data(cases[c][1][0]), 0)))
		var req: Array = []
		for i in reserve + 2:
			req.append(_spawn(cases[c][1][i % cases[c][1].size()]))
		var junk := [_spawn("herb"), _spawn("cactus")]
		_quest(cases[c][0])
		ui._open_village()
		_check("SKL-sell_auto-PROT-%s" % c, [true, true, 2], [_all_on(req, ItemInstance.State.INCOMING), _all_on(junk, ItemInstance.State.SOLD), ui.village.sold])
		DungeonManager.quests.fail_active()
		ui.village = null
		ui._open_village()
		_check("SKL-sell_auto-END-%s" % c, [2, reserve], [ui.village.sold, req.filter(func(i: ItemInstance) -> bool: return i.state != ItemInstance.State.SOLD).size()])
		ui._village_active = false
		ui.village = null
	MetaService.levels = {}
	_teardown()


## 추가 줍기 증강 6종 (O02 · A02 · D03 · M04 · M06 · R02): 요청 물건은 건너뛰고 충전을 아끼며, 요청이 끝나면 줍고 한 번만 소모한다
func test_extra_pick_augments_leave_requested_items_alone() -> void:
	_setup()
	var E := EconomyManager
	var arm := {
		"O02": [func() -> void: E.v22_o02_charge = true, func() -> bool: return E.v22_o02_charge],
		"A02": [func() -> void: E.v22_a02_charge = true, func() -> bool: return E.v22_a02_charge],
		"D03": [func() -> void: E.v22_d03_ready = true, func() -> bool: return E.v22_d03_ready],
		"M04": [func() -> void: E.v22_walk_sec = 0.5, Callable()],
		"M06": [func() -> void: E.v22_record_path(room.player.position, 0.1), Callable()],
		"R02": [func() -> void: pass, Callable()],
	}
	var cases := _protect_cases()
	for id: String in arm:
		var charged: Callable = arm[id][1]
		for c: String in cases:
			var tagged := func(kind: String) -> ItemInstance:
				var it := _spawn(kind)
				it.incident_id = 1
				return it
			# 요청 물건 + 다른 물건: 다른 물건만 더 줍는다
			_fresh({id: 1})
			_quest(cases[c][0])
			(arm[id][0] as Callable).call()
			var kept: Array = cases[c][1].map(tagged)
			var free: ItemInstance = tagged.call("cactus")
			room._click_pick(tagged.call("herb"))
			_check("AUG-%s-PROT-%s" % [id, c], [true, ItemInstance.State.CARRIED, 1, false], [_all_on(kept, ItemInstance.State.INCOMING), free.state, E.v22_counts["pick"], charged.is_valid() and charged.call()])
			# 요청 물건만 있으면 더 줍지 않고 충전이 남는다 → 요청이 끝난 다음 줍기에서 쓴다
			_fresh({id: 1})
			_quest(cases[c][0])
			(arm[id][0] as Callable).call()
			kept = cases[c][1].map(tagged)
			room._click_pick(tagged.call("herb"))
			var only := [ItemManager.carried_ids.size(), not charged.is_valid() or charged.call()]
			DungeonManager.quests.fail_active()
			room._click_pick(tagged.call("herb"))
			_check("AUG-%s-END-%s" % [id, c], [[1, true], true, false], [only, _all_on(kept, ItemInstance.State.CARRIED), charged.is_valid() and charged.call()])
			if charged.is_valid():  # 충전을 쓴 뒤에는 한 개씩만
				var n := ItemManager.carried_ids.size()
				tagged.call("cactus")
				room._click_pick(tagged.call("herb"))
				_check("AUG-%s-ONCE-%s" % [id, c], 1, ItemManager.carried_ids.size() - n)
	_teardown()


## A05 · A07 (자동 보관) · R04 (낙하 회수) 는 요청 물건을 건드리지 않고, A06 (원격 줍기) 은 직접 고른 것이라 요청 물건도 줍는다 (최신 사양)
func test_shelf_and_remote_augments_follow_their_own_protection_rule() -> void:
	_setup()
	var E := EconomyManager
	var cases := _protect_cases()
	var far := Vector2(-150, 0)
	for c: String in cases:
		var want: Array = cases[c][1]
		for id: String in ["A05", "A07"]:
			_fresh({id: 1})
			for i in want.size():
				_on_shelf(want[i], i + 1)
			_quest(cases[c][0])
			var asked: Array = want.map(func(k: String) -> ItemInstance: return _spawn(k, far))
			var free := _spawn("herb", far)
			_on_shelf("herb", 0)
			var fire := func() -> void:
				if id == "A05":
					E.v22_a05_progress = 7
					_store(_bag("herb"))
				else:
					_cast_magic(5)
			fire.call()
			_check("AUG-%s-PROT-%s" % [id, c], [true, ItemInstance.State.STORED], [_all_on(asked, ItemInstance.State.INCOMING), free.state])
			DungeonManager.quests.fail_active()
			fire.call()
			_check("AUG-%s-END-%s" % [id, c], true, _all_on(asked, ItemInstance.State.STORED))
		_fresh({"A06": 1})
		E.v22_timers["A06"] = E.A06_SECONDS
		_quest(cases[c][0])
		var picked := [_spawn(want[0], far), _spawn("herb", far)]
		for it: ItemInstance in picked:
			room._click_pick(it)
		_check("AUG-A06-ASKED-%s" % c, true, _all_on(picked, ItemInstance.State.CARRIED))
		_fresh({"R04": 1})
		_quest(cases[c][0])
		var down: Array = (want + ["herb"]).map(func(k: String) -> Array: return [_spawn(k), Vector2.ZERO])
		room.v22_r04_rescue(down)
		_check("AUG-R04-PROT-%s" % c, [1, ItemInstance.State.CARRIED], [ItemManager.carried_ids.size(), down[-1][0].state])
		# 영구 스킬과 추가 줍기 증강을 함께: 요청 물건은 아무도 건드리지 않고, 나머지는 정해진 합만큼
		_fresh({"O02": 1, "A02": 1, "M04": 1})
		MetaService.levels = {"auto_pick": 1, "temp_store": 1}
		_quest(cases[c][0])
		E.v22_o02_charge = true
		E.v22_a02_charge = true
		E.v22_walk_sec = 0.5
		var kept: Array = want.map(func(id: String) -> ItemInstance: return _spawn(id))
		for i in 20:
			_spawn("herb")
		var auto := room.auto_pick()
		room._click_pick(_spawn("cactus"))
		DungeonManager.try_temp_store()
		_check("MIX-PROT-%s" % c, [true, mini(auto + 8, CarryRules.MAX_BAG), 5, 1], [_all_on(kept, ItemInstance.State.INCOMING), ItemManager.carried_ids.size(), DungeonManager.temp_ids.size(), E.v22_counts["pick"]])
		MetaService.levels = {}
	_teardown()


## 마을 보관 수량 (DEC-14): 음식 1개, 장신구 1개 (던전 4부터), 나머지 분류는 그대로. 실제 판매 흐름 · SP 정산
func test_village_keeps_one_food_and_one_accessory_from_dungeon_4() -> void:
	_setup()
	var want := [[2, 1, 1, 0], [2, 2, 2, 0], [3, 2, 2, 0], [3, 3, 2, 0], [4, 3, 3, 0], [4, 4, 3, 1], [5, 4, 4, 1], [5, 5, 4, 1], [6, 5, 5, 2], [6, 5, 5, 2]]
	for no in range(1, 11):
		var cfg := VillageRules.load_config(no)
		var got := ["물약", "무기", "방어구", "주문서", "음식", "장신구"].map(func(c: String) -> int: return int(cfg["sell_reserve_by_category"].get(c, 0)))
		var junk := JUNK.map(func(id: String) -> int: return VillageRules.reserve_for(cfg, ItemInstance.new(0, _data(id), 0)))
		_check("SELL-TABLE-D%02d" % no, [want[no - 1] + [1, 1 if no >= 4 else 0], [0, 0, 0]], [got, junk])
	for no in [3, 4]:
		for c in ["음식", "장신구"]:
			var reserve := 1 if c == "음식" or no >= 4 else 0
			for n in [0, 1, 2, 3, 6]:
				for auto in [false, true]:
					_fresh()
					DungeonManager.start_dungeon(no)
					MetaService.levels = {"sell_auto": 3} if auto else {}
					var items: Array = []
					for i in n:  # 같은 분류의 다른 종류를 섞는다
						items.append(_spawn(PAIRS[c][i % 2]))
					var sp := EconomyManager.run_sp
					ui._open_village()
					if not auto:
						for it: ItemInstance in items:
							if ui.village.state == VillageFlow.State.SELL:
								DungeonManager.put_in_delivery(it)
								ui.village.on_output_changed()
					var sold := maxi(0, n - reserve)
					_check("SELL-D%02d-%s-%d개-%s" % [no, c, n, "자동" if auto else "직접"], [sold, n - sold, sold / 5, VillageFlow.State.DONE],
						[ui.village.sold, items.filter(func(i: ItemInstance) -> bool: return i.state != ItemInstance.State.SOLD).size(), EconomyManager.run_sp - sp, ui.village.state])
					ui._village_active = false
					ui.village = null
	MetaService.levels = {}
	_teardown()


## 지금 아이템 46종을 저장하고 그대로 불러온다 (종류 · 개수 · 선반 자리)
func test_current_items_survive_save_and_load() -> void:
	_setup()
	var want := {}
	for id: String in room.ITEM_IDS:
		want[_spawn(id).instance_id] = id
	var ring := _on_shelf("copper_ring", 1)
	want[ring.instance_id] = "copper_ring"
	SaveData.restore(SaveData.capture(room.shelves.map(func(s: StorageFacility) -> FacilityState: return s.state), "dungeon_clear", true, 1))
	var got := {}
	for id in ItemManager.items:
		got[id] = String(ItemManager.items[id].data.item_id)
	_check("SAVE-46", [47, true, 1], [got.size(), got == want, ItemManager.items[ring.instance_id].slot_index])
	_teardown()
