# 주문서 지속 효과 아이콘: 시계처럼 바늘이 돌며 남은 시간을 보여주고, 시간이 줄수록 회색으로 바랜다
class_name MagicIcon
extends Control

const SIZE := Vector2(34, 34)
const GOOD_COLOR := Color(1.0, 0.84, 0.3)
const BAD_COLOR := Color(1.0, 0.45, 0.38)
const GRAY := Color(0.55, 0.55, 0.58)
const FACE := Color(0.12, 0.10, 0.16)

## frac: 남은 시간 비율 (1 = 방금 발동, 0 = 끝). good: 좋은 효과 여부
var frac := 1.0
var good := true


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(f: float, is_good: bool) -> void:
	frac = clampf(f, 0.0, 1.0)
	good = is_good
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 2.0
	var base := GOOD_COLOR if good else BAD_COLOR
	# 남은 시간에 따라 색이 회색으로 바랜다 (1 = 원래 색, 0 = 회색)
	var col := GRAY.lerp(base, frac)
	draw_circle(c, r, FACE)
	# 남은 호: 시계판의 채워진 부분
	draw_arc(c, r - 3.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, col, 4.0, true)
	# 바늘: 시간이 흐르면 시계 방향으로 돈다
	var angle := -PI / 2.0 + TAU * (1.0 - frac)
	var tip := c + Vector2(cos(angle), sin(angle)) * (r - 6.0)
	draw_line(c, tip, Color(0.95, 0.93, 0.9), 2.0, true)
	draw_circle(c, 2.5, Color(0.95, 0.93, 0.9))
	# 테두리
	draw_arc(c, r, 0.0, TAU, 48, Color(0.02, 0.02, 0.03), 2.0, true)
