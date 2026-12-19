# SP 획득 공통 연출 합산 (UI-FEEDBACK-01-STEP-04): 0.3초 창 합산, 0 이하 무시, 개방 시 대기 합산 폐기
extends TestBase

const SCRIPT := "res://scripts/ui/sp_gain_fx.gd"


func _fx():
	return load(SCRIPT).new()


func test_zero_and_negative_are_ignored() -> void:
	var f = _fx()
	f.grant(0, Vector2.ZERO)
	f.grant(-3, Vector2.ZERO)
	expect(f.pending_amount() == 0, "zero or negative grant leaves nothing pending")
	f.free()


func test_grants_within_window_merge_into_real_total() -> void:
	var f = _fx()
	f.grant(1, Vector2(100, 200))
	f._process(0.2)
	f.grant(2, Vector2(100, 200))  # 0.3초 창 안 (슬라이딩: 마지막 획득 기준)
	f._process(0.2)
	f.grant(1, Vector2(100, 200))
	expect(f.pending_amount() == 4, "merged pending equals sum of real grants")
	f._process(0.31)
	expect(f.last_batch == 4 and f.pending_amount() == 0, "one batch with the exact total after the window")
	f.free()


func test_gap_longer_than_window_starts_new_batch() -> void:
	var f = _fx()
	f.grant(1, Vector2.ZERO)
	f._process(0.31)
	expect(f.last_batch == 1, "first batch flushed after window")
	f.grant(5, Vector2.ZERO)
	f._process(0.31)
	expect(f.last_batch == 5, "later grant forms its own batch")
	f.free()


func test_discard_pending_drops_unshown_amount() -> void:
	var f = _fx()
	f.grant(3, Vector2.ZERO)
	f.discard_pending()
	f._process(1.0)
	expect(f.last_batch == 0, "discarded pending is never shown")
	f.free()


func test_default_rise_is_product_value() -> void:
	var f = _fx()
	expect(f.rise == 20.0, "product rise is the approved 20px (comparison values are set only in temporary QA runs)")
	f.free()


func test_clamp_keeps_star_extent_inside_left_and_right_edges() -> void:
	var f = _fx()
	# 별 최외곽 약 ±75px (확대 1.12 포함)
	var left: Vector2 = f._place(Vector2(0, 300))
	var right: Vector2 = f._place(Vector2(1280, 300))
	expect(left.x - 75.0 >= 0.0, "left star extent stays on screen")
	expect(right.x + 75.0 <= 1280.0, "right star extent stays on screen")
	f.free()


func test_clear_drops_pending_without_display() -> void:
	var f = _fx()
	f.grant(4, Vector2.ZERO)
	f.clear()
	f._process(1.0)
	expect(f.pending_amount() == 0 and f.last_batch == 0, "clear removes pending batch and shows nothing")
	f.free()


func test_sp_moves_right_of_bubble_when_space_allows() -> void:
	var f = _fx()
	f.avoid_rect = Rect2(500, 340, 150, 50)
	var at: Vector2 = f._place(Vector2(575, 420))
	expect(at.x - 75.0 >= f.avoid_rect.end.x, "SP starts right of the bubble when there is room")
	f.free()


func test_sp_moves_left_when_right_side_is_blocked() -> void:
	var f = _fx()
	f.avoid_rect = Rect2(1000, 340, 200, 50)  # 오른쪽 공간 부족
	var at: Vector2 = f._place(Vector2(1100, 420))
	expect(at.x + 75.0 <= f.avoid_rect.position.x, "SP moves left when the right side has no room")
	f.free()


func test_sp_fallback_avoids_overlap_when_both_sides_blocked() -> void:
	var f = _fx()
	f.avoid_rect = Rect2(0, 340, 1280, 50)  # 좌우 모두 막힘
	var at: Vector2 = f._place(Vector2(640, 420))
	var area := Rect2(Vector2(at.x - 75.0, at.y - 40.0), Vector2(150, 60))
	expect(not area.intersects(f.avoid_rect), "fallback position does not overlap the bubble")
	expect(area.position.x >= 8.0 and area.end.x <= 1272.0, "fallback keeps the number inside the screen")
	f.free()


func test_sp_position_is_stable_for_same_inputs() -> void:
	var f = _fx()
	f.avoid_rect = Rect2(500, 340, 150, 50)
	var a: Vector2 = f._place(Vector2(575, 420))
	var b: Vector2 = f._place(Vector2(575, 420))
	expect(a == b, "same inputs give the same side (no left-right flicker)")
	f.free()
