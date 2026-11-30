# 마을 판매 (6차): 시간 안에 전달 선반에 넣은 판매 가능 아이템은 바로 팔리고, 시간이 끝나면 남은 것은 맵으로
extends TestBase

var _placed: Array = []


func _place(item: ItemInstance) -> void:
	_placed.append(item)


func _item(kind: String) -> ItemInstance:
	var data := load("res://data/items/%s.tres" % kind) as ItemData
	return ItemManager.create_item(data, 0)


func test_delivered_items_sell_above_reserve_at_once() -> void:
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
	expect(flow.sold == 1 and space.size() == 1, "2 swords: sell 1, keep 1 (equipment reserve)")
	expect(EconomyManager.run_sp == sp_before, "1 item gives no SP yet (1 SP per 5 items)")
	expect(flow.state == VillageFlow.State.SELL, "village stays open until time runs out")


func test_reserve_keeps_two_potions_and_leftovers_go_to_map() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var space := DeliverySpace.new()
	var flow := VillageFlow.new(space, Callable(self, "_place"))
	flow.open({"time_limit": 1.0})
	var potions: Array = []
	for k in 3:
		var p := _item("potion_hp")
		p.state = ItemInstance.State.DELIVERED
		space.put(p)
		potions.append(p)
	flow.on_output_changed()
	expect(flow.sold == 1 and space.size() == 2, "3 potions in the world: sell 1, keep 2 (got sold %d)" % flow.sold)
	flow.tick(1.5)
	expect(flow.state == VillageFlow.State.DONE, "village ends when time is up")
	expect(_placed.size() == 2 and space.size() == 0, "leftover potions moved to map")
