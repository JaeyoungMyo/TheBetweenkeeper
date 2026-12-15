# 튜토리얼 V2 단계 C (TUT-04 P3 · P4): 기존 물품 보존, 분류별 목표 재고 보장, 1개 판매로 완료, 시간 초과로 완료하지 않음.
# 판매 결과는 실제 판매 신호 (tutorial_sell_result 페이로드) 형식으로 직접 전달한다 (모의 신호, 표시됨).
extends TestBase

var tree: SceneTree


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _count(cat: String) -> int:
	var n := 0
	for id in ItemManager.items:
		if ItemManager.items[id].data.category == cat:
			n += 1
	return n


func test_prepare_village_keeps_existing_items_and_tops_up_to_target() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	var before: Array = ItemManager.items.keys()
	room.prepare_village()
	for id in before:
		expect(ItemManager.items.has(id), "existing item %s is not deleted" % str(id))
	expect(_count("물약") >= 3, "potions reach target 3 (got %d)" % _count("물약"))
	expect(_count("무기") >= 2, "weapons reach target 2 (got %d)" % _count("무기"))
	expect(_count("방어구") >= 2, "armor reaches target 2 (got %d)" % _count("방어구"))
	room.free()


func test_one_sale_completes_the_sale_step_without_emptying_the_list() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._on_tutorial_sell({"result": "done", "sold": 0})
	expect(not room._sell_ok, "zero sales does not complete the step")
	room._on_tutorial_sell({"result": "done", "sold": 1})
	expect(room._sell_ok, "one sale completes the step even if the list has items left")
	room.free()


func test_sale_timer_is_not_frozen_for_tutorial() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	expect(room.sell_override().is_empty(), "sale uses the regular time formula (no practice override)")
	room.free()
