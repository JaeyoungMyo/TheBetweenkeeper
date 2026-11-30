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
	m.upgrade("speed")
	m.upgrade("speed")
	m.upgrade("speed")
	expect(is_equal_approx(m.speed_bonus(), 0.3), "3 levels give +30%% (got %f)" % m.speed_bonus())
	expect(m.next_cost("speed") == -1 and not m.upgrade("speed"), "speed is at max level")


func test_dash_unlocks_and_cooldown_drops_at_level_two() -> void:
	var m = _meta()
	m.bank(30, randi() + 1)
	expect(not m.has_dash(), "no dash before buying")
	m.upgrade("dash")
	expect(m.has_dash() and m.dash_cooldown() == 4.0, "dash level 1 cooldown 4s")
	m.upgrade("dash")
	expect(m.dash_cooldown() == 2.5, "dash level 2 cooldown 2.5s")


func test_failure_skill_raises_the_limit() -> void:
	var m = _meta()
	expect(m.failure_bonus() == 0, "no extra failures at start")
	m.bank(60, randi() + 1)
	m.upgrade("speed")
	m.upgrade("fail_limit")
	m.upgrade("fail_limit")
	expect(m.failure_bonus() == 2, "two levels give +2 failures (got %d)" % m.failure_bonus())
	m.reset_all()


func test_find_same_unlock_and_rebirth() -> void:
	var m = _meta()
	m.bank(30, randi() + 1)
	expect(not m.has_find_same(), "find-same locked at start")
	m.upgrade("dash")
	m.upgrade("find_same")
	expect(m.has_find_same(), "find-same unlocked")
	m.rebirth()
	m.rebirth()
	expect(m.rebirths == 2, "two rebirths counted")


func test_meta_survives_reload() -> void:
	var m = _meta()
	m.bank(17, randi() + 1)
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


func test_time_bonus_skill_adds_three_seconds_per_level() -> void:
	var m = _meta()
	expect(m.quest_time_bonus() == 0.0, "no time bonus at start")
	m.bank(100, randi() + 1)
	m.upgrade("speed")
	m.upgrade("fail_limit")
	m.upgrade("time_bonus")
	m.upgrade("time_bonus")
	expect(m.quest_time_bonus() == 6.0, "level 2 gives +6 seconds")
	m.reset_all()


func test_skill_tree_prerequisites_and_find_same_cooldown() -> void:
	var m = _meta()
	m.bank(500, randi() + 1)
	expect(not m.can_upgrade("find_same_cd"), "cooldown skill locked before find-same")
	expect(not m.upgrade("find_same"), "find-same locked before dash")
	m.upgrade("dash")
	expect(m.upgrade("find_same") and m.upgrade("find_same_cd"), "chain unlocks after dash and find-same")
	expect(m.find_same_cooldown() == 30.0, "40 - 10 = 30 s after one cut (got %f)" % m.find_same_cooldown())
	m.upgrade("find_same_cd")
	m.upgrade("find_same_cd")
	expect(m.find_same_cooldown() == 5.0 or m.find_same_cooldown() == 10.0, "cooldown cut stops at minimum (got %f)" % m.find_same_cooldown())
	m.reset_all()

