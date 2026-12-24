# SIM-FIX-01-R02 P02 · P03: 시뮬레이터 실제 호출 경로 검증 (M06 직접/자동 맥락 · 이동속도)
# 시뮬레이터 (balance_sim · sim_augments) 의 실제 함수를 부른다. 정적 대조나 게임 측 테스트로 대신하지 않는다.
extends TestBase

const SIM := preload("res://tools/balance/balance_sim.gd")
const ORE := preload("res://data/items/copper_ore.tres")
const AXE := preload("res://data/items/battle_hammer.tres")
const BAT := preload("res://data/items/bat_wing.tres")
const PATH_POINT := Vector2(300.0, 300.0)


func _personas() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/balance/personas.json"))


func _make_sim() -> Node:
	var sim: Node = SIM.new()
	sim.setup(_personas()["regular"])
	return sim


func _reset_state() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	MagicService.clear()
	MetaService.levels.clear()
	EconomyManager.v22_mode = true
	ItemManager.bag_size = 15
	ItemManager.action_source = "direct"


func _item(sim: Node, data: ItemData, at: Vector2) -> ItemInstance:
	var it: ItemInstance = ItemManager.create_item(data, 0)
	it.state = ItemInstance.State.INCOMING
	it.world_position = at
	return it


func _m06_count(sim: Node) -> int:
	return int(sim.S.get("aug_M06_n", 0))


func test_sim_m06_fires_after_a_direct_pick() -> void:
	_reset_state()
	var sim := _make_sim()
	sim.aug.pos = PATH_POINT
	EconomyManager.augments = {"M06": 1}
	EconomyManager.v22_path = [[0.0, PATH_POINT]]
	var target := _item(sim, AXE, PATH_POINT)
	var near := _item(sim, ORE, PATH_POINT + Vector2(10.0, 0.0))  # 기본 반경 24 px 안
	sim.aug.direct_pick(target, 0.0, true)
	expect(ItemManager.carried_ids.has(near.instance_id), "direct pick: M06 takes the in-range item")
	expect(int(sim.S.get("aug_M06", 0)) == 1, "direct pick: M06 hit recorded once")
	sim.free()
	_reset_state()


func test_sim_m06_does_not_fire_on_an_auto_pick() -> void:
	_reset_state()
	var sim := _make_sim()
	sim.aug.pos = PATH_POINT
	EconomyManager.augments = {"M06": 1}
	EconomyManager.v22_path = [[0.0, PATH_POINT]]
	var only := _item(sim, ORE, PATH_POINT + Vector2(10.0, 0.0))  # 자동 줍기 대상 1개 (다른 후보 없음)
	ItemManager.action_source = "auto"
	sim._auto_pick(1, true)
	ItemManager.action_source = "direct"
	expect(ItemManager.carried_ids.has(only.instance_id), "auto pick takes its own item")
	expect(int(sim.S.get("aug_M06", 0)) == 0, "auto pick: M06 never fires")
	sim.free()
	_reset_state()


func test_sim_m06_c04_reach_applies_to_direct_context_only_for_same_kind() -> void:
	_reset_state()
	var sim := _make_sim()
	sim.aug.pos = PATH_POINT
	EconomyManager.augments = {"M06": 1, "C04": 1}
	EconomyManager.v22_path = [[0.0, PATH_POINT]]
	var held := _item(sim, ORE, Vector2(-500.0, -500.0))
	held.state = ItemInstance.State.CARRIED
	ItemManager.carried_ids.append(held.instance_id)
	var target := _item(sim, BAT, PATH_POINT)  # 직접 줍기 대상 (다른 종류라 보자기 ORE 종류에 영향 없음)
	var same := _item(sim, ORE, PATH_POINT + Vector2(30.0, 0.0))  # C04 적용 시 48 px 도달
	var other := _item(sim, AXE, PATH_POINT + Vector2(0.0, 30.0))  # 다른 종류, 24 px 밖
	sim.aug.direct_pick(target, 0.0, true)
	expect(ItemManager.carried_ids.has(same.instance_id), "direct: same kind reaches 48 px with C04 and is taken (selection and pick agree)")
	expect(not ItemManager.carried_ids.has(other.instance_id), "direct: other kind at 30 px stays (no C04 bonus)")
	sim.free()
	_reset_state()


