# 공통 팝업 디자인 (UI-POPUP-01-STEP03, DEC-01 양피지 · 목재). 확인창과 오류 안내가 같은 틀 · 버튼을 쓴다.
# 그림: 기존 에셋 + 파생 (양피지 9-슬라이스 1장, 위험 버튼 4장: tools/art/make_popup_*.py).
# 모양만 다룬다: 입력 · 포커스 순환 · 확정 처리는 각 화면에 그대로 둔다.
class_name PopupStyle
extends RefCounted

const UI := "res://assets/art/ui/"
const INK := Color("#3b2119")
const GOLD := Color("#ffe6a6")
const GOLD_LINE := Color("#c8892f")
const DIM := Color(0, 0, 0, 0.65)
const PLATE_NAME := "PopupPlate"
# 버튼 그림 (R03): 메인 메뉴 버튼 원본을 그대로 쓰고, 위험 동작만 같은 모양의 와인색 파생본을 쓴다
const MENU_ART := "main_menu/buttons/"
const DANGER_ART := "popup/buttons_danger/"
const ART_CAP := 60.0  # 3분할 양끝 폭 (원본 px): 뾰족한 끝 · 보석 보호
const BUTTON_HEIGHT := 40.0  # 논리 px (1920x1080 에서 60px)
const BUTTON_WIDTH := 222.0  # 원본 512x92 비율 그대로 (334px)
const BUTTON_GAP := 16  # 1920x1080 에서 24px

# 버튼 종류: 그림 폴더, 글자색 (보통 · 선택 · 비활성). 일반 · 안전 동작의 색은 메인 메뉴 버튼과 같다
const MENU_LOOK := {"art": MENU_ART, "ink": Color("#351923"), "ink_focus": Color("#fff2bd"), "ink_disabled": Color("#382b26")}
const BUTTONS := {
	"primary": MENU_LOOK,
	"secondary": MENU_LOOK,
	"danger": {"art": DANGER_ART, "ink": Color("#fff2d9"), "ink_focus": Color("#fff7e6"), "ink_disabled": Color("#f3e6e6")},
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
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	var spec: Dictionary = BUTTONS[kind]
	var tex := texture(str(spec["art"]) + state)
	if plate.texture == tex:
		return
	plate.texture = tex
	plate.queue_redraw()
	var ink: Color = spec["ink_disabled"] if state == "disabled" else (spec["ink_focus"] if state == "focus" else spec["ink"])
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(color, ink)
