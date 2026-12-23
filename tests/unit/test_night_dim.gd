# 아공간 야간 밝기 곡선 (CAMP-ATMOSPHERE-01 STEP01): 구간 · 최대 어두움 · 암전 금지 · 테두리 보정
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


func test_max_darkness_matches_requested_percentage_for_each_compare_value() -> void:
	# 최대 어두움 = 밝기 감소 비율. 가장 밝은 채널이 (1 - dark) 가 돼야 한다 (B 채널은 TINT 1.0)
	for dark in NightDim.COMPARE_DARK:
		var c := NightDim.color_for(0.5, dark)
		expect(is_equal_approx(c.b, 1.0 - dark), "max darkness %.2f: blue channel is %.2f" % [dark, 1.0 - dark])
		expect(is_equal_approx(c.a, 1.0), "alpha stays opaque at %.2f" % dark)


func test_base_brightness_is_pure_white() -> void:
	expect(NightDim.color_for(0.0, 0.65).is_equal_approx(Color.WHITE), "0% is exactly white")
	expect(NightDim.color_for(1.0, 0.65).is_equal_approx(Color.WHITE), "100% is exactly white")


func test_night_color_is_cool_purple_not_black() -> void:
	var c := NightDim.color_for(0.5, 0.65)
	expect(c.b > c.g and c.b >= c.r, "night tint leans to blue-purple (cool)")
	expect(c.r > 0.0 and c.g > 0.0 and c.b > 0.0, "no channel reaches full black (complete blackout forbidden)")


func test_default_dark_is_temporary_45_percent() -> void:
	expect(is_equal_approx(NightDim.DEFAULT_MAX_DARK, 0.45), "temporary default is 45%")
	expect(NightDim.COMPARE_DARK == [0.25, 0.45, 0.65], "compare values are 25 / 45 / 65 percent")


func test_lift_cancels_current_world_tint() -> void:
	var saved := NightDim.current
	NightDim.current = Color(0.5, 0.25, 1.0)
	var c := NightDim.lift(Color(0.3, 1.0, 0.35))
	expect(is_equal_approx(c.r * NightDim.current.r, 0.3), "red outline survives the world tint")
	expect(is_equal_approx(c.g * NightDim.current.g, 1.0), "green outline survives the world tint")
	NightDim.current = saved


func test_lift_is_identity_without_dim() -> void:
	var saved := NightDim.current
	NightDim.current = Color.WHITE
	expect(NightDim.lift(Color(0.3, 1.0, 0.35)).is_equal_approx(Color(0.3, 1.0, 0.35)), "no dim: outline color unchanged")
	NightDim.current = saved


func test_light_default_is_r2_and_radius_scales_with_zoom() -> void:
	expect(NightDim.DEFAULT_LIGHT == "R2", "temporary default light range is R2")
	expect(NightDim.LIGHT_RANGES.keys().size() == 3, "three light range presets (R1, R2, R3)")
	var r := NightDim.player_radius(1.35)
	expect(is_equal_approx(r * 1.35, NightDim.LIGHT_RANGES[NightDim.light_key()]["player"]), "player radius converts screen px to world with zoom")
	expect(NightDim.LIGHT_RANGES["R1"]["player"] < NightDim.LIGHT_RANGES["R2"]["player"], "R1 radius is smaller than R2")
	expect(NightDim.LIGHT_RANGES["R2"]["player"] < NightDim.LIGHT_RANGES["R3"]["player"], "R3 radius is larger than R2")


func test_light_sprite_scale_covers_requested_radius() -> void:
	var s := NightLights.make_sprite(0.3)
	NightLights.set_circle(s, 100.0)
	expect(is_equal_approx(s.scale.x * NightLights.HALF, 100.0), "circle sprite reaches the requested radius")
	NightLights.set_rect(s, Rect2(0, 0, 96, 85), 20.0)
	expect(is_equal_approx(s.scale.x * NightLights.HALF * 2.0, 136.0), "shelf rect width is shelf width plus both margins")
	expect(is_equal_approx(s.scale.y * NightLights.HALF * 2.0, 125.0), "shelf rect height is shelf height plus both margins")
	s.free()


func test_light_strength_is_low_enough_to_avoid_blowout() -> void:
	expect(NightDim.PLAYER_STRENGTH + NightDim.SHELF_STRENGTH <= 0.7, "overlapping lights stay below full brightness")
