# 주문서 지속 효과 아이콘: 배지 그림 바깥 테두리를 남은 시간만큼 원형으로 그려 보여준다
class_name MagicIcon
extends Control

const SIZE := Vector2(34, 34)
const GOOD_COLOR := Color(1.0, 0.84, 0.3)
const BAD_COLOR := Color(1.0, 0.45, 0.38)
const GRAY_TINT := Color(0.45, 0.45, 0.48)
const WARN_COLOR := Color(1.0, 0.55, 0.15)
const DANGER_COLOR := Color(0.95, 0.2, 0.2)
## 남은 비율이 이 값 아래로 내려가면 아이콘이 맥박친다
const PULSE_BELOW := 0.25
const PULSE_SPEED := 9.0
const PULSE_AMOUNT := 0.1
const ICON_DIR := "res://art/ui/magic_icon/"
## 효과 id -> 아이콘 파일 이름 (구 art/ui/magic_icon/prompt.md 의 이름, 프롬프트 md 는 2026-12-17 삭제)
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


var _time := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if frac > PULSE_BELOW:
		return
	_time += delta
	queue_redraw()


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
	# 맥박: 남은 시간이 얼마 안 남으면 아이콘이 커졌다 작아졌다 한다
	var pulse := 1.0
	if frac <= PULSE_BELOW:
		pulse = 1.0 + PULSE_AMOUNT * sin(_time * PULSE_SPEED)
	draw_set_transform(c, 0.0, Vector2(pulse, pulse))
	var off := -c
	# 그림 자체 (배지 포함). 원래 색 그대로 그린다
	if _texture != null:
		draw_texture_rect(_texture, Rect2(off, size), false)
	else:
		draw_circle(Vector2.ZERO, r - 2.0, Color(0.12, 0.10, 0.16))
	# 색: 처음은 원래 색, 30% 아래부터 주황, 15% 아래부터 빨강
	var base := GOOD_COLOR if good else BAD_COLOR
	var col := base
	if frac < 0.3:
		col = base.lerp(WARN_COLOR, clampf((0.3 - frac) / 0.1, 0.0, 1.0))
	if frac < 0.15:
		col = col.lerp(DANGER_COLOR, clampf((0.15 - frac) / 0.15, 0.0, 1.0))
	# 바깥 원형 호: 남은 시간만큼 남고 줄어든다
	draw_arc(Vector2.ZERO, r - 1.5, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, col, 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
