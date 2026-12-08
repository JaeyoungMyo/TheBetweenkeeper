# 아직 쓸 수 없는 선반 칸을 덮는 거미줄 (임시 그림, INV-06 · 07). 칸 확장을 하면 그 칸만 치워진다
class_name Cobweb
extends Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_text = ""


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.10, 0.12, 0.55))  # 선반 단 위에 덮는다 (선반 그림이 조금 비친다)
	var c := Vector2(size.x * 0.22, size.y * 0.5)
	var col := Color(0.85, 0.85, 0.9, 0.55)
	var spokes := 9
	var ends: Array = []
	for i in spokes:
		var a := -PI / 2 + PI * 2 * i / spokes
		var e := c + Vector2(cos(a) * size.x, sin(a) * size.y * 0.9)
		e = e.clamp(Vector2.ZERO, size)
		ends.append(e)
		draw_line(c, e, col, 1.0)
	for r in [0.18, 0.36, 0.6, 0.85]:
		for i in spokes:
			var p1: Vector2 = c.lerp(ends[i], r)
			var p2: Vector2 = c.lerp(ends[(i + 1) % spokes], r)
			draw_line(p1, p2, col, 1.0)
