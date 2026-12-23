# 멀티 엔딩 5-4-R3 QA-01: 저장 왕복 시 가방 소속 · 순서 · 선반 위치 보존 (격리 경로, 실사용 저장 미접근).
extends TestBase


func _item(id: int, kind: String) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = kind
	return ItemInstance.new(id, d, 0)


func test_bag_order_and_membership_survive_capture_and_restore() -> void:
	var keep_items: Dictionary = ItemManager.items.duplicate()
	var keep_carried: Array = ItemManager.carried_ids.duplicate()
	ItemManager.items.clear()
	ItemManager.carried_ids.clear()
	var a := _item(7, "wooden_sword")
	var b := _item(3, "potion_hp")
	a.state = ItemInstance.State.INCOMING
	b.state = ItemInstance.State.INCOMING
	ItemManager.items[7] = a
	ItemManager.items[3] = b
	ItemManager.carried_ids.append(3)
	ItemManager.carried_ids.append(7)
	var d := SaveData.capture([], "dungeon_clear", true, 0)
	d = SaveCodec.decode(SaveCodec.encode(d))  # 실제 저장 왕복 (JSON 숫자 실수형)
	SaveData.restore(d)
	expect(ItemManager.carried_ids == [3, 7], "bag order kept after round trip (got %s)" % str(ItemManager.carried_ids))
	expect(ItemManager.items.has(7) and ItemManager.items.has(3), "both items restored")
	# 옛 저장 (키 없음): 빈 가방으로 읽는다 (호환)
	d.erase("carried")
	SaveData.restore(d)
	expect(ItemManager.carried_ids.is_empty(), "old save without carried key restores an empty bag")
	ItemManager.items = keep_items
	ItemManager.carried_ids.clear()
	for id in keep_carried:
		ItemManager.carried_ids.append(id)
