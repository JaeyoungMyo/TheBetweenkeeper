# 공통 팝업 디자인 (UI-POPUP-01-STEP03, DEC-01 양피지 · 목재). 확인창과 오류 안내가 같은 틀 · 버튼을 쓴다.
# 그림: 기존 에셋 + 양피지 9-슬라이스 파생 1장 + R01 승인 버튼 12장 (popup/buttons, 팝업 전용).
# 모양만 다룬다: 입력 · 포커스 순환 · 확정 처리는 각 화면에 그대로 둔다.
class_name PopupStyle
extends RefCounted

const UI := "res://assets/art/ui/"
const INK := Color("#3b2119")
const GOLD := Color("#ffe6a6")
const GOLD_LINE := Color("#c8892f")
const DIM := Color(0, 0, 0, 0.65)
const PLATE_NAME := "PopupPlate"
# 버튼 그림 (R01 승인 12장): 348x144 캔버스 안에 본체 높이 약 88px, 둘레는 선택 광택 여백.
# 버튼의 크기 · 클릭 영역은 본체만이고, 그림판은 여백만큼 바깥으로 나간다 (상태가 바뀌어도 자리 · 크기 그대로)
const BUTTON_ART := "popup/buttons/"
const ART_CANVAS_H := 144.0
const ART_BODY_H := 88.0
const ART_PAD := Vector2(10, 28)  # 캔버스 가장자리에서 본체까지 (원본 px)
const ART_CAP := 55.0  # 3분할 양끝 폭 (원본 px): 모서리 · 보석 보호
const BUTTON_HEIGHT := 44.0  # 본체 (논리 px, 1920x1080 에서 66px)
const BUTTON_WIDTH := 164.0  # 그림 비율 그대로인 본체 폭. 글자가 길면 가운데만 늘어난다
const BUTTON_GAP := 16  # 1920x1080 에서 24px

# 버튼 종류: 글자색 (보통 · 선택 · 비활성). 양피지는 어두운 글씨, 보라 · 와인은 밝은 글씨
const BUTTONS := {
	"primary": {"ink": Color("#fff7e6"), "ink_focus": Color("#ffffff"), "ink_disabled": Color("#f0e8f7")},
	"secondary": {"ink": Color("#351923"), "ink_focus": Color("#351923"), "ink_disabled": Color("#4a3833")},
	"danger": {"ink": Color("#fff2d9"), "ink_focus": Color("#ffffff"), "ink_disabled": Color("#f7e6e6")},
}


## 가로 3분할 그림판: 양끝 장식은 높이에 맞춰 같은 비율로 줄이고 가운데만 늘린다 (장식 왜곡 없음)
class Plate extends Control:
	var texture: Texture2D
	var cap := 16.0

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


static func texture(path: String) -> Texture2D:
	return load(UI + path + ".png")


## VEC-01: 설정창의 원 안 느낌표 (코드 그림)
static func warning_icon(color: Color, side := 26.0) -> Control:
	var icon := SettingsVisuals.IconView.new("info", color)
	icon.custom_minimum_size = Vector2(side, side)
	icon.size = Vector2(side, side)
	return icon


## 팝업 버튼에 그림판을 입힌다. 버튼 노드와 신호는 그대로다. 같은 종류를 다시 입히면 아무 일도 없다
static func skin(b: Button, kind: String) -> void:
	var old := b.get_node_or_null(PLATE_NAME) as Plate
	if old != null and old.get_meta("kind") == kind:
		return
	unskin(b)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 24
	empty.content_margin_right = 24
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, empty)
	var plate := Plate.new()
	plate.name = PLATE_NAME
	plate.set_meta("kind", kind)
	plate.show_behind_parent = true
	plate.cap = ART_CAP
	b.add_child(plate)
	var out := ART_PAD * (BUTTON_HEIGHT / ART_BODY_H)
	var extra_h := ART_CANVAS_H * (BUTTON_HEIGHT / ART_BODY_H) - BUTTON_HEIGHT
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.offset_left = -out.x
	plate.offset_right = out.x
	plate.offset_top = -out.y
	plate.offset_bottom = extra_h - out.y
	var sync := _sync.bind(b, plate, kind)
	b.set_meta("popup_sync", sync)
	b.draw.connect(sync, CONNECT_DEFERRED)  # 그리는 중에 글자색을 바꾸면 다음 그리기에 반영되지 않는다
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


static func _sync(b: Button, plate: Plate, kind: String) -> void:
	var state := "normal"
	var mode := b.get_draw_mode()
	if b.disabled:
		state = "disabled"
	elif mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED:
		state = "pressed"
	elif b.has_focus() or mode == BaseButton.DRAW_HOVER:
		state = "focus"
	var tex := texture("%s%s_%s" % [BUTTON_ART, kind, state])
	if plate.texture == tex:
		return
	plate.texture = tex
	plate.queue_redraw()
	var spec: Dictionary = BUTTONS[kind]
	var ink: Color = spec["ink_disabled"] if state == "disabled" else (spec["ink_focus"] if state == "focus" else spec["ink"])
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(color, ink)
