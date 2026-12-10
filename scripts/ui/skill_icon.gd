# 스킬 아이콘: 글 대신 그림으로 스킬을 알아보게 한다 (코드로 그린다, 이미지 파일 없음)
class_name SkillIcon
extends Control

var kind := ""
var tint := Color(0.9, 0.92, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_kind(k: String, color: Color) -> void:
	kind = k
	tint = color
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.34
	var w := maxf(3.0, r * 0.22)
	match kind:
		"speed":
			# 겹쳐진 꺾쇠 세 개 (빠른 이동)
			for i in 3:
				var o := (i - 1) * r * 0.55
				draw_polyline(PackedVector2Array([c + Vector2(o - r * 0.35, -r * 0.7), c + Vector2(o + r * 0.25, 0), c + Vector2(o - r * 0.35, r * 0.7)]), tint, w)
		"fail_limit":
			# 방패 (실패를 막아 줌)
			var pts := PackedVector2Array([c + Vector2(-r, -r * 0.8), c + Vector2(0, -r), c + Vector2(r, -r * 0.8), c + Vector2(r * 0.8, r * 0.2), c + Vector2(0, r), c + Vector2(-r * 0.8, r * 0.2), c + Vector2(-r, -r * 0.8)])
			draw_colored_polygon(pts.slice(0, pts.size() - 1), tint.darkened(0.35))
			draw_polyline(pts, tint, w)
		"time_bonus":
			# 시계 (요청 제한 시간)
			draw_arc(c, r, 0, TAU, 40, tint, w)
			draw_line(c, c + Vector2(0, -r * 0.6), tint, w)
			draw_line(c, c + Vector2(r * 0.45, r * 0.2), tint, w)
		"boss_time":
			# 왕관 쓴 시계 (보스 요청 시간)
			draw_arc(c + Vector2(0, r * 0.2), r * 0.75, 0, TAU, 40, tint, w)
			draw_line(c + Vector2(0, r * 0.2), c + Vector2(0, -r * 0.25), tint, w)
			draw_line(c + Vector2(0, r * 0.2), c + Vector2(r * 0.35, r * 0.35), tint, w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(-r * 0.6, -r * 1.05), c + Vector2(-r * 0.3, -r * 0.8), c + Vector2(0, -r * 1.15), c + Vector2(r * 0.3, -r * 0.8), c + Vector2(r * 0.6, -r * 1.05), c + Vector2(r * 0.6, -r * 0.6)]), Color(0.85, 0.35, 0.95))
		"dash":
			# 달리는 화살표
			var arrow := PackedVector2Array([c + Vector2(r, 0), c + Vector2(-r * 0.1, -r * 0.7), c + Vector2(-r * 0.1, -r * 0.3), c + Vector2(-r, -r * 0.3), c + Vector2(-r, r * 0.3), c + Vector2(-r * 0.1, r * 0.3), c + Vector2(-r * 0.1, r * 0.7)])
			draw_colored_polygon(arrow, tint)
			for y in [-0.45, 0.45]:
				draw_line(c + Vector2(-r * 1.25, y * r), c + Vector2(-r * 0.9, y * r), tint.darkened(0.3), w)
		"find_same":
			# 돋보기
			draw_arc(c + Vector2(-r * 0.2, -r * 0.2), r * 0.7, 0, TAU, 40, tint, w)
			draw_line(c + Vector2(r * 0.3, r * 0.3), c + Vector2(r * 0.95, r * 0.95), tint, w * 1.6)
		"auto_pick":
			# 자석 (멀리 있는 아이템을 끌어온다)
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.75, PI, TAU, 24, tint, w * 1.8)
			for sx in [-1.0, 1.0]:
				var x: float = sx * r * 0.75
				draw_line(c + Vector2(x, -r * 0.1), c + Vector2(x, r * 0.55), tint, w * 1.8)
				draw_line(c + Vector2(x, r * 0.45), c + Vector2(x, r * 0.8), Color(0.95, 0.35, 0.3), w * 1.8)
		"auto_sort":
			# 선반 두 단과 위에서 들어가는 화살표 (보자기 → 선반 정리)
			for y in [0.25, 0.85]:
				draw_line(c + Vector2(-r, y * r), c + Vector2(r, y * r), tint, w)
			for sx in [-1.0, 1.0]:
				draw_line(c + Vector2(sx * r, -r * 0.1), c + Vector2(sx * r, r), tint, w)
			draw_rect(Rect2(c + Vector2(-r * 0.75, r * 0.4), Vector2(r * 0.4, r * 0.4)), tint.darkened(0.2))
			draw_rect(Rect2(c + Vector2(r * 0.3, r * 0.4), Vector2(r * 0.4, r * 0.4)), tint.darkened(0.2))
			draw_line(c + Vector2(0, -r * 1.05), c + Vector2(0, -r * 0.05), Color(1.0, 0.84, 0.3), w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, -r * 0.35), c + Vector2(r * 0.35, -r * 0.35), c + Vector2(0, r * 0.1)]), Color(1.0, 0.84, 0.3))
		"auto_pick_cd", "auto_sort_cd":
			# 모래시계 (쿨타임 줄이기)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r), c + Vector2(r * 0.7, -r), c]), tint)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, r), c + Vector2(r * 0.7, r), c]), tint)
		"auto_pick_count":
			# 겹친 상자 세 개와 + (개수 늘리기)
			for i in 3:
				draw_rect(Rect2(c + Vector2(-r + i * r * 0.35, -r * 0.2 - i * r * 0.3), Vector2(r * 0.8, r * 0.8)), tint.darkened(0.15 * i))
			draw_line(c + Vector2(r * 0.3, r * 0.75), c + Vector2(r * 1.0, r * 0.75), tint, w)
			draw_line(c + Vector2(r * 0.65, r * 0.4), c + Vector2(r * 0.65, r * 1.1), tint, w)
		"find_same_cd_unused":
			# 모래시계 (쿨타임 줄이기)
			var top := PackedVector2Array([c + Vector2(-r * 0.7, -r), c + Vector2(r * 0.7, -r), c])
			var bottom := PackedVector2Array([c + Vector2(-r * 0.7, r), c + Vector2(r * 0.7, r), c])
			draw_colored_polygon(top, tint)
			draw_colored_polygon(bottom, tint)
		"reroll_free":
			# 돌아가는 화살표 (리롤)
			draw_arc(c, r * 0.85, deg_to_rad(-200), deg_to_rad(60), 32, tint, w)
			var tip := c + Vector2(r * 0.85, 0).rotated(deg_to_rad(60))
			draw_line(tip, tip + Vector2(-r * 0.4, -r * 0.1).rotated(deg_to_rad(60)), tint, w)
			draw_line(tip, tip + Vector2(r * 0.05, -r * 0.45).rotated(deg_to_rad(60)), tint, w)
		"floor":
			# 바닥 높이 (쌓인 아이템 벽): 두 줄의 상자와 바닥선
			for i in 3:
				draw_rect(Rect2(c + Vector2(-r + i * r * 0.7, -r * 0.2), Vector2(r * 0.55, r * 0.9)), tint)
			draw_line(c + Vector2(-r, r * 0.8), c + Vector2(r, r * 0.8), tint, w)
		"sleep":
			# 수면 (초승달)
			draw_arc(c, r * 0.85, 0.7, TAU - 0.7, 24, tint, w)
		"bag":
			# 가방 (손에 드는 개수)
			draw_rect(Rect2(c + Vector2(-r, -r * 0.4), Vector2(r * 2, r * 1.5)), tint)
			draw_arc(c + Vector2(0, -r * 0.4), r * 0.5, PI, TAU, 24, tint, w)
		"shelf":
			# 선반 (세 칸)
			for i in 3:
				var y := -r + i * r * 0.78
				draw_rect(Rect2(c + Vector2(-r, y), Vector2(r * 2, r * 0.5)), tint)
		"slot":
			# 칸 (3 x 2 격자)
			for gx in 3:
				for gy in 2:
					draw_rect(Rect2(c + Vector2(-r + gx * r * 0.7, -r + gy * r * 0.9), Vector2(r * 0.55, r * 0.7)), tint)
		_:
			draw_circle(c, r, tint)
