# 스킬창 레벨 보석 배치: 최대 확대 (선택 1.08 · 습득 펄스 1.12 · 보석 펄스 1.2) 에서도 보석 윗변과 노드 본체 사이 최소 여백 확보
extends TestBase

const BookNode := preload("res://scripts/ui/skill_book_node.gd")


func test_gem_clears_body_at_worst_case_scale_for_normal_and_start_nodes() -> void:
	for d in [64.0, 88.0]:
		var top: float = BookNode.gem_center_offset(d) - BookNode.GEM_SIZE.y * 0.5 * BookNode.GEM_SCALE
		var reach: float = BookNode.body_reach(d)
		expect(top - reach >= -0.001, "diameter %s: gem top %.2f must not sink into worst-case body reach %.2f" % [d, top, reach])


func test_selected_only_state_also_clears() -> void:
	var d := 64.0
	# 평상시 보석 (펄스 없음, 1.0) 과 선택 상태 링 (1.08) 사이 여백
	var top: float = BookNode.gem_center_offset(d) - BookNode.GEM_SIZE.y * 0.5
	var selected_reach: float = (d * 0.5 * BookNode.SEL_OUTER + BookNode.SEL_DIAMOND) * BookNode.SELECT_SCALE
	expect(top - selected_reach >= 2.5, "selected 64px node keeps >= 2.5px steady gap (got %.2f)" % (top - selected_reach))


func test_gem_offset_is_fixed_and_matches_expected_64px_value() -> void:
	expect(absf(BookNode.gem_center_offset(64.0) - 53.97) < 0.01, "64px gem center offset 53.97 (got %.2f)" % BookNode.gem_center_offset(64.0))
