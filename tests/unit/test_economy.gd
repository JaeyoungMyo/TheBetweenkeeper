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
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	e.run_sp = 50
	e.refresh_offers(["carry"])
	expect(e.offers[0]["id"] == "carry", "requested augment is offered first")
	expect(e.buy_offer(0, m) and e.run_sp == 50 - 18, "epic costs 3x base (6) = 18 SP")
	expect(m.carry_multiplier == 2, "carry applied (x2)")
	expect(e.augment_price() == 8, "price rises by 2 after one purchase")
	expect(e.level == 2 and e.run_rebirth == 3, "buying an epic augment levels up and gives 3 rebirth points")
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
	expect(e.choose_augment("carry", m) and m.carry_multiplier == 2, "first x2")
	expect(e.choose_augment("carry", m) and m.carry_multiplier == 3, "then x3")
	expect(m.capacity() == 6 and not e.choose_augment("carry", m), "x3 max (bag 2 x 3)")
	e.free()


func test_free_rerolls_cost_no_sp() -> void:
	var e = _eco()
	e.run_sp = 0
	e.free_rerolls = 2
	e.refresh_offers()
	expect(e.reroll() and e.reroll() and e.free_rerolls == 0 and e.run_sp == 0, "two free rerolls cost no SP")
	expect(not e.reroll(), "third reroll needs SP")
	e.free()


func test_sell_augment_raises_sale_price_and_sp() -> void:
	var e = _eco()
	e.augments["sell"] = 1
	expect(e.sell_price(_item(6).data) == 66, "sell +10%")
	expect(e.sell_sp_value(_item(6).data) == 7, "sale value gives SP at sell_sp_rate")
	e.free()
