# BAL-01-04 증강 전략 선택 단위 검증: 계열 분산 (보유 계열이 가장 적은 후보), 동률은 제시 순서.
# 시뮬레이터 인스턴스의 선택 함수만 부른다. 경제 매니저 상태는 테스트 뒤 되돌린다.
extends TestBase


func _e():
	return Engine.get_main_loop().root.get_node("EconomyManager")


func _sim(strategy: float) -> Node:
	var sim: Node = load("res://tools/balance/balance_sim.gd").new()
	sim.P = {"strategy_prob": strategy}
	return sim


func test_strategy_prefers_family_not_yet_held() -> void:
	var e = _e()
	var saved_aug: Dictionary = e.augments.duplicate()
	var saved_offers: Array = e.offers.duplicate()
	e.augments = {"M01": 1, "M03": 1}  # 계열 move 2장 보유
	e.offers = [{"id": "C01", "family": "carry"}, {"id": "O01", "family": "sort"}, {"id": "M02", "family": "move"}]
	var sim := _sim(1.0)
	var pick: int = sim._strategy_pick([0, 1, 2])
	expect(pick == 0, "carry (0 held) chosen over move (2 held)")
	sim.free()
	e.augments = saved_aug
	e.offers = saved_offers


func test_strategy_tie_keeps_offer_order() -> void:
	var e = _e()
	var saved_aug: Dictionary = e.augments.duplicate()
	var saved_offers: Array = e.offers.duplicate()
	e.augments = {}
	e.offers = [{"id": "O01", "family": "sort"}, {"id": "C01", "family": "carry"}]
	var sim := _sim(1.0)
	expect(sim._strategy_pick([0, 1]) == 0, "tie -> first offer in presented order")
	expect(sim._strategy_pick([1, 0]) == 1, "tie follows the order given")
	sim.free()
	e.augments = saved_aug
	e.offers = saved_offers
