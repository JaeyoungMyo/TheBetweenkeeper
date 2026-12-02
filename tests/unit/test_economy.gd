# 증강 상점 (SP 로 구매 · 리롤) 과 판매 가치 검사
extends TestBase


func _eco():
	return load("res://autoload/economy_manager.gd").new()


func _item(w: int) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = "x"
	d.weight = w
	return ItemInstance.new(1, d, 0)


func test_shop_buy_costs_sp_and_applies_augment() -> void:
	Engine.get_main_loop().root.get_node("MetaService").reset_all()
	Engine.get_main_loop().root.get_node("ItemManager").reset_run()
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	e.run_sp = 50
	e.refresh_offers(["bag_add_epic"])
	expect(e.offers[0]["id"] == "bag_add_epic", "requested augment is offered first")
	expect(e.buy_offer(0, m) and e.run_sp == 50 - 18, "epic costs 3x base (6) = 18 SP")
	expect(m.capacity() == 5, "epic bag augment adds 3 (2 -> 5)")
	expect(e.augment_price() == 8, "price rises by 2 after one purchase")
	expect(e.augment_level == 2 and e.run_rebirth == 3, "buying an epic augment levels up and gives 3 rebirth points")
	e.free()


func test_epic_bag_alone_goes_two_five_eight_eleven() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	expect(e.choose_augment("bag_add_epic", m) and m.capacity() == 5, "epic 1: 2 -> 5")
	expect(e.choose_augment("bag_add_epic", m) and m.capacity() == 8, "epic 2: 5 -> 8")
	expect(e.choose_augment("bag_add_epic", m) and m.capacity() == 11, "epic 3: 8 -> 11")
	expect(not e.choose_augment("bag_add_epic", m), "epic max 3 reached")
	e.free()


func test_rarity_changes_price() -> void:
	var e = _eco()
	expect(e.price_of({"rarity": "normal"}) == 6 and e.price_of({"rarity": "rare"}) == 12 and e.price_of({"rarity": "epic"}) == 18, "normal 6, rare 12, epic 18")
	e.free()


func test_shop_refuses_without_sp() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	e.run_sp = 5
	e.refresh_offers()
	expect(not e.buy_offer(0, m) and e.run_sp == 5 and e.bought_count() == 0, "5 SP cannot buy a 6 SP augment")
	expect(e.reroll() and e.run_sp == 2, "reroll costs 3 SP")
	expect(not e.reroll(), "reroll refused without enough SP")
	e.free()


func test_augment_max_is_enforced() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	expect(e.choose_augment("bag_add", m) and m.capacity() == 3, "normal +1")
	expect(e.choose_augment("bag_add_rare", m) and m.capacity() == 5, "rare +2")
	expect(e.choose_augment("bag_add_epic", m) and m.capacity() == 8, "epic +3")
	expect(e.choose_augment("bag_add_epic", m) and e.choose_augment("bag_add_epic", m) and m.capacity() == 14, "epic twice reaches 14")
	expect(not e.choose_augment("bag_add_epic", m) and m.capacity() == 14, "epic max 3 reached")
	e.free()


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
	expect(eco.aug_count("quest_time_add") == 0 and eco.aug_count("battle_sp_add") == 0, "other counts zero")
	eco.reset_run()
	m.free()
