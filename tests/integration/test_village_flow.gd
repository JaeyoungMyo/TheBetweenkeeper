# 마을 판매 (6차): 시간 안에 전달 선반에 넣은 판매 가능 아이템은 바로 팔리고, 시간이 끝나면 남은 것은 맵으로
extends TestBase

var _placed: Array = []


func _place(item: ItemInstance) -> void:
	_placed.append(item)


func _item(kind: String) -> ItemInstance:
	var data := load("res://data/items/%s.tres" % kind) as ItemData
	return ItemManager.create_item(data, 0)


func test_delivered_sellable_items_sell_at_once() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var space := DeliverySpace.new()
	var flow := VillageFlow.new(space, Callable(self, "_place"))
	var sp_before := EconomyManager.run_sp
	flow.open({"time_limit": 30.0})
	for k in 2:
		var it := _item("sword")
		it.state = ItemInstance.State.DELIVERED
		space.put(it)
	flow.on_output_changed()
	expect(flow.sold == 2 and space.size() == 0, "both sellable items sold at once")
	expect(EconomyManager.run_sp == sp_before, "2 items give no SP yet (1 SP per 5 items)")
	expect(flow.state == VillageFlow.State.SELL, "village stays open until time runs out")


func test_potions_and_leftovers_go_to_map_when_time_ends() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var space := DeliverySpace.new()
	var flow := VillageFlow.new(space, Callable(self, "_place"))
	flow.open({"time_limit": 1.0})
	var potion := _item("potion_hp")
	potion.state = ItemInstance.State.DELIVERED
	space.put(potion)
	flow.on_output_changed()
	expect(space.size() == 1, "potions are not sold")
	flow.tick(1.5)
	expect(flow.state == VillageFlow.State.DONE, "village ends when time is up")
	expect(_placed.has(potion) and potion.state == ItemInstance.State.INCOMING, "leftover potion moved to map")
	expect(space.size() == 0, "output emptied")
