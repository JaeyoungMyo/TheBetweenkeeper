# 증강 상점 (SP 로 구매 · 리롤) 과 판매 가치 검사
extends TestBase


func _eco():
	return load("res://autoload/economy_manager.gd").new()


func _item(w: int) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = "x"
	return ItemInstance.new(1, d, 0)


func test_shop_buy_costs_sp_and_applies_augment() -> void:
	Engine.get_main_loop().root.get_node("MetaService").reset_all()
	Engine.get_main_loop().root.get_node("ItemManager").reset_run()
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	e.run_sp = 50
	e.refresh_offers(["bag_add_epic"])
	expect(e.offers[0]["id"] == "bag_add_epic", "requested augment is offered first")
	expect(e.buy_offer(0, m) and e.run_sp == 50 - 20, "epic costs 20 SP")
	expect(m.capacity() == 8, "epic bag augment adds 6 (2 -> 8)")
	expect(e.run_rebirth == 3, "buying an epic augment gives 3 rebirth points")
	e.free()
	m.free()


func test_epic_bag_is_once_only() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	expect(e.choose_augment("bag_add_epic", m) and m.capacity() == 8, "epic once: 2 -> 8")
	expect(not e.choose_augment("bag_add_epic", m) and m.capacity() == 8, "epic cannot be taken twice")
	e.free()
	m.free()


func test_rarity_changes_price() -> void:
	var e = _eco()
	expect(e.price_of({"rarity": "normal"}) == 0 and e.price_of({"rarity": "rare"}) == 10 and e.price_of({"rarity": "epic"}) == 20, "normal 0, rare 10, epic 20")
	e.free()


func test_shop_refuses_without_sp() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	e.run_sp = 5
	e.refresh_offers(["bag_add_epic"])
	expect(not e.buy_offer(0, m) and e.run_sp == 5 and e.bought_count() == 0, "5 SP cannot buy a 20 SP epic augment")
	expect(e.reroll() and e.run_sp == 2, "reroll costs 3 SP")
	expect(not e.reroll(), "reroll refused without enough SP")
	e.free()
	m.free()


func test_augment_max_is_enforced() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	expect(e.choose_augment("bag_add", m) and m.capacity() == 4, "normal +2")
	expect(e.choose_augment("bag_add_rare", m) and m.capacity() == 8, "rare +4")
	expect(e.choose_augment("bag_add_epic", m) and m.capacity() == 14, "epic +6 (2 -> 14)")
	expect(not e.choose_augment("bag_add", m) and m.capacity() == 14, "normal cannot be taken twice")
	expect(e.choose_augment("pickup_range", m) and e.augment_bonus("pickup_range") == 0.5, "normal pickup range +50%")
	expect(not e.choose_augment("pickup_range", m), "pickup range normal once only")
	e.free()
	m.free()


func test_free_rerolls_cost_no_sp() -> void:
	var e = _eco()
	e.run_sp = 0
	e.free_rerolls = 2
	e.refresh_offers()
	expect(e.reroll() and e.reroll() and e.free_rerolls == 0 and e.run_sp == 0, "two free rerolls cost no SP")
	expect(not e.reroll(), "third reroll needs SP")
	e.free()


func test_new_augments_take_effect() -> void:
	var m = load("res://autoload/meta_service.gd").new()
	var eco = Engine.get_main_loop().root.get_node("EconomyManager")
	eco.reset_run()
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.5), "base drop 50%")
	eco.augments["collapse_add"] = 2
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.3), "two collapse augments: 30%% (got %f)" % m.collapse_drop_ratio())
	expect(eco.aug_count("quest_time_add") == 0, "other counts zero")
	eco.reset_run()
	m.free()


func test_pickup_range_augments_stack_once_each() -> void:
	var eco = Engine.get_main_loop().root.get_node("EconomyManager")
	eco.reset_run()
	expect(StorageService.pickup_range() == 24.0, "base pickup range is 24px")
	eco.augments["pickup_range"] = 1
	expect(StorageService.pickup_range() == 36.0, "normal pickup range +50%")
	eco.augments["pickup_range_rare"] = 1
	expect(StorageService.pickup_range() == 60.0, "rare pickup range +100% on top (x2.5)")
	eco.reset_run()


func test_pickup_skill_uses_table_percent() -> void:
	var eco = Engine.get_main_loop().root.get_node("EconomyManager")
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	eco.reset_run()
	var saved: Dictionary = meta.levels.duplicate()
	meta.levels["pickup_skill"] = 2
	expect(is_equal_approx(StorageService.pickup_range(), 24.0 * 1.4), "skill level 2 gives +40%% (24 -> 33.6), got %f" % StorageService.pickup_range())
	meta.levels["pickup_skill"] = 4
	expect(is_equal_approx(StorageService.pickup_range(), 24.0 * 1.8), "skill level 4 gives +80%% (24 -> 43.2), got %f" % StorageService.pickup_range())
	meta.levels = saved
	eco.reset_run()

