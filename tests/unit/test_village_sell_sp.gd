# INTEGRATED-QA-01 AUTO-01 (A-3): 마을 판매 SP 규칙 (설정 sell_items_per_sp 기준) 과 판매 시간 하한 (sell_min_time)
# 장면 없이 VillageFlow 를 직접 구동한다. 기대값은 economy 설정에서 읽는다.
extends TestBase

var _placed: Array = []


func _place(item: ItemInstance) -> void:
	_placed.append(item)


func _potion() -> ItemInstance:
	var data := load("res://data/items/potion_hp.tres") as ItemData
	var it := ItemManager.create_item(data, 0)
	it.state = ItemInstance.State.STORED
	return it


func test_one_sp_per_configured_number_of_sold_items() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var items: Array = []
	for i in 12:
		items.append(_potion())
	var space := DeliverySpace.new()
	var flow := VillageFlow.new(space, Callable(self, "_place"))
	flow.open({"time_limit": 30.0})
	var per_sp := int(flow.config["sell_items_per_sp"])
	var listed := int(flow.sell_list.get("회복약 (소)", 0))
	expect(per_sp == 5, "config sell_items_per_sp is 5 (got %d)" % per_sp)
	expect(listed >= per_sp, "list holds at least one SP block of potions (listed %d)" % listed)
	var target := mini(listed, per_sp * 2 + 1)
	var sp_before := EconomyManager.run_sp
	for i in target:
		var it: ItemInstance = items[i]
		it.state = ItemInstance.State.DELIVERED
		space.put(it)
		flow.on_output_changed()
		var expected_sp := (i + 1) / per_sp
		expect(EconomyManager.run_sp - sp_before == expected_sp, "after %d sold: run SP +%d (got +%d)" % [i + 1, expected_sp, EconomyManager.run_sp - sp_before])
	expect(flow.sold == target, "sold count matches deliveries (%d)" % target)


func test_sale_time_never_below_configured_minimum() -> void:
	for no in range(1, 11):
		var config := VillageRules.load_config(no)
		var minimum := float(config["sell_min_time"])
		var flow := VillageFlow.new(DeliverySpace.new(), Callable(self, "_place"))
		flow.open({}, no)
		expect(flow.time_left >= minimum, "dungeon %d sale time %.1f >= min %.1f" % [no, flow.time_left, minimum])
