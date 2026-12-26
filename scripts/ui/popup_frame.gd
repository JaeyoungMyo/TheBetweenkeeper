# 공통 팝업 틀 (UI-POPUP-01-STEP03-R03): 둥근 목재 바깥틀 · 양피지 본문 · 윗변에 걸친 제목판 · 버튼 줄.
# 일반 확인과 중요 경고가 같은 구조다. 높이는 내용에 따라 늘어난다. 버튼은 부른 쪽이 만들어 buttons 에 넣는다.
class_name PopupFrame
extends PanelContainer

const WIDTH := 550.0  # 1920x1080 에서 825px (원본 비율 버튼 2개가 들어가는 폭)
const WIDTH_LONG := 640.0  # 960px
const WOOD := "res://assets/art/environment/floor/room/floor_b02_wood.png"
const PARCHMENT := "popup/parchment_9slice"
const PAPER_FLAT := Color("#ffdca8")
const WOOD_PAD := 12.0
const WOOD_RADIUS := 16
const PAPER_RADIUS := 9
const PAPER_PAD := 32.0  # 좌우 48px
const GAP := 22  # 제목판-본문 · 본문-버튼 · 버튼-아래 (33px)
const HEADER_HEIGHT := 56.0  # 84px. 판의 가운데가 목재 윗변에 걸친다
const HEADER_MIN_WIDTH := 312.0  # 버튼 그림 원본 비율 (512x92) 그대로
const HEADER_MAX_WIDTH := 360.0  # 540px (글자가 더 길면 넘긴다)
const HEADER_PAD := 14.0
const ICON_SIDE := 26.0
const ICON_GAP := 8

var title_label: Label
var body_label: Label
var buttons: HBoxContainer
var _header: PopupStyle.Plate
var _icon: Control
var _warning := false
var _outer: MarginContainer
var _inner_pad: MarginContainer


func _init(width := WIDTH) -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_outer = MarginContainer.new()
	add_child(_outer)
	_outer.add_child(_build_wood())
	var layer := Control.new()  # 제목판: 틀보다 위에 그리고 자리를 차지하지 않는다
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	_build_header(layer)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", GAP)
	_inner_pad.add_child(box)
	body_label = Label.new()
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.language = "ja@lw=phrase"  # 띄어쓰기에서만 줄을 바꾼다 (ko 값은 음절에서 끊는다). 지원이 없으면 기본 줄바꿈
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.add_theme_font_size_override("font_size", 16)
	body_label.add_theme_color_override("font_color", PopupStyle.INK)
	body_label.add_theme_constant_override("line_spacing", 7)
	FontService.use_light(body_label)
	box.add_child(body_label)
	buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", PopupStyle.BUTTON_GAP)
	box.add_child(buttons)
	set_width(width)
	set_header("", false)


## 목재 (둥근 모서리, 무늬 반복) → 양피지 (둥글게 잘라냄) → 경계 금테
func _build_wood() -> Control:
	var wood := PanelContainer.new()
	var pad := StyleBoxEmpty.new()
	pad.set_content_margin_all(WOOD_PAD)
	wood.add_theme_stylebox_override("panel", pad)
	wood.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var grain: Texture2D = load(WOOD)
	wood.draw.connect(func() -> void:
		var shape := _round_rect(Rect2(Vector2.ZERO, wood.size), WOOD_RADIUS)
		var uvs := PackedVector2Array()
		for point in shape:
			uvs.append(point / grain.get_size())
		wood.draw_colored_polygon(shape, Color(0.72, 0.66, 0.62), uvs, grain)
		shape.append(shape[0])
		wood.draw_polyline(shape, PopupStyle.GOLD_LINE, 2.5, true))
	wood.resized.connect(wood.queue_redraw)

	var clip := PanelContainer.new()  # 자기 모양 (둥근 사각) 으로 자식을 잘라낸다
	var flat := StyleBoxFlat.new()
	flat.bg_color = PAPER_FLAT
	flat.set_corner_radius_all(PAPER_RADIUS)
	clip.add_theme_stylebox_override("panel", flat)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	wood.add_child(clip)
	var sheet := NinePatchRect.new()
	sheet.texture = PopupStyle.texture(PARCHMENT)
	sheet.patch_margin_left = 60
	sheet.patch_margin_right = 60
	sheet.patch_margin_top = 60
	sheet.patch_margin_bottom = 60
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(sheet)
	_inner_pad = MarginContainer.new()
	_inner_pad.add_theme_constant_override("margin_left", PAPER_PAD)
	_inner_pad.add_theme_constant_override("margin_right", PAPER_PAD)
	_inner_pad.add_theme_constant_override("margin_bottom", GAP)
	clip.add_child(_inner_pad)

	var rim := Panel.new()
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = PopupStyle.GOLD_LINE
	line.set_border_width_all(2)
	line.set_corner_radius_all(PAPER_RADIUS)
	rim.add_theme_stylebox_override("panel", line)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wood.add_child(rim)
	return wood


