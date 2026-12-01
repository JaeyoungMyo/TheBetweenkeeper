# 바닥 아이템이 방 벽 안쪽에 머무는지 (2026-12-01: 오른쪽 벽과 겹치던 문제)
extends TestBase


func _im():
	return Engine.get_main_loop().root.get_node("ItemManager")


func test_floor_position_keeps_item_inside_walls() -> void:
	var im = _im()
	var saved: Rect2 = im.floor_bounds
	im.floor_bounds = Rect2(232, 80, 816, 480)
	var half: float = im.ITEM_HALF
	var p: Vector2 = im.floor_position(Vector2(1048, 300))
	expect(p.x <= 1048 - half + 0.01, "right edge: item stays inside the wall")
	p = im.floor_position(Vector2(200, 300))
	expect(p.x >= 232 + half - 0.01, "left edge: item stays inside the wall")
	p = im.floor_position(Vector2(500, 560))
	expect(p.y <= 560 - half + 0.01, "bottom edge: item stays inside the wall")
	p = im.floor_position(Vector2(500, 60))
	expect(p.y >= 80 + half - 0.01, "top edge: item stays inside the wall")
	im.floor_bounds = saved
