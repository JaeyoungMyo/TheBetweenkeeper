# 6단계: 증강 충돌 처리 (공통 검사). 무효면 구매가 막히고 횟수·SP·환생 보상이 그대로다. 줍기 · 제한 시간 상한
extends TestBase


func _econ():
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	e.augments = {}
	return e


func test_bag_augment_invalid_at_max() -> void:
	var e = _econ()
	var items = Engine.get_main_loop().root.get_node("ItemManager")
	var before: int = items.bag_size
	items.bag_size = CarryRules.MAX_BAG
	expect(not e.augment_valid("bag_add"), "bag at 15 rejects bag_add")
	expect(not e.choose_augment("bag_add", items), "purchase refused at 15")
	expect(e.aug_count("bag_add") == 0, "count unchanged after refusal")
	items.bag_size = before


func test_collapse_augment_invalid_at_minimum_drop() -> void:
	var e = _econ()
	var m = Engine.get_main_loop().root.get_node("MetaService")
	m.levels["collapse_add"] = 0
	m.path = "user://meta_augment_test.cfg"
	m.reset_all()
	e.augments = {"collapse_add": 5}  # 50% - 5 * 10%p = 0 → 최소 20%
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.2), "drop ratio floors at 20%% (got %f)" % m.collapse_drop_ratio())
	expect(not e.augment_valid("collapse_add"), "collapse_add invalid when drop is already at the minimum")
	e.augments = {}


func test_pickup_range_capped_at_three_point_three() -> void:
	var e = _econ()
	var m = Engine.get_main_loop().root.get_node("MetaService")
	m.path = "user://meta_augment_test.cfg"
	m.reset_all()
	m.levels["pickup_skill"] = 5  # table max, +100% per current table
	e.augments = {"pickup_range": 1, "pickup_range_rare": 1}
	var px: float = StorageService.pickup_range()
	expect(px <= StorageService.PICKUP_RANGE * StorageService.PICKUP_MAX_MUL + 0.001, "pickup capped (got %f)" % px)
	expect(not e.augment_valid("pickup_range_rare"), "capped pickup rejects more range")
	e.augments = {}
	m.reset_all()