func _build_header(layer: Control) -> void:
	_header = PopupStyle.Plate.new()
	layer.add_child(_header)
	_header.anchor_left = 0.5
	_header.anchor_right = 0.5
	_header.offset_bottom = HEADER_HEIGHT
	var row := HBoxContainer.new()  # 느낌표 (보조) 와 제목을 한 묶음으로 가운데에
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", ICON_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon = PopupStyle.warning_icon(PopupStyle.GOLD, ICON_SIDE)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	title_label = Label.new()
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 21)
	row.add_child(title_label)
	title_label.minimum_size_changed.connect(_fit_header)


## 틀 폭. 본문 폭은 여기서 정해진다
func set_width(width: float) -> void:
	custom_minimum_size = Vector2(width, 0)
	if is_instance_valid(body_label):  # 안내 겹판은 본문 라벨을 자기 것으로 바꿔 넣는다
		body_label.custom_minimum_size = Vector2(body_label_width(), 0)


func body_label_width() -> float:
	return custom_minimum_size.x - (WOOD_PAD + PAPER_PAD) * 2.0


static func _round_rect(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var centers := [rect.position + Vector2(radius, radius), Vector2(rect.end.x - radius, rect.position.y + radius),
		rect.end - Vector2(radius, radius), Vector2(rect.position.x + radius, rect.end.y - radius)]
	for corner in 4:
		for step in 7:
			points.append(centers[corner] + Vector2.from_angle(PI + corner * PI * 0.5 + step * PI / 12.0) * radius)
	return points


## 버튼 줄에 넣는다 (최소 크기 통일)
func add_button(b: Button, kind: String) -> void:
	b.custom_minimum_size = Vector2(PopupStyle.BUTTON_WIDTH, PopupStyle.BUTTON_HEIGHT)
	b.add_theme_font_size_override("font_size", 17)
	buttons.add_child(b)
	PopupStyle.skin(b, kind)


## 제목판: 일반은 양피지색 금판, 중요 경고는 와인색 판 + 느낌표. 제목이 없으면 판을 숨긴다
func set_header(title: String, warning: bool) -> void:
	_warning = warning
	title_label.text = title
	_header.visible = title != ""
	# 제목판은 버튼과 같은 그림: 일반은 보통 버튼, 중요 경고는 위험 (와인색) 버튼
	_header.texture = PopupStyle.texture((PopupStyle.DANGER_ART if warning else PopupStyle.MENU_ART) + "normal")
	_header.cap = PopupStyle.ART_CAP
	_icon.visible = warning
	title_label.add_theme_color_override("font_color", PopupStyle.BUTTONS["danger" if warning else "primary"]["ink_focus" if warning else "ink"])
	_outer.add_theme_constant_override("margin_top", int(HEADER_HEIGHT * 0.5) if _header.visible else 0)
	# 본문 위 여백: 제목판 아랫변에서 GAP 만큼
	var below := HEADER_HEIGHT * 0.5 - WOOD_PAD if _header.visible else 0.0
	_inner_pad.add_theme_constant_override("margin_top", int(below) + GAP)
	_fit_header()
	_header.queue_redraw()


## 판 너비는 제목 길이에 맞춘다 (높이 · 글자 크기는 같다). 양끝 장식은 비율 그대로이고 가운데만 늘어난다
func _fit_header() -> void:
	if _header.texture == null:
		return
	var ornament := _header.cap * HEADER_HEIGHT / _header.texture.get_height()
	var content := title_label.get_minimum_size().x + (ICON_SIDE + ICON_GAP if _warning else 0.0)
	var need := ceilf(content + (ornament + HEADER_PAD) * 2.0)
	var width := maxf(need, clampf(need, HEADER_MIN_WIDTH, HEADER_MAX_WIDTH))
	_header.offset_left = -width * 0.5
	_header.offset_right = width * 0.5


func is_warning() -> bool:
	return _warning


## 화면 가운데 앵커에 놓인 경우: 내용이 바뀐 뒤 크기를 다시 줄이고 가운데에 맞춘다
func recenter() -> void:
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
