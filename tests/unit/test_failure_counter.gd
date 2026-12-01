# U3 쓰러짐 횟수 (AC-16-1)
extends TestBase


# 실패 3회 게임오버 테스트는 폐기 (v1.3 FR-26 · D-06: 실패는 쓰러짐만). 횟수 세기는 test_story_gaps.gd (AC-16-1)


func test_reset_clears_count() -> void:
	var c := FailureCounter.new()
	c.add_failure()
	c.reset()
	expect(c.count == 0 and not c.is_game_over(), "reset")