func test_sim_m06_skips_scroll_and_respects_range_boundary() -> void:
	_reset_state()
	var sim := _make_sim()
	sim.aug.pos = PATH_POINT
	EconomyManager.augments = {"M06": 1}
	EconomyManager.v22_path = [[0.0, PATH_POINT]]
	var scroll := _item(sim, load("res://data/items/%s.tres" % ScrollEffects.SCROLL_ITEM_ID), PATH_POINT)
	var edge := _item(sim, ORE, PATH_POINT + Vector2(24.0, 0.0))  # 경계 (포함)
	var outside := _item(sim, AXE, PATH_POINT + Vector2(24.5, 0.0))  # 경계 밖
	sim.aug.direct_pick(_item(sim, AXE, PATH_POINT), 0.0, true)
	expect(not ItemManager.carried_ids.has(scroll.instance_id), "M06 never takes a scroll")
	expect(ItemManager.carried_ids.has(edge.instance_id), "boundary: exactly 24 px is taken")
	expect(not ItemManager.carried_ids.has(outside.instance_id), "boundary: 24.5 px is not taken")
	sim.free()
	_reset_state()


func test_sim_m06_caps_at_five_and_respects_bag_room() -> void:
	_reset_state()
	var sim := _make_sim()
	sim.aug.pos = PATH_POINT
	EconomyManager.augments = {"M06": 1}
	EconomyManager.v22_path = [[0.0, PATH_POINT]]
	for i in 7:
		_item(sim, ORE, PATH_POINT + Vector2(float(i) * 2.0, 0.0))
	sim.aug.direct_pick(_item(sim, AXE, PATH_POINT + Vector2(0.0, 200.0)), 0.0, true)
	var got := ItemManager.carried_ids.size()
	expect(got == 6, "cap: direct pick 1 + M06 5 = 6 (got %d)" % got)
	_reset_state()
	ItemManager.bag_size = 2
	sim.aug.pos = PATH_POINT
	EconomyManager.augments = {"M06": 1}
	EconomyManager.v22_path = [[0.0, PATH_POINT]]
	for i in 4:
		_item(sim, ORE, PATH_POINT + Vector2(float(i) * 2.0, 0.0))
	sim.aug.direct_pick(_item(sim, AXE, PATH_POINT + Vector2(0.0, 200.0)), 0.0, true)
	expect(ItemManager.carried_ids.size() == 2, "bag room: a 2-slot bag holds the direct pick plus one M06 pick (got %d)" % ItemManager.carried_ids.size())
	sim.free()
	_reset_state()


# ---- P03: 이동 속도 실제 호출 경로 비교 (시뮬레이터 _speed_px ↔ 제품 PlayerController.current_speed) ----

func _product_speed() -> float:
	var p := PlayerController.new()
	Engine.get_main_loop().root.add_child(p)
	var v := p.current_speed()
	p.free()
	return v


func _sim_speed(sim: Node) -> float:
	return sim.aug._speed_px()


func _check_speed(sim: Node, expected: float, label: String) -> void:
	var prod := _product_speed()
	var simv := _sim_speed(sim)
	expect(is_equal_approx(prod, expected), "%s: product %.2f == %.1f" % [label, prod, expected])
	expect(is_equal_approx(simv, expected), "%s: sim %.2f == %.1f" % [label, simv, expected])
	expect(is_equal_approx(simv, prod), "%s: sim and product paths agree" % label)


func test_speed_no_scroll_is_279_on_both_paths() -> void:
	_reset_state()
	var sim := _make_sim()
	MetaService.levels["speed"] = 3  # +45%
	EconomyManager.augments = {"speed": 1}  # +10%
	_check_speed(sim, 279.0, "no scroll")
	sim.free()
	_reset_state()


func test_speed_swift_scroll_is_459_on_both_paths() -> void:
	_reset_state()
	var sim := _make_sim()
	MetaService.levels["speed"] = 3
	EconomyManager.augments = {"speed": 1}
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	_check_speed(sim, 459.0, "swift scroll x2")
	sim.free()
	_reset_state()


func test_speed_slow_scroll_is_189_on_both_paths() -> void:
	_reset_state()
	var sim := _make_sim()
	MetaService.levels["speed"] = 3
	EconomyManager.augments = {"speed": 1}
	MagicService._apply_timed(ScrollEffects.find("speed_half"))
	_check_speed(sim, 189.0, "slow scroll x0.5")
	sim.free()
	_reset_state()


func test_speed_scroll_group_is_exclusive_and_order_invariant() -> void:
	_reset_state()
	var sim := _make_sim()
	MetaService.levels["speed"] = 3
	EconomyManager.augments = {"speed": 1}
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	MagicService._apply_timed(ScrollEffects.find("speed_half"))
	_check_speed(sim, 189.0, "x2 then x0.5 keeps only the latest in the speed group")
	sim.free()
	_reset_state()


func test_speed_scroll_order_reversed_also_keeps_only_latest() -> void:
	_reset_state()
	var sim := _make_sim()
	MetaService.levels["speed"] = 3
	EconomyManager.augments = {"speed": 1}
	MagicService._apply_timed(ScrollEffects.find("speed_half"))
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	_check_speed(sim, 459.0, "x0.5 then x2 keeps only the latest")
	sim.free()
	_reset_state()
