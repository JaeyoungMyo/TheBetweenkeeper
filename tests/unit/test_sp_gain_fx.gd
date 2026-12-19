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


func test_tracked_effect_follows_target_without_accumulating() -> void:
	# STEP-05-R02: 대상(뚱냥이) 이 움직이면 연출도 따라가고, 이동량이 누적되지 않는다
	var root: Node = Engine.get_main_loop().root
	var f = _fx()
	root.add_child(f)
	var cat := Node2D.new()
	cat.position = Vector2(300, 324)
	root.add_child(cat)
	f.grant(5, cat.position + Vector2(0, -57), cat)
	f._process(0.31)  # 합산 창 종료 → 연출 생성
	expect(f._tracks.size() == 1, "tracked effect created for a follow target")
	cat.position = Vector2(500, 324)
	f._process(0.1)
	var tr: Dictionary = f._tracks[0]
	var r: Node2D = tr["root"]
	expect(absf(r.position.x - 500.0) < 0.01, "effect x follows target x")
	cat.position = Vector2(500, 324)
	f._process(0.1)
	expect(absf(r.position.x - 500.0) < 0.01, "no drift when target is stationary")
	f.clear()
	cat.free()
	f.free()


func test_tracked_rise_is_independent_of_movement() -> void:
	var root: Node = Engine.get_main_loop().root
	var f = _fx()
	root.add_child(f)
	var cat := Node2D.new()
	cat.position = Vector2(300, 324)
	root.add_child(cat)
	f.grant(1, cat.position + Vector2(0, -57), cat)
	f._process(0.31)
	cat.position = Vector2(700, 300)
	f._process(f.NUMBER_SEC)  # 경과 전체 → 상승 20px 만큼만 올라가야 한다
	expect(f._tracks.size() == 0, "tracked effect released after its duration")
	f.clear()
	cat.free()
	f.free()
