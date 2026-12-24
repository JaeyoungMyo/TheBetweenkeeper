# 2단계: 이동 보너스 합산 (상한 없음), 대시 제외, 경쾌한 발걸음 · 신속한 배달 · 정리의 달인 조건
extends TestBase

var tree: SceneTree


func _meta():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_move_test.cfg"
	m.reset_all()
	return m


func test_speed_skill_and_sources_add_without_cap() -> void:
	var m = _meta()
	m.levels["speed"] = 3  # +45%
	m.levels["light_step"] = 2  # +20% (대시 직후)
	m.levels["swift_delivery"] = 3  # +30% (긴급 요청 중)
	var ctx := {"dash_recent": true, "quest": true, "sort_fast": false}
	expect(is_equal_approx(m.move_bonus(ctx), 0.95), "45 + 20 + 30 = 95 is not capped (got %f)" % m.move_bonus(ctx))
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


func test_scroll_speed_is_additive_with_skill_and_augment() -> void:
	# DEC-02: 주문서 기여분 = 배율 - 1 을 다른 효과와 합산한다 (곱셈 금지). 기본 180, 스킬 +45%, 증강 +10%
	expect(is_equal_approx(PlayerController.compose_speed(180.0, 0.1, 0.45, 2.0), 459.0), "speed x2 adds +1.0 (459)")
	expect(is_equal_approx(PlayerController.compose_speed(180.0, 0.1, 0.45, 0.5), 189.0), "speed half adds -0.5 (189)")
	expect(is_equal_approx(PlayerController.compose_speed(180.0, 0.1, 0.45, 1.0), 279.0), "no scroll (279)")


func test_v22_move_bonus_has_no_cap() -> void:
	# DEC-05: 증강 이동 증가량 상한 제거. 실제 동시 발동 가능한 조합 (M02 · M05 · D05)
	var v := AugmentV22Effects.move_bonus(["M02", "M05", "D05"], {"m02_active": true, "m05_active": true, "d05_active": true})
	expect(is_equal_approx(v, 1.05), "0.2 + 0.4 + 0.45 = 1.05 uncapped (got %f)" % v)
