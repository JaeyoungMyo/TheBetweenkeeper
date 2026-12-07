# 주문서 지속 효과 아이콘: 배지 그림 위에 바늘과 남은 호를 얹어 남은 시간을 보여주고, 시간이 줄수록 회색으로 바랜다
class_name MagicIcon
extends Control

const SIZE := Vector2(34, 34)
const GOOD_COLOR := Color(1.0, 0.84, 0.3)
const BAD_COLOR := Color(1.0, 0.45, 0.38)
const GRAY_TINT := Color(0.45, 0.45, 0.48)
const HAND_COLOR := Color(0.95, 0.93, 0.9)
const ICON_DIR := "res://art/ui/magic_icon/"
## 효과 id -> 아이콘 파일 이름 (art/ui/magic_icon/prompt.md 의 이름)
const ICON_FILES := {
	"speed_x2": "icon_speed_up",
	"pickup_range_x2": "icon_pickup_range",
	"bag_light": "icon_bag_light",
	"floor_clear": "icon_floor_clear",
	"sp_gain": "icon_sp_gain",
	"shelf_sort": "icon_shelf_sort",
	"speed_half": "icon_speed_down",
	"slow_pickup": "icon_pickup_down",
}

## frac: 남은 시간 비율 (1 = 방금 발동, 0 = 끝). good: 좋은 효과 여부
var frac := 1.0
var good := true
var _texture: Texture2D = null


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(f: float, is_good: bool, effect_id: String = "") -> void:
	frac = clampf(f, 0.0, 1.0)
	good = is_good
	if effect_id != "" and ICON_FILES.has(effect_id):
		var path := ICON_DIR + String(ICON_FILES[effect_id]) + ".png"
		_texture = load(path) if ResourceLoader.exists(path) else null
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	# 그림 자체 (배지 포함). 남은 시간이 줄수록 회색으로 바랜다 (1 = 원래 색, 0 = 회색)
	var tint := Color.WHITE.lerp(GRAY_TINT, 1.0 - frac)
	if _texture != null:
		draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false, tint)
	else:
		draw_circle(c, r - 2.0, Color(0.12, 0.10, 0.16))
	var base := GOOD_COLOR if good else BAD_COLOR
	var col := GRAY_TINT.lerp(base, frac)
	# 남은 호: 배지 안쪽 테두리 위에 그려 남은 시간을 보여준다
	draw_arc(c, r - 3.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, col, 3.0, true)
	# 바늘: 시간이 흐르면 시계 방향으로 돈다
	var angle := -PI / 2.0 + TAU * (1.0 - frac)
	var tip := c + Vector2(cos(angle), sin(angle)) * (r - 6.0)
	draw_line(c, tip, HAND_COLOR, 2.0, true)
	draw_circle(c, 2.5, HAND_COLOR)
