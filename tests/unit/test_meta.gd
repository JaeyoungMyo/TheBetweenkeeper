# 환생 · 스킬 v2: 포인트 적립, 레벨업 비용, 표 값 (누적 아님), 선행, 저장 후 다시 읽기
extends TestBase

var tree: SceneTree


func _meta():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_test.cfg"
	m.reset_all()
	return m


func test_upgrade_spends_points_and_raises_level() -> void:
	var m = _meta()
	m.bank(20, randi() + 1)
	_chain(m, ["sp_gain"])
	expect(m.points == 20, "bank adds points (sp_gain has no effect before the bank)")
	expect(m.can_upgrade("speed") and m.upgrade("speed"), "speed level 1 costs 4")
	expect(m.level("speed") == 1, "speed level 1")
	expect(m.upgrade("speed") and m.level("speed") == 2, "speed level 2 costs 16")
	expect(m.next_cost("speed") == 48, "level 3 costs 48")
	m.reset_all()


func test_speed_bonus_is_table_value_not_sum() -> void:
	var m = _meta()
	m.bank(100, randi() + 1)
	_chain(m, ["sp_gain"])
	m.upgrade("speed")
	expect(is_equal_approx(m.speed_bonus(), 0.15), "level 1 = +15%% (got %f)" % m.speed_bonus())
	m.upgrade("speed")
	expect(is_equal_approx(m.speed_bonus(), 0.30), "level 2 = +30%%, not 15+30 (got %f)" % m.speed_bonus())
	m.upgrade("speed")
	expect(is_equal_approx(m.speed_bonus(), 0.45), "level 3 = +45%% (got %f)" % m.speed_bonus())
	expect(m.next_cost("speed") == -1 and not m.upgrade("speed"), "speed is at max level")
	m.reset_all()


func test_dash_unlocks_and_cooldown_table() -> void:
	var m = _meta()
	m.bank(40, randi() + 1)
	expect(not m.has_dash(), "no dash before buying")
	_chain(m, ["sp_gain", "speed"])
	m.upgrade("dash")
	expect(m.has_dash() and m.dash_cooldown() == 5.0, "dash level 1 cooldown 5s (got %f)" % m.dash_cooldown())
	m.upgrade("dash")
	expect(m.dash_cooldown() == 3.0, "dash level 2 cooldown 3s (got %f)" % m.dash_cooldown())
	m.reset_all()


func test_fail_limit_skill_reduces_collapse_drop() -> void:
	var m = _meta()
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.5), "base 50%% fall when the hero collapses")
	_chain(m, ["sp_gain"])
	m.levels["fail_limit"] = 2
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.30), "level 2 gives 30%% (got %f)" % m.collapse_drop_ratio())
	m.reset_all()


func test_find_same_unlock_and_rebirth() -> void:
	var m = _meta()
	m.bank(30, randi() + 1)
	expect(not m.has_find_same(), "find-same locked at start")
	_chain(m, ["sp_gain", "speed", "pickup_skill"])
	m.upgrade("find_same")
	expect(m.has_find_same(), "find-same unlocked after pickup range")
	m.rebirth()
	m.rebirth()
	expect(m.rebirths == 2, "two rebirths counted")
	m.reset_all()


func test_meta_survives_reload() -> void:
	var m = _meta()
	m.bank(17, randi() + 1)
	_chain(m, ["sp_gain"])
	m.upgrade("speed")
	m.rebirth()
	var pts: int = m.points
	m.load_meta()
	expect(m.points == pts and m.level("speed") == 1 and m.rebirths == 1, "points, levels, rebirths are saved")
	m.reset_all()


func test_same_run_is_banked_only_once() -> void:
	var m = _meta()
	m.bank(5, 4242)
	var first: int = m.points
	m.bank(5, 4242)
	expect(m.points == first, "same run id gives points once (got %d)" % m.points)
	expect(not m.bank(2), "bank without run id gives nothing (old saves cannot be banked)")
	m.reset_all()


func test_rebirth_points_bank_into_skill_points() -> void:
	var m = _meta()
	var id := randi() + 1
	expect(m.bank(0, id, 5), "rebirth points alone are banked")
	expect(m.points == 5, "rebirth points become skill points (one currency)")
	expect(not m.bank(0, id, 5), "same run is banked only once")
	m.reset_all()


