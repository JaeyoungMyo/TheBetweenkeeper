# U4 BR-U4-03, 07, 10, 15 (VillageRules 판매 가능 · 시간, DeliverySpace)
extends TestBase


func _item(kind: String, category: String, state: ItemInstance.State, id: int) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = kind
	d.category = category
	var it := ItemInstance.new(id, d, 1)
	it.state = state
	return it



func test_take_returns_only_required_and_keeps_excess() -> void:
	var space := DeliverySpace.new()
	for i in 4:
		space.put(_item("potion_hp", "물약", ItemInstance.State.INCOMING, 10 + i))
	var taken := space.take({"potion_hp": 3})
	expect(taken.size() == 3, "3 taken")
	expect(space.size() == 1, "1 excess stays")


func test_remove_all_empties_output() -> void:
	var space := DeliverySpace.new()
	space.put(_item("wooden_sword", "무기", ItemInstance.State.INCOMING, 1))
	space.put(_item("leather_armor", "방어구", ItemInstance.State.INCOMING, 2))
	var all := space.remove_all()
	expect(all.size() == 2 and space.size() == 0, "all removed from output")



func test_wake_up_skips_sleep() -> void:
	var flow := DungeonFlow.new()
	flow.begin_sleep()
	flow.wake_up()
	expect(flow.tick_sleep(0.0), "wake up ends sleep on the next tick")
	expect(flow.state == DungeonFlow.State.VILLAGE_HANDOFF, "goes to village handoff")


func test_reserve_and_time_limit() -> void:
	var config := VillageRules.load_config()
	expect(VillageRules.reserve_for(config, _item("potion_hp", "물약", ItemInstance.State.INCOMING, 1)) == 2, "potions keep 2")
	expect(VillageRules.reserve_for(config, _item("wooden_sword", "무기", ItemInstance.State.INCOMING, 2)) == 1, "sword keeps 1")
	expect(VillageRules.reserve_for(config, _item("scroll", "주문서", ItemInstance.State.INCOMING, 3)) == 0, "scrolls are sold in full")
	var t1 := VillageRules.time_limit(config, 1)
	var t10 := VillageRules.time_limit(config, 10)
	expect(absf(t1 - 75.0) < 0.01, "dungeon 1 = 3 battles x 10 items x 2.5 s = 75 s (got %f)" % t1)
	expect(t10 > t1, "later dungeons get more time (more items)")
