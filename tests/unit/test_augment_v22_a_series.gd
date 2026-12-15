# BAL-01-03-R01 증강 행위 테스트 (A 계열): A01 마력 회수 (새 물건 5개마다 보너스 1), A02 잔류 마력 (수동 스킬 후 다음 줍기 +3).
# 경제 매니저 상태를 저장 · 복원한다. 저장 파일은 건드리지 않는다.
extends TestBase


func _e():
	return Engine.get_main_loop().root.get_node("EconomyManager")


func _with_state(augments: Dictionary, fn: Callable) -> void:
	var e = _e()
	var saved_mode: bool = e.v22_mode
	var saved_aug = e.augments.duplicate()
	var saved_first = e.v22_first_store.duplicate()
	var saved_a01_p: int = e.v22_a01_progress
	var saved_a01_b: int = e.v22_a01_bonus
	var saved_a02: bool = e.v22_a02_charge
	e.v22_mode = true
	e.augments = augments.duplicate()
	e.v22_first_store = {}
	e.v22_a01_progress = 0
	e.v22_a01_bonus = 0
	e.v22_a02_charge = false
	fn.call(e)
	e.v22_mode = saved_mode
	e.augments = saved_aug
	e.v22_first_store = saved_first
	e.v22_a01_progress = saved_a01_p
	e.v22_a01_bonus = saved_a01_b
	e.v22_a02_charge = saved_a02


## A01: 새 물건 (아이템별 첫 직접 적재) 5개마다 보너스 1. 4개까지는 보너스가 없다
func test_a01_bonus_after_five_new_stores() -> void:
	_with_state({"A01": 1}, func(e) -> void:
		for i in 4:
			e.v22_on_direct_store(20000 + i, "shelf_1")
		expect(e.v22_a01_bonus == 0, "A01 no bonus after 4 new stores")
		e.v22_on_direct_store(20004, "shelf_1")
		expect(e.v22_a01_bonus == 1, "A01 +1 bonus after 5th new store")
		# 같은 물건을 다시 적재해도 '새 물건'이 아니므로 진행이 늘지 않는다
		for i in 3:
			e.v22_on_direct_store(20000, "shelf_1")
		expect(e.v22_a01_bonus == 1 and e.v22_a01_progress == 0, "repeat stores do not progress A01")
	)


## A01 미보유: 새 물건을 아무리 적재해도 보너스가 생기지 않는다
func test_a01_absent_gives_no_bonus() -> void:
	_with_state({}, func(e) -> void:
		for i in 10:
			e.v22_on_direct_store(21000 + i, "shelf_1")
		expect(e.v22_a01_bonus == 0, "no A01, no bonus after 10 new stores")
	)


## A02: 액티브 스킬을 쓰면 다음 줍기 +3. A02 보유 상태에서만 충전된다
func test_a02_charge_only_when_held() -> void:
	_with_state({}, func(e) -> void:
		e.v22_a02_arm()
		expect(e.v22_a02_pending() == 0, "no A02, no charge")
	)
	_with_state({"A02": 1}, func(e) -> void:
		e.v22_a02_arm()
		expect(e.v22_a02_pending() == 3, "A02 charges +3 pick")
	)
