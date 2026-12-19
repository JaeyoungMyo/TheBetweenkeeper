# 관리인 말풍선 공통 컴포넌트 (UI-FEEDBACK-01-STEP-02): 수명 1.5초, 중복 무시, 교체, 막기, 경계 보정
extends TestBase

const SCRIPT := "res://scripts/ui/keeper_bubble.gd"


func _bubble():
	return load(SCRIPT).new()


func test_empty_text_is_ignored() -> void:
	var b = _bubble()
	expect(b.say("   ", Vector2(300, 400)) == false, "blank text is not shown")
	expect(b.is_showing() == false, "nothing visible after blank text")
	b.free()


func test_lifetime_is_one_point_five_seconds() -> void:
	var b = _bubble()
	b.say("아직 준비 중이다냥!", Vector2(300, 400))
	b._process(1.2)
	expect(b.is_showing(), "still visible before 1.5s")
	b._process(0.31)
	expect(b.is_showing() == false, "hidden after 1.5s total lifetime")
	b.free()


func test_same_text_repeat_does_not_extend_lifetime() -> void:
	var b = _bubble()
	b.say("주울 게 없다냥!", Vector2(300, 400))
	b._process(1.0)
	var again: bool = b.say("주울 게 없다냥!", Vector2(300, 400))
	expect(again == false, "repeat of the visible text is ignored")
	b._process(0.6)
	expect(b.is_showing() == false, "repeat does not push the end past 1.5s")
	b.free()


func test_different_text_replaces_and_restarts_life() -> void:
	var b = _bubble()
	b.say("너무 멀다냥!", Vector2(300, 400))
	b._process(1.2)
	var ok: bool = b.say("빈손이다냥!", Vector2(300, 400))
	expect(ok and b.current_text == "빈손이다냥!", "different text replaces the current one")
	b._process(1.2)
	expect(b.is_showing(), "replacement gets a full new lifetime")
	b.free()


func test_only_one_bubble_text_at_a_time() -> void:
	var b = _bubble()
	b.say("뭔가 달라졌다냥!", Vector2(300, 400))
	b.say("넣을 곳이 없다냥!", Vector2(300, 400))
	expect(b.current_text == "넣을 곳이 없다냥!", "latest call wins, single bubble state")
	b.free()


func test_suppressed_blocks_and_clears() -> void:
	var b = _bubble()
	b.say("정리할 게 없다냥!", Vector2(300, 400))
	b.set_suppressed(true)
	expect(b.is_showing() == false, "opening the bag removes the visible bubble at once")
	expect(b.say("앗! 용사가 쓰러졌다냥!", Vector2(300, 400)) == false, "no new bubble while suppressed")
	b.set_suppressed(false)
	expect(b.say("앗! 용사가 쓰러졌다냥!", Vector2(300, 400)), "bubble allowed again after suppression ends")
	b.free()


func test_clear_removes_bubble() -> void:
	var b = _bubble()
	b.say("더는 못 들겠다냥!", Vector2(300, 400))
	b.clear()
	expect(b.is_showing() == false and b.current_text == "", "clear resets state")
	b.free()


func test_fade_in_and_out_alpha() -> void:
	var b = _bubble()
	b.say("빈손이다냥!", Vector2(300, 400))
	b._process(0.05)
	expect(b.modulate.a < 1.0 and b.modulate.a > 0.0, "fade-in starts below full opacity")
	b._process(0.5)
	expect(is_equal_approx(b.modulate.a, 1.0), "full opacity during hold")
	b._process(0.9)
	expect(b.modulate.a < 1.0, "fade-out begins near the end")
	b.free()


func test_top_edge_places_bubble_below_head() -> void:
	var b = _bubble()
	b.say("아직 준비 중이다냥!", Vector2(640, 60))
	expect(b._below, "head near the top puts bubble under the character")
	expect(b._panel.position.y > 60.0, "bubble panel sits below the head point")
	b.free()


func test_normal_height_places_bubble_above_head() -> void:
	var b = _bubble()
	b.say("아직 준비 중이다냥!", Vector2(640, 400))
	expect(b._below == false and b._panel.position.y + b._panel.size.y < 400.0, "bubble panel sits above the head point")
	b.free()


func test_left_and_right_edges_are_clamped_to_screen() -> void:
	var b = _bubble()
	b.say("아직 준비 중이다냥!", Vector2(2, 400))
	expect(b._panel.position.x >= b.SCREEN_MARGIN, "left edge kept inside the screen")
	b.say("아직 준비 중이다냥!", Vector2(1278, 400))
	expect(b._panel.position.x + b._panel.size.x <= b.VIEW.x - b.SCREEN_MARGIN + 0.5, "right edge kept inside the screen")
	b.free()


func test_long_text_width_never_exceeds_max() -> void:
	var b = _bubble()
	var long := "길고 긴 문장이라서 한 줄에 다 들어가지 않아 자동으로 줄바꿈이 되어야 하는 검수용 문구입니다. 여러 줄로 나뉘어도 패널 너비는 최대 240을 넘지 않습니다."
	b.say(long, Vector2(640, 400))
	expect(b._panel.size.x <= b.MAX_WIDTH + 0.5, "panel width capped at 240px")
	expect(b._panel.size.y > 40.0, "long text grows the height instead of the width")
	b.free()


func test_tail_follows_head_direction_when_clamped() -> void:
	var b = _bubble()
	b.say("빈손이다냥!", Vector2(4, 400))
	var tail_center: float = b._tail.position.x + b.TAIL_SIZE.x * 0.5
	expect(tail_center >= b._panel.position.x, "tail stays attached to the panel when the head is near the edge")
	b.free()


func test_bottom_placement_uses_feet_not_head() -> void:
	var b = _bubble()
	b.say("주울 게 없다냥!", Vector2(640, 60), 250.0)
	expect(b._below, "near top the bubble goes under the character")
	expect(b._panel.position.y >= 250.0, "bottom bubble starts below the feet point, not over the body")
	var tail_tip: float = b._tail.position.y
	expect(absf(tail_tip - 250.0 - b.GAP) <= 3.0, "flipped tail tip sits GAP below the feet")
	b.free()


func test_top_placement_gap_is_within_target() -> void:
	var b = _bubble()
	b.say("아직 준비 중이다냥!", Vector2(640, 420))
	var tip: float = b._tail.position.y + b.TAIL_SIZE.y
	var gap: float = 420.0 - tip
	expect(gap >= 4.0 and gap <= 8.0, "tail tip to head top gap is 4-8px")
	b.free()


func test_bubble_layer_is_above_sp_effect() -> void:
	# SP 연출 루트는 z_index 22 (sp_gain_fx.gd _spawn). 말풍선은 항상 그 위 레이어 (STEP-02-R02)
	var b = _bubble()
	expect(b.z_index > 22, "bubble z_index is above the SP effect layer")
	b.free()


func test_bubble_does_not_move_sp_position() -> void:
	# 말풍선 등장 · 종료와 무관하게 SP 기본 위치는 같다 (좌우 회피 폐기)
	var fx = load("res://scripts/ui/sp_gain_fx.gd").new()
	var before: Vector2 = fx._place(Vector2(640, 420))
	var b = _bubble()
	b.say("정리할 게 없다냥!", Vector2(640, 420), 510.0)
	var during: Vector2 = fx._place(Vector2(640, 420))
	b.clear()
	var after: Vector2 = fx._place(Vector2(640, 420))
	expect(before == during and during == after, "SP position is unchanged by bubble show and hide")
	b.free()
	fx.free()
