# 환생 · 스킬: 포인트 적립, 레벨업 비용, 효과 값, 저장 후 다시 읽기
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
	_chain(m, ["sp_gain"])  # 트리 루트 (획득 SP 증가) 를 먼저 찍은 상태
	expect(m.points == 20, "bank adds points")
	expect(m.can_upgrade("speed") and m.upgrade("speed"), "speed level 1 costs 4")
	expect(m.level("speed") == 1 and m.points == 16, "4 points spent")
	expect(m.upgrade("speed") and m.level("speed") == 2 and m.points == 8, "level 2 costs 8")
	expect(m.next_cost("speed") == 12, "level 3 costs 12")
	expect(not m.can_upgrade("speed"), "not enough points for level 3")
	expect(m.upgrade("dash") and m.points == 0, "dash level 1 costs 8 (exactly the rest)")


func test_speed_bonus_and_max_level() -> void:
	var m = _meta()
	m.bank(30, randi() + 1)
	_chain(m, ["sp_gain"])
	m.upgrade("speed")
	m.upgrade("speed")
	m.upgrade("speed")
	expect(is_equal_approx(m.speed_bonus(), 0.6), "3 levels give +60%% (0.2 per level, got %f)" % m.speed_bonus())
	expect(m.next_cost("speed") == -1 and not m.upgrade("speed"), "speed is at max level")


func test_dash_unlocks_and_cooldown_drops_at_level_two() -> void:
	var m = _meta()
	m.bank(30, randi() + 1)
	expect(not m.has_dash(), "no dash before buying")
	_chain(m, ["sp_gain", "speed"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("dash")
	expect(m.has_dash() and m.dash_cooldown() == 4.0, "dash level 1 cooldown 4s")
	m.upgrade("dash")
	expect(m.dash_cooldown() == 2.5, "dash level 2 cooldown 2.5s")


func test_fail_limit_skill_reduces_collapse_drop() -> void:
	var m = _meta()
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.5), "base 50% fall when the hero collapses")
	m.bank(60, randi() + 1)
	_chain(m, ["sp_gain"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("speed")
	m.upgrade("fail_limit")
	m.upgrade("fail_limit")
	expect(is_equal_approx(m.collapse_drop_ratio(), 0.36), "two levels give 36%% (got %f)" % m.collapse_drop_ratio())
	m.reset_all()


func test_find_same_unlock_and_rebirth() -> void:
	var m = _meta()
	m.bank(30, randi() + 1)
	expect(not m.has_find_same(), "find-same locked at start")
	_chain(m, ["sp_gain", "speed", "dash"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("dash")
	m.upgrade("find_same")
	expect(m.has_find_same(), "find-same unlocked")
	m.rebirth()
	m.rebirth()
	expect(m.rebirths == 2, "two rebirths counted")


func test_meta_survives_reload() -> void:
	var m = _meta()
	m.bank(17, randi() + 1)
	_chain(m, ["sp_gain"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("speed")
	m.rebirth()
	m.load_meta()
	expect(m.points == 13 and m.level("speed") == 1 and m.rebirths == 1, "points, levels, rebirths are saved")
	m.reset_all()


func test_same_run_is_banked_only_once() -> void:
	var m = _meta()
	m.bank(5, 4242)
	m.bank(5, 4242)
	expect(m.points == 5, "same run id gives points once (got %d)" % m.points)
	m.bank(3, 4243)
	expect(m.points == 8, "a different run id gives points again")
	expect(not m.bank(2), "bank without run id gives nothing (old saves cannot be banked)")
	expect(m.points == 8, "points unchanged without run id (got %d)" % m.points)
	m.reset_all()


func test_rebirth_points_bank_into_skill_points() -> void:
	var m = _meta()
	var id := randi() + 1
	expect(m.bank(0, id, 5), "rebirth points alone are banked")
	expect(m.points == 5, "rebirth points become skill points (one currency)")
	expect(not m.bank(0, id, 5), "same run is banked only once")
	m.reset_all()


func test_time_bonus_skill_adds_seconds_per_level() -> void:
	var m = _meta()
	expect(m.quest_time_bonus() == 0.0, "no time bonus at start")
	m.bank(100, randi() + 1)
	_chain(m, ["sp_gain", "fail_limit"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("speed")
	m.upgrade("fail_limit")
	m.upgrade("time_bonus")
	m.upgrade("time_bonus")
	expect(m.quest_time_bonus() == 10.0, "level 2 gives +10 seconds (5 per level)")
	m.reset_all()


func test_skill_tree_prerequisites_and_find_same_cooldown() -> void:
	var m = _meta()
	m.bank(500, randi() + 1)
	expect(not m.upgrade("find_same"), "find-same locked before dash")
	_chain(m, ["sp_gain", "speed"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("dash")
	expect(m.upgrade("find_same"), "find-same unlocks after dash")
	expect(m.find_same_cooldown() == 40.0, "level 1 = 40 s (got %f)" % m.find_same_cooldown())
	expect(m.upgrade("find_same") and m.find_same_cooldown() == 30.0, "level 2 = 30 s")
	expect(m.upgrade("find_same") and m.find_same_cooldown() == 20.0, "level 3 = 20 s")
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
	_chain(m, ["sp_gain", "fail_limit", "time_bonus"])  # 선행 스킬을 찍은 상태 (트리 루트부터)
	m.upgrade("floor_skill")
	m.upgrade("floor_skill")
	expect(dm.floor_limit() == 55, "skill level 2: 35 + 20 = 55 (got %d)" % dm.floor_limit())
	m.reset_all()
	eco.reset_run()



func test_skill_reset_refunds_spent_points_minus_fee() -> void:
	var m = _meta()
	m.reset_all()
	m.bank(100, randi() + 1)
	expect(m.upgrade("sp_gain"), "root skill costs 1")
	m.upgrade("speed")
	m.upgrade("speed")
	expect(m.points == 87, "1 + 4 + 8 spent, 87 left (got %d)" % m.points)
	expect(m.reset_skills(20) and m.level("speed") == 0 and m.points == 80, "reset: refund 13, fee 20 -> 80 (got %d)" % m.points)
	m.reset_all()
	m.bank(5, randi() + 1)
	expect(not m.reset_skills(20), "not enough points for the fee")
	m.reset_all()


## 선행 스킬을 레벨 1 로 찍어 둔 상태를 만든다 (포인트는 쓰지 않는다). 트리: 획득 SP 증가 → 이동 속도 → 대시 → 같은 아이템 찾기 ...
func _chain(m, ids: Array) -> void:
	for id in ids:
		m.levels[id] = 1
