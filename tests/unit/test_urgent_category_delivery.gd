# 긴급 요청 상위 분류 (cat:무기 · cat:방어구) 의 복수 수량 집계 · 비대상 거부 · 수량 불변 (PLAY-FIX-01-P07-01-R01)
extends TestBase


func _item(path: String, id: int) -> ItemInstance:
	return ItemInstance.new(id, load("res://data/items/%s.tres" % path) as ItemData, 1)


func _quest(lines: Array) -> QuestController:
	var space := DeliverySpace.new()
	var ctrl := QuestController.new(space)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	ctrl.spawn({"fixed_lines": lines, "time_limit": 30.0, "sp": 1}, [], rng)
	return ctrl


func _delivered(ctrl: QuestController, index: int) -> int:
	return int(ctrl.quest.lines[index]["delivered"])


func test_two_weapons_of_different_kinds_fill_one_weapon_line() -> void:
	var ctrl := _quest([{"item_kind": "cat:무기", "required": 2}])
	ctrl.delivery.put(_item("iron_sword", 1))
	ctrl.on_delivery_changed()
	expect(_delivered(ctrl, 0) == 1 and ctrl.is_active(), "one dagger fills 1 of 2 weapons, quest still open")
	ctrl.delivery.put(_item("wooden_sword", 2))
	var r := ctrl.on_delivery_changed()
	expect(r.get("result") == "success", "dagger + sword (different weapons) completes a 2-weapon request")
	expect(ctrl.delivery.size() == 0, "both delivered weapons are consumed")


func test_two_armors_of_different_kinds_fill_one_armor_line() -> void:
	var ctrl := _quest([{"item_kind": "cat:방어구", "required": 2}])
	ctrl.delivery.put(_item("iron_helmet", 1))
	ctrl.on_delivery_changed()
	expect(_delivered(ctrl, 0) == 1, "helmet fills 1 of 2 armors")
	ctrl.delivery.put(_item("leather_armor", 2))
	var r := ctrl.on_delivery_changed()
	expect(r.get("result") == "success", "helmet + armor completes a 2-armor request")


func test_non_target_item_is_rejected_and_quantity_unchanged() -> void:
	var ctrl := _quest([{"item_kind": "potion_hp", "required": 1}, {"item_kind": "cat:무기", "required": 1}, {"item_kind": "cat:방어구", "required": 1}])
	ctrl.delivery.put(_item("traveler_bread", 1))
	ctrl.delivery.put(_item("slime_gel", 2))
	ctrl.on_delivery_changed()
	expect(_delivered(ctrl, 0) == 0 and _delivered(ctrl, 1) == 0 and _delivered(ctrl, 2) == 0, "food and accessory count for no line")
	expect(ctrl.quest.lines[1]["required"] == 1 and ctrl.quest.lines[2]["required"] == 1, "requested quantities unchanged")
	expect(ctrl.delivery.size() == 2, "rejected items stay in the delivery space")


func test_all_lines_complete_consumes_only_required_amounts() -> void:
	var ctrl := _quest([{"item_kind": "potion_hp", "required": 1}, {"item_kind": "cat:무기", "required": 1}, {"item_kind": "cat:방어구", "required": 1}])
	ctrl.delivery.put(_item("potion_hp", 1))
	ctrl.delivery.put(_item("iron_sword", 2))
	ctrl.delivery.put(_item("wooden_sword", 3))
	ctrl.delivery.put(_item("iron_helmet", 4))
	var r := ctrl.on_delivery_changed()
	expect(r.get("result") == "success", "potion + weapon + armor completes the fixed request")
	expect(ctrl.delivery.size() == 1 and ctrl.delivery.items[0].data.item_id == "wooden_sword", "potion, one weapon (dagger) and one armor are consumed; the extra sword stays")
