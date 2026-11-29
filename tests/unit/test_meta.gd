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
	expect(m.can_upgrade("speed") and m.upgrade("speed"), "speed level 1 costs 5")
	expect(m.level("speed") == 1 and m.points == 15, "5 points spent")
	expect(m.upgrade("speed") and m.level("speed") == 2 and m.points == 5, "level 2 costs 10")
	expect(m.next_cost("speed") == 15, "level 3 costs 15")
	expect(not m.can_upgrade("speed"), "no points left")
	expect(not m.upgrade("dash"), "cannot upgrade without points")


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
	m.upgrade("fail_limit")
	m.upgrade("fail_limit")
	expect(m.failure_bonus() == 2, "two levels give +2 failures (got %d)" % m.failure_bonus())
	m.reset_all()


func test_find_same_unlock_and_rebirth_gold() -> void:
	var m = _meta()
	m.bank(10, randi() + 1)
	expect(not m.has_find_same(), "find-same locked at start")
	m.upgrade("find_same")
	expect(m.has_find_same(), "find-same unlocked")
	expect(m.start_gold_bonus() == 0, "no start gold bonus before rebirth")
	m.rebirth()
	m.rebirth()
	expect(m.rebirths == 2 and m.start_gold_bonus() == 100, "two rebirths give +100 start gold")


func test_meta_survives_reload() -> void:
	var m = _meta()
	m.bank(17, randi() + 1)
	m.upgrade("speed")
	m.rebirth()
	m.load_meta()
	expect(m.points == 12 and m.level("speed") == 1 and m.rebirths == 1, "points, levels, rebirths are saved")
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
