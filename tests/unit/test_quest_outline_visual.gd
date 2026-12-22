# SKILL-VISUAL-01: 긴급 요청 노란 점멸 외곽선 · 마법 1번 초록 외곽선 · 중첩 우선순위 (ItemView 상태 검증)
extends TestBase


func _view() -> ItemView:
	return ItemView.new()


func test_quest_outline_off_by_default() -> void:
	var v := _view()
	expect(not v.quest_outline, "quest outline starts off")
	expect(not v.is_processing(), "no per-frame work while off")
	v.free()


func test_quest_outline_on_starts_pulse_loop_and_off_stops_it() -> void:
	var v := _view()
	v.set_quest_outline(true)
	expect(v.quest_outline, "quest outline on")
	expect(v.is_processing(), "pulse runs while on")
	v.set_quest_outline(false)
	expect(not v.quest_outline, "quest outline off")
	expect(not v.is_processing(), "pulse loop stops when off (no leftover work)")
	v.free()


func test_quest_outline_does_not_tint_item_body() -> void:
	var v := _view()
	v.set_quest_outline(true)
	v._process(0.3)
	expect(v.modulate == Color.WHITE, "item body color untouched by quest outline")
	v.free()


func test_repeated_on_does_not_reset_pulse_phase() -> void:
	# 매 프레임 같은 값으로 다시 맞춰도 점멸 위상이 0 으로 돌아가지 않아야 한다
	var v := _view()
	v.set_quest_outline(true)
	v._process(0.4)
	var phase: float = v._quest_t
	v.set_quest_outline(true)
	expect(is_equal_approx(v._quest_t, phase), "same-state call keeps pulse phase")
	v.free()


func test_quest_toggle_restarts_phase_once() -> void:
	var v := _view()
	v.set_quest_outline(true)
	v._process(0.9)
	v.set_quest_outline(false)
	v.set_quest_outline(true)
	expect(is_zero_approx(v._quest_t), "new quest starts from phase 0")
	v.free()


func test_find_outline_independent_of_quest_outline() -> void:
	# P04: 마법 1번 초록은 상태값으로 남아 있고, 긴급 요청이 끝나면 다시 보인다
	var v := _view()
	v.set_find_outline(true)
	v.set_quest_outline(true)
	expect(v.find_outline and v.quest_outline, "both flags can coexist")
	v.set_quest_outline(false)
	expect(v.find_outline, "green outline survives quest end")
	v.free()


func test_pulse_constants_match_spec() -> void:
	# 점멸 주기 1.2초 (초기값). 가장 어두운 순간에도 사라지지 않도록 밝기 하한이 0 보다 크다
	expect(is_equal_approx(ItemView.QUEST_PULSE_SEC, 1.2), "pulse period initial value is 1.2s")
	expect(ItemView.QUEST_PULSE_MIN > 0.0 and ItemView.QUEST_PULSE_MIN < 1.0, "pulse floor is soft, not zero")
