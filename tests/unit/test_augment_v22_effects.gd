# 증강 V2.2 기동 계열 효과 (M01 빈손의 자유, M03 도움닫기) 와 구현 목록 검사
extends TestBase


func test_m01_bonus_only_when_bag_empty() -> void:
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["M01"], {"carried_count": 0}), 0.25), "M01 +25% when empty")
	expect(AugmentV22Effects.move_bonus(["M01"], {"carried_count": 1}) == 0.0, "M01 off when carrying")


func test_m01_absent_gives_no_bonus() -> void:
	expect(AugmentV22Effects.move_bonus([], {"carried_count": 0}) == 0.0, "no card, no bonus")


func test_m03_pickup_after_two_seconds_of_walking() -> void:
	expect(is_equal_approx(AugmentV22Effects.pickup_bonus(["M03"], {"walk_sec": 2.0}), 0.5), "M03 +50% at 2s")
	expect(AugmentV22Effects.pickup_bonus(["M03"], {"walk_sec": 1.9}) == 0.0, "M03 off before 2s")


func test_unimplemented_cards_have_no_effect_yet() -> void:
	expect(AugmentV22Effects.is_implemented("M01"), "M01 implemented")
	expect(AugmentV22Effects.is_implemented("M03"), "M03 implemented")
	expect(not AugmentV22Effects.is_implemented("M02"), "M02 not implemented yet")
	expect(AugmentV22Effects.move_bonus(["M02"], {"carried_count": 0}) == 0.0, "unimplemented M02 adds nothing")
