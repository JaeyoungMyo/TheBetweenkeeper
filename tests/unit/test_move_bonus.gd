# 2단계: 이동 보너스 합산 +80% 상한, 대시 제외, 경쾌한 발걸음 · 신속한 배달 · 정리의 달인 조건
extends TestBase

var tree: SceneTree


func _meta():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_move_test.cfg"
	m.reset_all()
	return m


func test_speed_skill_and_sources_add_then_cap_at_eighty() -> void:
	var m = _meta()
	m.levels["speed"] = 3  # +45%
	m.levels["light_step"] = 2  # +20% (대시 직후)
	m.levels["swift_delivery"] = 3  # +30% (긴급 요청 중)
	var ctx := {"dash_recent": true, "quest": true, "sort_fast": false}
	expect(is_equal_approx(m.move_bonus(ctx), 0.8), "45 + 20 + 30 = 95 is capped at 80%% (got %f)" % m.move_bonus(ctx))
	expect(is_equal_approx(m.move_bonus({}), 0.45), "without sources only the speed skill (got %f)" % m.move_bonus({}))
	expect(is_equal_approx(m.move_bonus({"quest": true}), 0.75), "quest adds swift only (got %f)" % m.move_bonus({"quest": true}))
	m.levels["sort_master"] = 1
	expect(is_equal_approx(m.move_bonus({"sort_fast": true}), 0.55), "sort master level 1 adds 10%% (got %f)" % m.move_bonus({"sort_fast": true}))
	m.reset_all()


func test_light_step_duration_by_level() -> void:
	var m = _meta()
	m.levels["light_step"] = 1
	expect(m.light_step_seconds() == 2.0, "level 1 lasts 2 s")
	m.levels["light_step"] = 2
	expect(m.light_step_seconds() == 3.0, "level 2 lasts 3 s")
	m.reset_all()


func test_light_step_only_counts_right_after_dash() -> void:
	var m = _meta()
	m.levels["light_step"] = 1
	expect(is_equal_approx(m.move_bonus({"dash_recent": false}), 0.0), "no bonus when not dashing recently")
	expect(is_equal_approx(m.move_bonus({"dash_recent": true}), 0.2), "+20%% right after dash (got %f)" % m.move_bonus({"dash_recent": true}))
	m.reset_all()
