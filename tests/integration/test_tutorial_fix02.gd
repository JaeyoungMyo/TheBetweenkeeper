# 튜토리얼 FIX-02 (후속 수정, 2026-12-21): P01 남은 아이템 정리 완료 조건 · P02 다중 이동 필수 교육 · P04 대상 강조는 실제로 보이는 칸 위치에만.
# 창 상태 · 칸 위치는 실제 UI 노드로 확인한다 (모의 좌표 아님).
extends TestBase

var tree: SceneTree


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


## P01 (R01): 남은 아이템 정리 단계는 나머지 물품을 모두 보자기에 넣어야 넘어간다. 선반 적재 · 바닥 방치 · 일부 적재는 불가
func test_p01_rest_gate_needs_every_remaining_item_in_the_bag() -> void:
	var room = _room()
	await tree.process_frame
	room._intake_first_item()
	room._enter_rest()
	var im = room.get_node("/root/ItemManager")
	var items: Array = room.tutorial_items
	expect(items.size() == 5, "five tutorial items exist")
	items[0].state = ItemInstance.State.STORED  # 첫 물품은 앞 단계에서 선반에 넣은 것 (나머지 단계 대상 아님)
	var rest: Array = items.slice(1)
	var gate: Callable = room._steps[6]["check"]
	for it in rest:
		it.state = ItemInstance.State.INCOMING
	expect(not gate.call(), "nothing in the bag: blocked")
	for it in rest:
		it.state = ItemInstance.State.STORED
	expect(not gate.call(), "all remaining stored on the shelf (not the bag): blocked")
	for i in rest.size():
		var it: ItemInstance = rest[i]
		it.state = ItemInstance.State.CARRIED
		if i < rest.size() - 1:
			im.carried_ids.append(it.instance_id)
	expect(not gate.call(), "three of four in the bag, one still out: blocked")
	im.carried_ids.append(rest[rest.size() - 1].instance_id)
	expect(gate.call(), "all four remaining in the bag: passes")
	im.carried_ids.clear()
	expect(room.TUT_GOAL_TEXTS[6] == "남은 아이템 모두 보자기에 넣기", "goal names the bag rule")
	room._exit_tree()
	room.free()


## P02: 다중 선택 묶음 이동은 선택 사항이 아니라 필수다. 건너뛰기(info 버튼) 없이 두 개 이상을 한 번에 옮겨야 넘어간다
func test_p02_multi_move_is_required_before_the_next_step() -> void:
	var room = _room()
	await tree.process_frame
	var step: Dictionary = room._steps[7]
	expect(not step.get("info", false), "multi-move step has no skip button (not info)")
	expect(step.has("check") and step.has("enter"), "multi-move step has a check and resets on entry")
	expect(String(step["text"]).find("선택 사항") == -1, "step text no longer calls it optional")
	room._multi_moves = 0
	expect(not step["check"].call(), "no multi move yet: blocked")
	room._multi_moves = 1
	expect(step["check"].call(), "one multi move: passes")
	room._exit_tree()
	room.free()


## P02: 실제 드롭 경로. 두 개를 고른 채 선반 → 보자기로 한 번에 옮기면 집계되고, 한 개만 옮기면 집계되지 않는다
func test_p02_real_drop_counts_only_multi_item_moves() -> void:
	var room = _room()
	await tree.process_frame
	room._store_new("potion_hp")
	room._store_new("traveler_bread")
	room._store_new("wooden_sword")
	var im = room.get_node("/root/ItemManager")
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].bounds().get_center()  # 선반 앞에 서야 옮길 수 있다 (실제 규칙)
	var stored: Array = []
	for id in im.items:
		if im.items[id].state == ItemInstance.State.STORED:
			stored.append(id)
	expect(stored.size() == 3, "three stored items on the shelf")
	room._multi_moves = 0
	var one: Dictionary = room._inventory_drop("bag", {"ids": [stored[0]], "from": "shelf:0", "kind": "items"})
	expect(int(one.get("moved", 0)) == 1, "single item moved to the bag")
	expect(room._multi_moves == 0, "single item move is not counted as multi")
	var multi: Dictionary = room._inventory_drop("bag", {"ids": [stored[1], stored[2]], "from": "shelf:0", "kind": "items"})
	expect(int(multi.get("moved", 0)) == 2, "two items moved in one drop")
	expect(room._multi_moves == 1, "one multi-item drop is counted once")
	expect(im.carried_ids.size() == 3, "all three items are in the bag")
	im.carried_ids.clear()
	room._exit_tree()
	room.free()


