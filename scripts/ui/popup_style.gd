# 공통 팝업 디자인 (UI-POPUP-01-STEP03, DEC-01 양피지 · 목재). 확인창과 오류 안내가 같은 틀 · 버튼을 쓴다.
# 그림은 기존 에셋을 그대로 읽고, 파생은 양피지 9-슬라이스 하나뿐이다 (tools/art/make_popup_parchment.py).
# 모양만 다룬다: 입력 · 포커스 순환 · 확정 처리는 각 화면에 그대로 둔다.
class_name PopupStyle
extends RefCounted

const UI := "res://assets/art/ui/"
const INK := Color("#3b2119")
const WINE := Color("#6b2038")
const GOLD := Color("#ffe6a6")
const GOLD_LINE := Color("#c8892f")
const PARCHMENT_FLAT := Color("#f7d9a4")
const DIM := Color(0, 0, 0, 0.65)
const BUTTON_HEIGHT := 44.0  # 논리 px (1920x1080 에서 66px)
const PLATE_NAME := "PopupPlate"
const MARK_NAME := "PopupDangerMark"
const FOCUS_SCALE := 1.03

# 버튼 종류: 상태별 그림, 양끝 폭 (원본 px), 글자색 (보통 · 선택 · 비활성)
const BUTTONS := {
	"primary": {
		"normal": "menu_button/normal", "focus": "menu_button/focus", "pressed": "menu_button/focus",
		"disabled": "menu_button/disabled", "cap": 22.0,
		"ink": Color("#fff7e6"), "ink_focus": Color("#fff7e6"), "ink_disabled": Color("#d1c7e0"),
	},
	"secondary": {
		"normal": "main_menu/buttons/normal", "focus": "main_menu/buttons/focus", "pressed": "main_menu/buttons/pressed",
		"disabled": "main_menu/buttons/disabled", "cap": 60.0,
		"ink": Color("#351923"), "ink_focus": Color("#fff2bd"), "ink_disabled": Color("#382b26"),
	},
	"danger": {
		"normal": "skill/buttons/action", "focus": "skill/buttons/action", "pressed": "skill/buttons/action",
		"disabled": "skill/buttons/disabled", "cap": 16.0,
		"ink": GOLD, "ink_focus": Color("#fff7e6"), "ink_disabled": Color("#e0c6b7"),
	},
}


## 가로 3분할 그림판: 양끝 장식은 높이에 맞춰 같은 비율로 줄이고 가운데만 늘린다 (장식 왜곡 없음)
class Plate extends Control:
	var texture: Texture2D
	var cap := 16.0
	var gold_frame := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if texture == null:
			return
		var tw := float(texture.get_width())
		var th := float(texture.get_height())
		var side := minf(cap * size.y / th, size.x * 0.5)
		var src := side * th / size.y
		draw_texture_rect_region(texture, Rect2(0, 0, side, size.y), Rect2(0, 0, src, th))
		draw_texture_rect_region(texture, Rect2(side, 0, size.x - side * 2.0, size.y), Rect2(cap, 0, tw - cap * 2.0, th))
		draw_texture_rect_region(texture, Rect2(size.x - side, 0, side, size.y), Rect2(tw - src, 0, src, th))
		if gold_frame:
			draw_rect(Rect2(Vector2.ZERO, size).grow(1.0), GOLD, false, 3.0)


static func texture(path: String) -> Texture2D:
	return load(UI + path + ".png")


static func flat(bg: Color, border: Color, width := 2, radius := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb


## VEC-01: 설정창의 원 안 느낌표 (코드 그림)
static func warning_icon(color: Color, side := 26.0) -> Control:
	var icon := SettingsVisuals.IconView.new("info", color)
	icon.custom_minimum_size = Vector2(side, side)
	icon.size = Vector2(side, side)
	return icon


## 버튼에 그림판을 입힌다. 버튼 노드와 신호는 그대로다. 같은 종류를 다시 입히면 아무 일도 없다
static func skin(b: Button, kind: String) -> void:
	var old := b.get_node_or_null(PLATE_NAME) as Plate
	if old != null and old.get_meta("kind") == kind:
		return
	unskin(b)
	var spec: Dictionary = BUTTONS[kind]
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 34
	empty.content_margin_right = 34
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, empty)
	var plate := Plate.new()
	plate.name = PLATE_NAME
	plate.set_meta("kind", kind)
	plate.show_behind_parent = true
	plate.cap = spec["cap"]
	b.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sync := _sync.bind(b, plate, spec)
	b.set_meta("popup_sync", sync)
	b.draw.connect(sync, CONNECT_DEFERRED)  # 그리는 중에 글자색을 바꾸면 다음 그리기에 반영되지 않는다
	plate.resized.connect(func() -> void: plate.pivot_offset = plate.size * 0.5)
	sync.call()
	b.queue_redraw()


## 그림판을 걷어낸다. 원래 덮어쓴 스타일이 있던 버튼은 부른 쪽에서 다시 입힌다
static func unskin(b: Button) -> void:
	var plate := b.get_node_or_null(PLATE_NAME)
	if plate == null:
		return
	b.draw.disconnect(b.get_meta("popup_sync"))
	b.remove_meta("popup_sync")
	b.remove_child(plate)
	plate.queue_free()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.remove_theme_stylebox_override(state)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.remove_theme_color_override(color)


static func _sync(b: Button, plate: Plate, spec: Dictionary) -> void:
	var state := "normal"
	var mode := b.get_draw_mode()
	var active := false
	if b.disabled:
		state = "disabled"
	elif mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED:
		state = "pressed"
		active = true
	elif b.has_focus() or mode == BaseButton.DRAW_HOVER:
		state = "focus"
		active = true
	var tex := texture(spec[state])
	var ink: Color = spec["ink_disabled"] if state == "disabled" else (spec["ink_focus"] if active else spec["ink"])
	var frame: bool = active and plate.get_meta("kind") == "danger"  # 경고 버튼은 포커스 그림이 없어 금테 · 확대로 구분
	if plate.texture != tex or plate.gold_frame != frame or not plate.has_meta("synced"):
		plate.set_meta("synced", true)
		plate.texture = tex
		plate.gold_frame = frame
		plate.pivot_offset = plate.size * 0.5
		plate.scale = Vector2.ONE * (FOCUS_SCALE if active else 1.0)
		plate.queue_redraw()
		for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			if b.get_theme_color(color) != ink or not b.has_theme_color_override(color):
				b.add_theme_color_override(color, ink)


## 자기 그림이 이미 있는 위험 버튼 (스킬 초기화) 의 확인 상태 표시: 금테 + 느낌표
static func mark_danger(b: Button, on: bool, border := true) -> void:
	var mark := b.get_node_or_null(MARK_NAME) as Panel
	if mark == null:
		if not on:
			return
		mark = Panel.new()
		mark.name = MARK_NAME
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := flat(Color.TRANSPARENT, GOLD, 3 if border else 0, 8)
		sb.draw_center = false
		mark.add_theme_stylebox_override("panel", sb)
		b.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var icon := warning_icon(GOLD, 22.0)
		mark.add_child(icon)
		icon.position = Vector2(9, (b.size.y - 22.0) * 0.5)
	mark.visible = on
