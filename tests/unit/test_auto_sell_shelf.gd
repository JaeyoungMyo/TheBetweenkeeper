# 자동 판매가 선반 칸에서 아이템을 먼저 뺀다 (유령 id 방지, 2026-12-02)
extends TestBase


func test_auto_sell_removes_stored_item_from_shelf() -> void:
	var item := ItemInstance.new(9001, load("res://data/items/potion_hp.tres"), 0)  # 전역 목록에 올리지 않는다 (다른 테스트에 새지 않도록)
	var fs := FacilityState.new("shelf_basic", 3)
	item.state = ItemInstance.State.CARRIED
	expect(StorageService.place_into_facility(item, fs, 0)["ok"], "item placed on shelf")
	expect(fs.slot_items[0].has(item.instance_id), "item is in the slot")
	expect(StorageService.prepare_for_sale(item, fs), "stored item can be prepared for sale")
	expect(not fs.slot_items[0].has(item.instance_id), "slot no longer holds the sold item (no ghost id)")
	expect(item.state == ItemInstance.State.CARRIED and item.slot_index == -1, "item is detached from the shelf")


func test_prepare_for_sale_keeps_floor_items_untouched() -> void:
	var item := ItemInstance.new(9001, load("res://data/items/potion_hp.tres"), 0)  # 전역 목록에 올리지 않는다 (다른 테스트에 새지 않도록)
	var fs := FacilityState.new("shelf_basic", 3)
	item.state = ItemInstance.State.INCOMING
	expect(StorageService.prepare_for_sale(item, fs), "floor item is ready for sale")
	expect(item.state == ItemInstance.State.INCOMING, "floor item state unchanged")
