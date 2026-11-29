# US-09, US-10, US-22 예시 테스트
extends TestBase


func _eco():
	return load("res://autoload/economy_manager.gd").new()


func _item(w: int) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = "x"
	d.weight = w
	return ItemInstance.new(1, d, 0)


func test_exp_once_per_item_and_level_up() -> void:
	var e = _eco()
	var it := _item(6)
	expect(e.grant_exp(it) and e.exp_points == 30, "6 x 5 = 30")
	expect(not e.grant_exp(it) and e.exp_points == 30, "no repeat")
	e.grant_exp(_item(4))
	expect(e.level == 2 and e.exp_points == 0 and e.pending_choices == 1, "exactly 50 levels up")
	expect(e.exp_to_next() == 75, "next 75")
	e.free()


func test_augments_apply() -> void:
	var e = _eco()
	var m = load("res://autoload/item_manager.gd").new()
	expect(not e.choose_augment("carry", m), "needs a pending choice")
	e.pending_choices = 20
	expect(e.choose_augment("carry", m) and m.carry_multiplier == 2, "first x2")
	expect(e.choose_augment("carry", m) and m.carry_multiplier == 3, "then x3")
	expect(m.capacity() == 6 and not e.choose_augment("carry", m), "x3 max (bag 2 x 3)")
	e.choose_augment("exp", m)
	e.choose_augment("sell", m)
	e.grant_exp(_item(6))
	expect(e.exp_points == 36, "exp +20%")
	expect(e.sell_price(_item(6).data) == 66, "sell +10%")
	e.free()
	m.free()




func test_sale_rate_by_category() -> void:
	# 장비 (무기 · 방어구) 는 90%, 잡템 (재료 · 주문서) 은 100%. 분류가 없으면 100%
	var e = _eco()
	var sword = _item(4).data  # 무게 4 = 40
	sword.category = "무기"
	var armor = _item(6).data
	armor.category = "방어구"
	var ore = _item(6).data
	ore.category = "재료"
	var scroll = _item(2).data
	scroll.category = "주문서"
	expect(e.sell_price(sword) == 36, "weapon sells at 90%% (got %d)" % e.sell_price(sword))
	expect(e.sell_price(armor) == 54, "armor sells at 90%% (got %d)" % e.sell_price(armor))
	expect(e.sell_price(ore) == 60, "ore box sells at 100%%")
	expect(e.sell_price(scroll) == 20, "scroll sells at 100%%")
	e.free()
