# 마을 판매 (v1.3): 열릴 때 분류별 판매 목록을 고정한다. 목록에 있는 것만 팔리고, 없는 것은 맵으로 던진다.
# 목록을 다 비우면 바로 끝나고, 시간이 끝나도 끝난다
extends TestBase

var _placed: Array = []


func _place(item: ItemInstance) -> void:
	_placed.append(item)


func _item(kind: String) -> ItemInstance:
	var data := load("res://data/items/%s.tres" % kind) as ItemData
	var it := ItemManager.create_item(data, 0)
	it.state = ItemInstance.State.STORED
	return it


func _flow(time_limit: float) -> Array:
	var space := DeliverySpace.new()
	var flow := VillageFlow.new(space, Callable(self, "_place"))
	flow.open({"time_limit": time_limit})
	return [flow, space]


func _deliver(flow: VillageFlow, space: DeliverySpace, it: ItemInstance) -> void:
	it.state = ItemInstance.State.DELIVERED
	space.put(it)
	flow.on_output_changed()


func test_list_is_fixed_at_open_by_category_above_reserve() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	for k in 3:
		_item("potion_hp")
	_item("wooden_sword")
	_item("iron_sword")
	_item("iron_helmet")
	_item("iron_helmet")
	var r := _flow(30.0)
	var flow: VillageFlow = r[0]
	expect(flow.sell_list == {"회복약 (소)": 1, "무기": 1, "방어구": 1}, "list = held - reserve per category: %s" % str(flow.sell_list))
	expect(flow.state == VillageFlow.State.SELL, "village open while list has items")


func test_listed_item_sells_and_list_shrinks() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var a := _item("wooden_sword")
	_item("iron_sword")
	_item("potion_hp")
	_item("potion_hp")
	_item("potion_hp")
	var r := _flow(30.0)
	var flow: VillageFlow = r[0]
	var space: DeliverySpace = r[1]
	_deliver(flow, space, a)
	expect(flow.sold == 1 and a.state == ItemInstance.State.SOLD and space.size() == 0, "sword sold and removed from zone")
	expect(not flow.sell_list.has("무기") and flow.sell_list.get("회복약 (소)", 0) == 1, "weapon line removed, potion line left: %s" % str(flow.sell_list))
	expect(flow.state == VillageFlow.State.SELL, "still open while potion line remains")


func test_unlisted_item_is_thrown_to_map() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var keep := _item("wooden_sword")  # 무기 1개 = 보관 최소치라 목록에 없다
	_item("potion_hp")
	_item("potion_hp")
	_item("potion_hp")
	var r := _flow(30.0)
	var flow: VillageFlow = r[0]
	var space: DeliverySpace = r[1]
	var thrown: Array = []
	flow.rejected.connect(func(it: ItemInstance) -> void: thrown.append(it))
	_deliver(flow, space, keep)
	expect(flow.sold == 0 and space.size() == 0, "unlisted item not sold and not left in zone")
	expect(_placed.has(keep) and keep.state == ItemInstance.State.INCOMING and thrown == [keep], "unlisted item thrown to map with rejected signal")


func test_empty_list_ends_village_at_once() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	var p := _item("potion_hp")
	_item("potion_hp")
	_item("potion_hp")
	var r := _flow(30.0)
	var flow: VillageFlow = r[0]
	var space: DeliverySpace = r[1]
	_deliver(flow, space, p)
	expect(flow.state == VillageFlow.State.DONE, "village ends as soon as the list is empty")


func test_nothing_to_sell_ends_on_open() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	_item("potion_hp")
	var r := _flow(30.0)
	expect((r[0] as VillageFlow).state == VillageFlow.State.DONE, "no list → village ends on open")


func test_time_up_moves_leftovers_to_map() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	_placed = []
	for k in 4:
		_item("potion_hp")
	var r := _flow(1.0)
	var flow: VillageFlow = r[0]
	flow.tick(1.5)
	expect(flow.state == VillageFlow.State.DONE and flow.sold == 0, "village ends when time is up")
