# SKILL-VISUAL-01: 긴급 요청 노란 점멸 외곽선 · 마법 1번 초록 외곽선 · 중첩 우선순위 (ItemView 상태 검증)
extends TestBase

var tree: SceneTree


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


# BUG-C01 (SKILL-VISUAL-01-R01): 강조가 없는 아이템은 씬 트리에 들어가도 점멸 처리 루프가 돌지 않아야 한다
func test_RQ01_initial_item_not_processing_in_tree() -> void:
	var v := _view()
	tree.root.add_child(v)
	await tree.process_frame
	expect(not v.is_processing(), "unmarked item in scene tree has no pulse loop")
	v.queue_free()
	await tree.process_frame


func test_RQ02_initial_item_phase_stays_still_in_tree() -> void:
	var v := _view()
	tree.root.add_child(v)
	await tree.process_frame
	await tree.process_frame
	expect(is_zero_approx(v._quest_t), "phase does not advance while unmarked")
	v.queue_free()
	await tree.process_frame


func test_RQ03_green_only_does_not_start_pulse() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_find_outline(true)
	await tree.process_frame
	expect(not v.is_processing(), "green-only outline has no pulse loop")
	v.queue_free()
	await tree.process_frame


func test_RQ07_quest_off_stops_loop_in_tree() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_quest_outline(true)
	await tree.process_frame
	expect(v.is_processing(), "pulse on while marked")
	v.set_quest_outline(false)
	await tree.process_frame
	expect(not v.is_processing(), "pulse off after release")
	v.queue_free()
	await tree.process_frame


func test_RQ04_quest_on_starts_loop_in_tree() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_quest_outline(true)
	await tree.process_frame
	expect(v.is_processing() and v._quest_t > 0.0, "yellow outline pulses in tree")
	v.queue_free()
	await tree.process_frame


func test_RQ05_phase_advances_while_marked() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_quest_outline(true)
	await tree.process_frame
	var before: float = v._quest_t
	await tree.process_frame
	expect(v._quest_t > before, "phase advances while marked")
	v.queue_free()
	await tree.process_frame


func test_RQ06_repeated_same_state_keeps_phase() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_quest_outline(true)
	await tree.process_frame
	await tree.process_frame
	var before: float = v._quest_t
	v.set_quest_outline(true)
	v.set_quest_outline(true)
	expect(is_equal_approx(v._quest_t, before), "same-state calls keep phase")
	v.queue_free()
	await tree.process_frame


func test_RQ08_green_returns_after_quest_end_without_loop() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_find_outline(true)
	v.set_quest_outline(true)
	await tree.process_frame
	v.set_quest_outline(false)
	await tree.process_frame
	expect(v.find_outline and not v.quest_outline, "green remains after yellow ends")
	expect(not v.is_processing(), "no loop once only green remains")
	v.queue_free()
	await tree.process_frame


func test_RQ10_repeated_toggle_leaves_consistent_state() -> void:
	var v := _view()
	tree.root.add_child(v)
	for i in 5:
		v.set_quest_outline(true)
		await tree.process_frame
		v.set_quest_outline(false)
		await tree.process_frame
	expect(not v.is_processing(), "loop off after repeated toggles")
	expect(not v.quest_outline, "flag off after repeated toggles")
	v.queue_free()
	await tree.process_frame


func test_RQ11_released_item_leaves_no_loop() -> void:
	var v := _view()
	tree.root.add_child(v)
	v.set_quest_outline(true)
	await tree.process_frame
	v.queue_free()
	await tree.process_frame
	expect(not is_instance_valid(v), "freed after scene release")


func test_RQ12_many_unmarked_items_have_no_loop() -> void:
	var counts := [8, 24, 40]
	for n in counts:
		var views: Array = []
		for i in n:
			var v := _view()
			tree.root.add_child(v)
			views.append(v)
		await tree.process_frame
		var active := 0
		for v: ItemView in views:
			if v.is_processing():
				active += 1
		expect(active == 0, "%d unmarked items: active loops = 0" % n)
		for v: ItemView in views:
			v.queue_free()
		await tree.process_frame
