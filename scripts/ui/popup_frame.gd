# 공통 팝업 틀 (UI-POPUP-01-STEP03): 목재 바깥틀 · 양피지 본문 · 제목판 · 버튼 줄. 일반 확인과 중요 경고가 같은 구조다.
# 높이는 내용에 따라 늘어난다. 버튼은 부른 쪽이 만들어 buttons 에 넣는다.
class_name PopupFrame
extends PanelContainer

const WIDTH := 480.0  # 1920x1080 에서 720px
const WIDTH_LONG := 640.0  # 960px
const WOOD := "res://assets/art/environment/floor/room/floor_b02_wood.png"
const PARCHMENT := "popup/parchment_9slice"
const WOOD_PAD := 12.0
const PAPER_PAD := Vector2(36, 22)

var title_label: Label
var body_label: Label
var buttons: HBoxContainer
var _header: PopupStyle.Plate
var _icon: Control
var _warning := false


func _init(width := WIDTH) -> void:
	custom_minimum_size = Vector2(width, 0)
	var wood := StyleBoxTexture.new()
	wood.texture = load(WOOD)
	wood.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	wood.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	wood.modulate_color = Color(0.72, 0.66, 0.62)
	wood.set_content_margin_all(WOOD_PAD)
	add_theme_stylebox_override("panel", wood)
	draw.connect(func() -> void:  # 목재 바깥의 금테
		draw_rect(Rect2(Vector2.ZERO, size), PopupStyle.GOLD_LINE, false, 2.0))

	var paper := PanelContainer.new()
	var sheet := StyleBoxTexture.new()
	sheet.texture = PopupStyle.texture(PARCHMENT)
	sheet.set_texture_margin_all(60)
	sheet.content_margin_left = PAPER_PAD.x
	sheet.content_margin_right = PAPER_PAD.x
	sheet.content_margin_top = PAPER_PAD.y
	sheet.content_margin_bottom = PAPER_PAD.y
	paper.add_theme_stylebox_override("panel", sheet)
	add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	paper.add_child(box)

	var inner := width - (WOOD_PAD + PAPER_PAD.x) * 2.0
	_header = PopupStyle.Plate.new()
	_header.custom_minimum_size = Vector2(minf(inner, 340.0), 52)
	_header.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_header)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon = PopupStyle.warning_icon(PopupStyle.GOLD)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	title_label = Label.new()
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 21)
	row.add_child(title_label)

	body_label = Label.new()
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.language = "ja@lw=phrase"  # 띄어쓰기에서만 줄을 바꾼다 (ko 값은 음절에서 끊는다). 지원이 없으면 기본 줄바꿈
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.custom_minimum_size = Vector2(inner, 0)
	body_label.add_theme_font_size_override("font_size", 16)
	body_label.add_theme_color_override("font_color", PopupStyle.INK)
	body_label.add_theme_constant_override("line_spacing", 5)
	box.add_child(body_label)

	buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", PopupStyle.BUTTON_GAP)
	box.add_child(buttons)
	set_header("", false)


func body_label_width() -> float:
	return custom_minimum_size.x - (WOOD_PAD + PAPER_PAD.x) * 2.0


## 버튼 줄에 넣는다 (최소 크기 통일)
func add_button(b: Button, kind: String) -> void:
	b.custom_minimum_size = Vector2(PopupStyle.BUTTON_WIDTH, PopupStyle.BUTTON_HEIGHT)
	b.add_theme_font_size_override("font_size", 17)
	buttons.add_child(b)
	PopupStyle.skin(b, kind)


## 제목판: 일반은 양피지색 금판, 중요 경고는 와인색 판 + 느낌표. 제목이 없는 일반 창은 판을 숨긴다
func set_header(title: String, warning: bool) -> void:
	_warning = warning
	title_label.text = title
	title_label.visible = title != ""
	_header.visible = warning or title != ""
	_header.custom_minimum_size.x = 340.0 if title != "" else 140.0  # 제목이 없으면 느낌표만 담는 작은 판
	_header.texture = PopupStyle.texture("skill/panels/category" if warning else "skill/panels/title")
	_header.cap = 36.0 if warning else 60.0
	_icon.visible = warning
	title_label.add_theme_color_override("font_color", PopupStyle.GOLD if warning else PopupStyle.INK)
	_header.queue_redraw()


func is_warning() -> bool:
	return _warning


## 화면 가운데 앵커에 놓인 경우: 내용이 바뀐 뒤 크기를 다시 줄이고 가운데에 맞춘다
func recenter() -> void:
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
