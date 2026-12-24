# BR-U1-04, 05, 06, 07, 12, 13 / FD-U1-4, 5, 6
extends TestBase


func test_pick_up_then_store_sets_stored() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	var item = mgr.create_item(_data(2), 1)
	expect(mgr.try_pick_up(item, Vector2.ZERO), "pick up at distance 0 must succeed")
	expect(item.state == ItemInstance.State.CARRIED, "picked item must be carried")
	var fs := FacilityState.new("shelf_basic", 3)
	var r: Dictionary = mgr.place_carried(item.instance_id, fs, 0)
	expect(r["ok"], "store into empty slot must succeed")
	expect(item.state == ItemInstance.State.STORED, "stored item must be STORED")
	expect(fs.total_items() == 1, "shelf should hold 1 item")
	mgr.free()


func test_default_capacity_is_two() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	var a = mgr.create_item(_data(1), 1)
	var b = mgr.create_item(_data(1), 1)
	var c = mgr.create_item(_data(1), 1)
	expect(mgr.try_pick_up(a, Vector2.ZERO), "first pick must succeed")
	expect(mgr.try_pick_up(b, Vector2.ZERO), "second pick succeeds (default capacity 2)")
	expect(not mgr.try_pick_up(c, Vector2.ZERO), "third pick fails (default capacity 2)")
	mgr.free()


func test_pickup_range_24() -> void:
	var item := _incoming(1, 3, Vector2(24, 0))
	expect(StorageService.can_pick_up(item, Vector2.ZERO, true), "distance 24 must be pickable")
	var far := _incoming(2, 3, Vector2(25, 0))
	expect(not StorageService.can_pick_up(far, Vector2.ZERO, true), "distance 25 must not be pickable")


func test_full_slot_item_stays_in_hand() -> void:
	# 칸마다 종류와 상관없이 6개까지 (INV-30). 7번째는 거부되고 손에 남는다
	var mgr = load("res://autoload/item_manager.gd").new()
	mgr.bag_size = 8
	var fs := FacilityState.new("shelf_basic", 3)
	for i in 6:
		var a = mgr.create_item(_data(i % 3), 1)
		mgr.try_pick_up(a, Vector2.ZERO)
		expect(mgr.place_carried(a.instance_id, fs, 0)["ok"], "item %d fits (6 per slot)" % (i + 1))
	var c = mgr.create_item(_data(1), 1)
	mgr.try_pick_up(c, Vector2.ZERO)
	var r: Dictionary = mgr.place_carried(c.instance_id, fs, 0)
	expect(not r["ok"] and r["reason"] == "slot_full", "7th item into a full slot must be rejected")
	expect(c.state == ItemInstance.State.CARRIED, "rejected item must stay carried")
	expect(mgr.carried_ids == [c.instance_id], "rejected item must stay in hand")
	mgr.free()


func test_drop_on_map_goes_to_feet() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	var item = mgr.create_item(_data(3), 1)
	mgr.try_pick_up(item, Vector2.ZERO)
	mgr.drop_carried_at(item.instance_id, Vector2(200, 300))
	expect(item.state == ItemInstance.State.INCOMING, "dropped item must be INCOMING")
	expect(item.world_position == Vector2(200, 300), "dropped item must be at feet")
	expect(mgr.carried_ids.is_empty(), "hand must be empty after drop")
	mgr.free()


func test_duplicate_store_rejected() -> void:
	var fs := FacilityState.new("shelf_basic", 3)
	var item := _incoming(1, 2, Vector2.ZERO)
	item.state = ItemInstance.State.STORED
	var r: Dictionary = fs.store(0, item)
	expect(not r["ok"], "already stored item must not be stored again")


func test_take_out_removes_from_total() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	var fs := FacilityState.new("shelf_basic", 3)
	var item = mgr.create_item(_data(4), 1)
	mgr.try_pick_up(item, Vector2.ZERO)
	mgr.place_carried(item.instance_id, fs, 1)
	expect(fs.total_items() == 1, "1 item after store")
	expect(mgr.take_out(item, fs), "take out must succeed")
	expect(fs.total_items() == 0, "0 items after take out")
	expect(item.state == ItemInstance.State.CARRIED, "taken item must be carried")
	mgr.free()


func _data(w: int) -> ItemData:
	var d := ItemData.new()
	d.item_id = "w%d" % w
	return d


func _incoming(id: int, w: int, pos: Vector2) -> ItemInstance:
	var item := ItemInstance.new(id, _data(w), 1)
	item.world_position = pos
	return item


## ---- COVERAGE-IMPROVE-13 P03: 이미 선반에 있는 물건은 다시 넣을 수 없다 (복제 방지) ----

func test_cov13_a_stored_item_cannot_be_placed_a_second_time() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	var item = mgr.create_item(_data(2), 1)
	expect(mgr.try_pick_up(item, Vector2.ZERO), "precondition: carried")
	var fs := FacilityState.new("shelf_basic", 3)
	expect(mgr.place_carried(item.instance_id, fs, 0)["ok"], "precondition: stored")
	var again: Dictionary = mgr.place_carried(item.instance_id, fs, 1)
	expect(not again["ok"] and again["reason"] == "not_carried", "a second place is refused: %s" % str(again))
	expect(not mgr.floor_into(item, fs, 2), "the automatic placement path refuses it too")
	expect(fs.total_items() == 1 and item.state == ItemInstance.State.STORED and item.slot_index == 0, "one copy, same slot")
	mgr.free()
