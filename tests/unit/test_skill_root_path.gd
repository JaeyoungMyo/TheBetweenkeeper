# 뿌리 곡선 경로 (SKILL-TREE-01-UI-FIX-02): 같은 입력은 같은 경로, 양 끝은 노드 가장자리, 호 길이 구간 정확
extends TestBase

const PanelScript := preload("res://scripts/ui/skill_panel.gd")


func test_path_is_deterministic_and_ends_at_node_edges() -> void:
	var a := Vector2(0, 0)
	var b := Vector2(0, -338)
	var p1: PackedVector2Array = PanelScript.link_path(a, b, 88.0, 64.0)
	var p2: PackedVector2Array = PanelScript.link_path(a, b, 88.0, 64.0)
	expect(p1 == p2, "same input gives the same path")
	expect(absf(p1[0].distance_to(a) - 48.0) < 0.5, "starts at the parent edge (got %.2f)" % p1[0].distance_to(a))
	expect(absf(p1[p1.size() - 1].distance_to(b) - 36.0) < 0.5, "ends at the child edge (got %.2f)" % p1[p1.size() - 1].distance_to(b))


func test_path_bows_outward_from_the_root() -> void:
	# 중앙 (원점) 에서 바깥으로 뻗는 가지: 가운데 점이 직선보다 바깥 (원점에서 더 멀다)
	var a := Vector2(0, 0)
	var b := Vector2(0, -338)
	var p: PackedVector2Array = PanelScript.link_path(a, b, 88.0, 64.0)
	var mid := p[p.size() / 2]
	var straight_mid := (p[0] + p[p.size() - 1]) * 0.5
	expect(mid.distance_to(Vector2.ZERO) > straight_mid.distance_to(Vector2.ZERO) - 0.001, "the middle bows away from the root")
	expect(mid.distance_to(straight_mid) > 5.0, "the path is actually curved (bend %.2f)" % mid.distance_to(straight_mid))


func test_arc_slice_takes_the_length_fraction() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10)])
	var half: PackedVector2Array = PanelScript.arc_slice(line, 0.0, 0.5)
	# 전체 길이 20 의 절반 = 10 → (0,0) ~ (10,0)
	expect(half.size() >= 2 and half[half.size() - 1].distance_to(Vector2(10, 0)) < 0.01, "half length ends at the corner: %s" % str(half))
	expect(PanelScript.arc_slice(line, 0.0, 0.0).is_empty(), "zero growth gives no points")
	var full: PackedVector2Array = PanelScript.arc_slice(line, 0.0, 1.0)
	expect(full.size() == 3 and full[2].distance_to(Vector2(10, 10)) < 0.01, "full growth keeps the whole path")