## P04: 선반 창이 닫혀 있으면 선반 안 대상은 좌표가 없다 (선반 상단 같은 엉뚱한 자리에 링을 두지 않는다)
func test_p04_closed_shelf_gives_no_ring_position() -> void:
	var room = _room()
	await tree.process_frame
	room._store_new("potion_hp")
	var loc: Dictionary = room.locate("potion_hp")
	expect(loc["where"] == "shelf", "stored potion is on the shelf")
	expect(loc["screen"] == Vector2.INF, "closed shelf: no screen position, no ring")
	room._show_target("potion_hp", true)
	expect(not room._target_ring.visible, "ring stays hidden while the shelf is closed")
	room._exit_tree()
	room.free()


## P04: 선반 창이 열려 있으면 선반 대상은 그 칸(실제 아이템 칸)의 화면 가운데에 놓인다
func test_p04_open_shelf_points_at_the_real_item_cell() -> void:
	var room = _room()
	await tree.process_frame
	room._store_new("potion_hp")
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].bounds().get_center()  # 선반 앞에 서 있어야 창이 열린 채 유지된다
	room.inventory.visible = true
	room._apply_inventory_mode(InventoryMode.Mode.SHELF)
	await tree.process_frame
	await tree.process_frame
	var loc: Dictionary = room.locate("potion_hp")
	expect(loc["where"] == "shelf", "potion located on the shelf")
	expect(loc["screen"] != Vector2.INF, "open shelf: real item cell has a screen position")
	var cell: ItemSlot = room.inventory.visible_cell_of(_potion_id(room), "shelf")
	expect(cell != null, "a visible shelf cell holds the potion")
	if cell != null:
		expect(loc["screen"].is_equal_approx(cell.get_global_rect().get_center()), "ring sits on the cell centre, not the shelf body")
	room._show_target("potion_hp", true)
	expect(room._target_ring.visible, "ring shown on the real item cell")
	room.inventory.visible = false
	room._hide_target()
	room._exit_tree()
	room.free()


## P04: 전달구역이 열려 있고 대상이 보자기에 있으면 보자기 안 아이템 칸에 놓는다. 전달구역이 닫혀 있으면 표시하지 않는다
func test_p04_carried_target_points_at_bag_cell_only_while_zone_is_open() -> void:
	var room = _room()
	await tree.process_frame
	room._store_new("potion_hp")
	var im = room.get_node("/root/ItemManager")
	var item: ItemInstance = _potion_item(room)
	im.take_out(item, room.shelves[0].state)
	room.refresh()
	room.inventory.visible = true
	room._apply_inventory_mode(InventoryMode.Mode.BAG)  # 보자기 창 (플레이어가 포탈 앞이 아니어도 열린 채 유지)
	room.inventory._set_zone_title(false)
	await tree.process_frame
	await tree.process_frame
	expect(room.locate("potion_hp")["screen"] == Vector2.INF, "zone closed: carried target has no ring")
	room.inventory._set_zone_title(true)
	await tree.process_frame
	await tree.process_frame
	var loc: Dictionary = room.locate("potion_hp")
	expect(loc["where"] == "carried", "carried potion located in the bag")
	expect(loc["screen"] != Vector2.INF, "zone open: ring on the bag item cell")
	var cell: ItemSlot = room.inventory.visible_cell_of(item.instance_id, "bag")
	expect(cell != null and loc["screen"].is_equal_approx(cell.get_global_rect().get_center()), "ring centred on the bag cell")
	room.inventory.visible = false
	room._hide_target()
	im.carried_ids.clear()
	room._exit_tree()
	room.free()


func _potion_id(room) -> int:
	var im = room.get_node("/root/ItemManager")
	for id in im.items:
		if im.items[id].data.item_id == "potion_hp":
			return id
	return -1


func _potion_item(room) -> ItemInstance:
	var im = room.get_node("/root/ItemManager")
	return im.items[_potion_id(room)]
