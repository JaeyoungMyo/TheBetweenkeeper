# UI-FEEDBACK-02-R01: 바닥 물건 한계 경고 · 보관 거절 사유를 상단 문구 대신 뚱냥이 대사로
extends TestBase

var tree: SceneTree


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


## 선반 0 바로 앞에 서서 선반 창을 연다
func _open_shelf(room) -> void:
	var b: Rect2 = room.shelves[0].bounds()
	room.player.position = Vector2(b.get_center().x, b.end.y + 20)
	await _frames(3)
	room.open_inventory()
	await _frames(1)


func _carry(room) -> ItemInstance:
	var it: ItemInstance = room.add_item(load("res://data/items/potion_hp.tres"), room.player.position)
	ItemManager.try_pick_up(it, it.world_position)
	return it


func _fill_slot(room, k: int) -> void:
	var state: FacilityState = room.shelves[0].state
	while state.slot_items[k].size() < state.slot_limit:
		var it := _carry(room)
		ItemManager.place_carried(it.instance_id, state, k)


func test_floor_overflow_warning_is_a_keeper_line() -> void:
	var dm = tree.root.get_node("DungeonManager")
	var room := _room()
	await _frames(2)
	var ui = room.find_child("DungeonUi", true, false)
	var was_v22: bool = EconomyManager.v22_mode
	EconomyManager.v22_mode = true
	EconomyManager.augments = {"R06": 1}
	dm.no_failures = false
	while dm.floor_count() <= dm.floor_limit():
		ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0).state = ItemInstance.State.INCOMING
	dm._process(0.1)
	expect(EconomyManager.v22_r06_active, "precondition: last chance started (기존 발생 조건)")
	expect(room.keeper.current_text == "이러다 아공간이 터지겠다냥!", "approved line (%s)" % room.keeper.current_text)
	expect(ui._banner == null, "no top-center banner")
	expect(room.message.text == "", "no top-center message row")
	expect(ui._r06_panel.visible and ui._r06_flash != null, "remaining-time panel shown and emphasized")
	# 상태가 이어지는 동안 다시 말하지 않는다
	room.keeper._process(1.0)
	dm._process(0.1)
	expect(is_equal_approx(room.keeper._age, 1.0), "no restart while the state lasts (%s)" % room.keeper._age)
	# 일반 대사 · 보관 거절 · 창 열기가 경고를 지우지 않는다
	room.keeper_say("empty_hand")
	room._on_inventory_reason("칸이 가득 찼어요")
	room.open_inventory()
	await _frames(1)
	expect(room.keeper.is_showing() and room.keeper.current_text == "이러다 아공간이 터지겠다냥!", "warning is kept (%s)" % room.keeper.current_text)
	room.keeper._process(KeeperBubble.LIFE_SEC + 2.0)
	expect(not room.keeper.is_showing(), "warning ends after its lifetime")
	room._on_inventory_reason("칸이 가득 찼어요")
	expect(room.keeper.current_text == "더 들어갈 자리가 없다냥!", "rejection line shows afterwards")
	EconomyManager.v22_r06_active = false
	dm.no_failures = true
	EconomyManager.v22_mode = was_v22
	EconomyManager.v22_r06_used = false
	EconomyManager.augments = {}
	room.free()


func test_blocked_drop_on_full_slot_speaks_over_the_window() -> void:
	var room := _room()
	await _frames(2)
	_fill_slot(room, 0)
	var extra := _carry(room)
	await _open_shelf(room)
	expect(room.inventory.mode == InventoryMode.Mode.SHELF, "precondition: shelf window")
	var data := {"kind": "items", "from": "bag", "ids": [extra.instance_id]}
	expect(not room.inventory.can_drop("shelf:0", data), "precondition: full slot refuses (기존 판정)")
	room.inventory.report_blocked("shelf:0", data)
	expect(room.keeper.current_text == "더 들어갈 자리가 없다냥!", "full slot line (%s)" % room.keeper.current_text)
	expect(room.keeper.get_parent().layer > room.inventory.get_parent().layer, "bubble is above the window")
	room.keeper._process(1.0)
	room.inventory.report_blocked("shelf:0", data)
	expect(is_equal_approx(room.keeper._age, 1.0), "same reason does not restart the bubble")
	expect(extra.instance_id in ItemManager.carried_ids, "item stays in the bag")
	expect(room.message.text == "", "no top-center message row")
	room.free()


func test_each_drop_reason_has_its_own_line() -> void:
	var room := _room()
	await _frames(2)
	await _open_shelf(room)
	var expected := {"칸이 가득 찼어요": "더 들어갈 자리가 없다냥!", "보자기가 가득 찼어요": "보자기가 꽉 찼다냥!", "내려놓지 못한 아이템이 있어요": "바닥에 못 내려놨다냥!", "전달구역이 닫혀 있어요": "전달구역이 닫혀 있다냥!"}
	for reason: String in expected:
		room._on_inventory_reason(reason)
		expect(room.keeper.current_text == expected[reason], "%s -> %s" % [reason, room.keeper.current_text])
	expect(room.message.text == "", "no top-center message row")
	# 선반 → 보자기: 보자기가 가득 차면 막힌다
	_fill_slot(room, 1)
	while ItemManager.has_room():
		_carry(room)
	room.keeper.clear()
	room.inventory.report_blocked("bag", {"kind": "items", "from": "shelf:1", "ids": [room.shelves[0].state.slot_items[1][0]]})
	expect(room.keeper.current_text == "보자기가 꽉 찼다냥!", "full bag line (%s)" % room.keeper.current_text)
	room.free()
