# 스킬창 레벨 보석 배치: 최대 확대 (선택 1.08 · 습득 펄스 1.12 · 보석 펄스 1.2) 에서도 보석 윗변과 노드 본체 사이 최소 여백 확보
extends TestBase

const BookNode := preload("res://scripts/ui/skill_book_node.gd")


## 보석은 노드 본체와 같이 확대되므로, 확대 배율과 상관없이 선택 링 아랫 마름모와의 간격 (GEM_GAP) 만 본다
func test_gem_clears_selection_ring_for_normal_and_start_nodes() -> void:
	for d in [64.0, 88.0]:
		var top: float = BookNode.gem_center_offset(d) - BookNode.GEM_SIZE.y * 0.5
		var ring: float = d * 0.5 * BookNode.SEL_OUTER + BookNode.SEL_DIAMOND
		expect(absf((top - ring) - BookNode.GEM_GAP) < 0.001, "diameter %s: gap to selection ring is %.2f (want %.2f)" % [d, top - ring, BookNode.GEM_GAP])


func test_gem_offset_is_fixed_and_matches_expected_64px_value() -> void:
	expect(absf(BookNode.gem_center_offset(64.0) - 49.76) < 0.01, "64px gem center offset 49.76 (got %.2f)" % BookNode.gem_center_offset(64.0))
