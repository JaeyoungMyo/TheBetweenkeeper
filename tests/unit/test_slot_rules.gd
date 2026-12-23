# INV-30 · 31: 무게 없음. 칸마다 아이템 종류와 상관없이 6개까지, 선반 칸 수 규칙은 그대로
extends TestBase


func test_six_of_any_kind_fit_in_one_slot() -> void:
	var fs := FacilityState.new("shelf_basic", 3)
	var ids := ["copper_ore", "potion_hp", "leather_armor", "herb", "flame_greatsword", "scroll"]
	for i in ids.size():
		var r: Dictionary = fs.store(0, _carried(i + 1, ids[i]))
		expect(r["ok"], "%s fits as item %d" % [ids[i], i + 1])
	expect(fs.slot_items[0].size() == 6, "slot holds 6")


func test_seventh_rejected_as_slot_full() -> void:
	var fs := FacilityState.new("shelf_basic", 3)
	for i in 6:
		fs.store(0, _carried(i + 1, "herb"))
	var r: Dictionary = fs.store(0, _carried(7, "herb"))
	expect(not r["ok"] and r["reason"] == "slot_full", "7th rejected with slot_full")
	expect(fs.store(1, _carried(8, "herb"))["ok"], "other slot still open")


func test_check_slot_rule() -> void:
	expect(SlotRules.check_slot([1, 2, 3, 4, 5])["ok"], "5 -> room for one more")
	expect(not SlotRules.check_slot([1, 2, 3, 4, 5, 6])["ok"], "6 -> full")
	expect(SlotRules.SLOT_ITEM_LIMIT == 6, "limit is 6")


func test_shelf_max_items() -> void:
	expect(FacilityState.new("shelf_basic", 3).max_items() == 18, "3 slots x 6 = 18")
	expect(FacilityState.new("shelf_basic", 6).max_items() == 36, "6 slots x 6 = 36")


func test_basic_shelf_data_uses_item_limit() -> void:
	var d: FacilityData = load("res://data/facilities/shelf_basic.tres")
	expect(d.slot_count == 3 and d.slot_item_limit == 6, "shelf_basic: 3 slots, 6 per slot")


func test_items_have_no_weight() -> void:
	for f in DirAccess.get_files_at("res://data/items"):
		if f.ends_with(".tres"):
			var d := load("res://data/items/" + f) as ItemData
			expect(not ("weight" in d), "%s has no weight" % f)


func _carried(id: int, kind: String) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = kind
	var item := ItemInstance.new(id, d, 1)
	item.state = ItemInstance.State.CARRIED
	return item
