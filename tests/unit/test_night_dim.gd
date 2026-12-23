# 아공간 야간 밝기 · 조명 (CAMP-ATMOSPHERE-01 STEP01~03): 진행률 곡선 · 최대 어두움 · 완전 암전 금지 · 관리인 반경 · 선반 조조명 크기
extends TestBase


func test_level_is_zero_at_start_and_after_restore() -> void:
	expect(is_equal_approx(NightDim.level(0.0), 0.0), "0% starts at base brightness")
	expect(is_equal_approx(NightDim.level(1.0), 0.0), "100% is back at base brightness")


func test_level_reaches_max_between_33_and_80_percent() -> void:
	expect(is_equal_approx(NightDim.level(0.33), 1.0), "33% is the darkest point")
	expect(is_equal_approx(NightDim.level(0.5), 1.0), "50% holds the darkest level")
	expect(is_equal_approx(NightDim.level(0.8), 1.0), "80% still holds the darkest level")


func test_level_ramps_smoothly_in_and_out() -> void:
	var a := NightDim.level(0.165)
	expect(a > 0.0 and a < 1.0, "16.5% is between base and darkest")
	var b := NightDim.level(0.9)
	expect(b > 0.0 and b < 1.0, "90% is between darkest and base")
	expect(NightDim.level(0.1) < NightDim.level(0.2), "fade-in increases with progress")
	expect(NightDim.level(0.85) > NightDim.level(0.95), "fade-out decreases with progress")


func test_level_clamps_out_of_range_progress() -> void:
	expect(is_equal_approx(NightDim.level(-0.5), 0.0), "negative progress clamps to base")
	expect(is_equal_approx(NightDim.level(1.5), 0.0), "progress over 1 clamps to base")


func test_dark_for_follows_level_and_maximum() -> void:
	for dark in NightDim.COMPARE_DARK:
		expect(is_equal_approx(NightDim.dark_for(0.5, dark), dark), "max darkness %.2f is reached in the hold" % dark)
		expect(is_equal_approx(NightDim.dark_for(0.0, dark), 0.0), "0%% is base at darkness %.2f" % dark)
		expect(is_equal_approx(NightDim.dark_for(1.0, dark), 0.0), "100%% is base at darkness %.2f" % dark)
	expect(NightDim.dark_for(0.9, 0.65) < NightDim.dark_for(0.5, 0.65), "dark decreases toward the end of rest")


func test_default_dark_is_65_percent_for_step03() -> void:
	expect(is_equal_approx(NightDim.DEFAULT_MAX_DARK, 0.65), "STEP03 priority value is 65%")
	expect(NightDim.COMPARE_DARK == [0.25, 0.45, 0.65], "compare values are 25 / 45 / 65 percent")
	expect(NightDim.MAX_ALLOWED_DARK < 1.0, "full blackout is not allowed by the clamp")


func test_night_color_is_cool_and_never_black() -> void:
	var c := NightDim.NIGHT_RATIO
	expect(c.b > c.g and c.b >= c.r, "night colour leans to blue-purple (cool)")
	expect(c.r > 0.0 and c.g > 0.0 and c.b > 0.0, "no channel is zero, so the cover never reaches full black")


func test_player_radius_table_is_six_steps_from_90_to_330() -> void:
	expect(NightDim.LIGHT_RADII == [90.0, 130.0, 180.0, 230.0, 280.0, 330.0], "six radii: 90 / 130 / 180 / 230 / 280 / 330 px")
	expect(NightDim.MAX_LIGHT_LEVEL == 5, "max skill level is 5")
	expect(is_equal_approx(NightDim.radius_for_level(0), 90.0), "level 0 (not bought) is 90px")
	expect(is_equal_approx(NightDim.radius_for_level(5), 330.0), "level 5 is 330px")
	expect(is_equal_approx(NightDim.radius_for_level(9), 330.0), "levels above max clamp to 330px")
	expect(is_equal_approx(NightDim.radius_for_level(-2), 90.0), "negative levels clamp to 90px")


func test_player_radius_follows_magic_light_level_when_registered() -> void:
	var meta: Node = Engine.get_main_loop().root.get_node("MetaService")
	var saved: Dictionary = meta.levels.duplicate()
	meta.levels.erase(NightDim.LIGHT_SKILL_ID)
	expect(NightDim.skill_level() == 0, "unregistered or unbought skill reads level 0")
	expect(is_equal_approx(NightDim.player_radius_px(), 90.0), "without a level the radius is 90px")
	meta.levels[NightDim.LIGHT_SKILL_ID] = 3
	expect(NightDim.skill_level() == 3, "skill level is read from MetaService")
	expect(is_equal_approx(NightDim.player_radius_px(), 230.0), "level 3 gives 230px")
	meta.levels = saved


func test_shelf_margin_is_separate_temporary_30px() -> void:
	expect(is_equal_approx(NightDim.SHELF_MARGIN_PX, 30.0), "shelf outer margin is the temporary 30px")


func test_light_sprite_scale_covers_requested_radius() -> void:
	var s := NightLights.make_sprite()
	NightLights.set_circle(s, 100.0)
	expect(is_equal_approx(s.scale.x * NightLights.HALF, 100.0), "circle sprite reaches the requested radius")
	NightLights.set_rect(s, Rect2(0, 0, 96, 85), 20.0)
	expect(is_equal_approx(s.scale.x * NightLights.HALF * 2.0, 136.0), "shelf rect width is shelf width plus both margins")
	expect(is_equal_approx(s.scale.y * NightLights.HALF * 2.0, 125.0), "shelf rect height is shelf height plus both margins")
	s.free()