func test_sp_residual_keeps_remainder_per_run() -> void:
	var m = _meta()
	_chain(m, ["sp_gain"])
	m.levels["sp_gain"] = 1  # 10%
	# 3 SP 를 4번 정산: n = 3*10 + 이전 잔여분. 각 판마다 floor, 잔여분 저장
	var total := 0
	for i in 4:
		m.bank(3, 9000 + i)
		total += 3
	expect(m.points - total == 1 and m.sp_residual == 20, "3 SP x4 at 10%% gives 1 bonus, residual 20 (got bonus %d, residual %d)" % [m.points - total, m.sp_residual])
	m.reset_all()


func test_time_bonus_skill_is_table_seconds() -> void:
	var m = _meta()
	expect(m.quest_time_bonus() == 0.0, "no time bonus at start")
	_chain(m, ["sp_gain", "fail_limit"])
	m.levels["time_bonus"] = 1
	expect(m.quest_time_bonus() == 5.0, "level 1 = +5 seconds (got %f)" % m.quest_time_bonus())
	m.levels["time_bonus"] = 3
	expect(m.quest_time_bonus() == 15.0, "level 3 = +15 seconds, not summed (got %f)" % m.quest_time_bonus())
	m.reset_all()


func test_skill_tree_prerequisites_and_find_same_cooldown() -> void:
	var m = _meta()
	m.bank(500, randi() + 1)
	expect(not m.upgrade("find_same"), "find-same locked before pickup range")
	_chain(m, ["sp_gain", "speed", "pickup_skill"])
	expect(m.upgrade("find_same"), "find-same unlocks after pickup range")
	expect(m.find_same_cooldown() == 30.0, "level 1 = 30 s (got %f)" % m.find_same_cooldown())
	expect(m.upgrade("find_same") and m.find_same_cooldown() == 20.0, "level 2 = 20 s")
	expect(m.upgrade("find_same") and m.find_same_cooldown() == 10.0, "level 3 = 10 s")
	m.reset_all()


func test_floor_overflow_at_forty_items() -> void:
	var dm = Engine.get_main_loop().root.get_node("DungeonManager")
	var im = Engine.get_main_loop().root.get_node("ItemManager")
	dm.reset_run()
	dm.start_dungeon(1)
	im.reset_run()
	var data := load("res://data/items/potion_hp.tres")
	for i in 35:
		var it = im.create_item(data, 0)
		it.state = ItemInstance.State.INCOMING
	dm._process(0.0)
	expect(dm.flow.state != DungeonFlow.State.GAME_OVER, "35 floor items: no game over (초과만)")
	var it = im.create_item(data, 0)
	it.state = ItemInstance.State.INCOMING
	dm._process(0.0)
	expect(dm.flow.state == DungeonFlow.State.GAME_OVER, "36 floor items exceed the limit: game over")
	im.reset_run()
	dm.reset_run()


func test_floor_limit_grows_with_augment_and_skill() -> void:
	var dm = Engine.get_main_loop().root.get_node("DungeonManager")
	var eco = Engine.get_main_loop().root.get_node("EconomyManager")
	var m = _meta()
	m.reset_all()
	eco.reset_run()
	expect(dm.floor_limit() == 35, "base floor limit 35")
	eco.augments["floor_add"] = 1
	expect(dm.floor_limit() == 40, "augment once: 40")
	eco.augments["floor_add"] = 2
	expect(dm.floor_limit() == 45, "augment twice: 45")
	eco.reset_run()
	m.bank(300, randi() + 1)
	_chain(m, ["sp_gain", "fail_limit"])
	m.levels["floor_skill"] = 2
	expect(dm.floor_limit() == 35 + 10, "skill level 2: 35 + 10 = 45 (got %d)" % dm.floor_limit())
	m.reset_all()
	eco.reset_run()


func test_skill_reset_refunds_spent_points_minus_fee() -> void:
	var m = _meta()
	m.reset_all()
	m.bank(100, randi() + 1)
	var start: int = m.points
	expect(m.upgrade("sp_gain"), "root skill costs 1")
	m.upgrade("speed")
	m.upgrade("speed")
	expect(m.points == start - 21, "1 + 4 + 16 spent (got %d)" % m.points)
	expect(m.reset_skills(20) and m.level("speed") == 0, "reset clears levels")
	expect(m.points == start - 20, "refund all spent minus fee 20 (got %d)" % m.points)
	m.reset_all()
	m.bank(5, randi() + 1)
	expect(not m.reset_skills(20), "not enough points for the fee")
	m.reset_all()


## 선행 스킬을 레벨 1 로 찍어 둔 상태를 만든다 (포인트는 쓰지 않는다)
func _chain(m, ids: Array) -> void:
	for id in ids:
		m.levels[id] = 1
