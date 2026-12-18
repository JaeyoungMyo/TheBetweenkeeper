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
	"sp_random": "icon_sp_random",
	"shelf_sort": "icon_shelf_sort",
	"speed_half": "icon_speed_down",
	"slow_pickup": "icon_pickup_down",
}

## frac: 남은 시간 비율 (1 = 방금 발동, 0 = 끝). good: 좋은 효과 여부
var frac := 1.0
var good := true
## 효과 id (ScrollEffects.EFFECTS). 툴팁 이름 · 적용 효과 설명의 원본
var effect_id := ""
## 툴팁을 켠 상태인지 (증강 제안 화면 동안 끔, PLAY-FIX-01-P01-R01)
var tip_enabled := true
var _texture: Texture2D = null


var _time := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	# PASS: 마우스 올림 (툴팁) 은 받되, 클릭은 그대로 아래 (맵 클릭 · 입력) 로 넘긴다
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(delta: float) -> void:
	if frac > PULSE_BELOW:
		return
	_time += delta
	queue_redraw()


func set_state(f: float, is_good: bool, id: String = "") -> void:
	frac = clampf(f, 0.0, 1.0)
	good = is_good
	if id != effect_id:
		effect_id = id
		_refresh_tooltip()
	if id != "" and ICON_FILES.has(id):
		var path := ICON_DIR + String(ICON_FILES[id]) + ".png"
		_texture = load(path) if ResourceLoader.exists(path) else null
	queue_redraw()


## 툴팁을 켜거나 끈다. 끌 때는 마우스를 받지 않아 열려 있던 툴팁도 같이 닫힌다 (화면 위 잔류 방지)
func set_tip_enabled(on: bool) -> void:
	tip_enabled = on
	mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_IGNORE
	_refresh_tooltip()
	if not on and is_visible_in_tree():
		# 열려 있던 툴팁은 숨김 전환으로만 닫힌다 (같은 프레임에 되돌려 화면에는 변화가 없다)
		hide()
		show()


func _refresh_tooltip() -> void:
	var text := ""
	if tip_enabled and effect_id != "":
		text = tooltip_name(effect_id) + "\n" + tooltip_effect(effect_id)
	tooltip_text = text


## 툴팁 제목: 주문서 효과 이름 (데이터: ScrollEffects). 모르는 id 는 빈 문자열
static func tooltip_name(id: String) -> String:
	var e := ScrollEffects.find(id)
	return str(e.get("name", ""))


## 툴팁 설명: 실제 적용 효과 (도감과 같은 문구, CodexPanel.SCROLL_DESC 재사용)
static func tooltip_effect(id: String) -> String:
	return str(CodexPanel.SCROLL_DESC.get(id, ""))


## 툴팁 바탕: 어두운 바탕 · 금색 테두리 · 흰 글씨 (액티브 스킬 칸 툴팁과 같은 스타일)
func _make_custom_tooltip(for_text: String) -> Object:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.11, 0.92)
	style.border_color = Color(1.0, 0.84, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var lines := for_text.split("\n", false)
	for i in lines.size():
		var label := Label.new()
		label.text = lines[i]
		label.add_theme_font_size_override("font_size", 16 if i == 0 else 14)
		FontService.use_light(label)
		box.add_child(label)
	return panel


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
