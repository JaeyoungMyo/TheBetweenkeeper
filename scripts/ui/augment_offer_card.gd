extends Control

const CARD_SIZE := Vector2(288, 448)
const ICON_CENTER := Vector2(144, 123)
const ICON_TARGET := 96.0
const ICON_SAFE_RADIUS := 58.0
static var _icon_layouts: Dictionary = {}
const FRAMES := {
	"normal": preload("res://assets/art/ui/augment/normal.png"),
	"rare": preload("res://assets/art/ui/augment/rare.png"),
	"epic": preload("res://assets/art/ui/augment/epic.png"),
}
const ICON_DIR := "res://assets/art/icons/augment/"
const DESC_RECT := Rect2(42, 293, 204, 71)
const DESC_FONT_MAX := 19
const DESC_FONT_MIN := 15
## 설명 줄바꿈 기준: 조건을 맺는 말 (앞말에 붙고 뒤에서 끊는다) / 앞말에 붙는 말 / 조건이 끝나는 어미 / 조사 / 뒷말을 꾸미는 말
const CLAUSE_WORDS := ["시", "후", "때", "내", "속", "동안"]
const BOUND_WORDS := ["이상", "이하", "이상이면", "이상인", "종류", "범위", "거리", "속도", "획득", "방지", "있는"]
const CLAUSE_ENDS := ["면", "며", "차도", "마다"]
const PARTICLES := ["을", "를", "이", "가", "에", "로", "서", "의", "간", "만", "과"]
const MODIFIER_ENDS := ["은", "른", "는", "된", "든", "진", "한", "긴", "새", "요청", "원격"]
## 증강 그림이 없을 때 쓰는 스킬 그림 (스킬 ID, 경로는 SkillPanel.icon_path 가 정한다)
const ICONS := {
	"M02": "speed", "M03": "dash", "C01": "pickup_skill",
	"C02": "bag_skill", "C03": "bag_skill", "C05": "slot_skill",
	"O04": "slot_skill", "D01": "quest_mark", "D04": "time_bonus",
	"A03": "pickup_skill", "A05": "floor_skill", "R02": "find_same",
	"R06": "fail_limit",
}
const FAMILY_SYMBOLS := {"move": "↗", "carry": "◈", "sort": "▦", "deliver": "➜", "magic": "✦", "crisis": "!"}

var _visual := Control.new()
var _outline := ShaderMaterial.new()
var _selection: Tween
var _selected := false
var _highlight := 0.0
var _description: RichTextLabel
var _title: Label


func setup(card: Dictionary, grade: String) -> void:
	var id := str(card["id"])
	name = "Card" + id
	size = CARD_SIZE
	# P02: 마우스오버 툴팁 제거. 이름 · 등급 · 효과 설명은 카드 안에 그대로 보인다 (tooltip_text 를 쓰지 않는다)
	_visual.mouse_filter = MOUSE_FILTER_IGNORE
	_visual.size = CARD_SIZE
	_visual.pivot_offset = CARD_SIZE / 2.0
	add_child(_visual)
	var frame := TextureRect.new()
	frame.texture = FRAMES.get(card["rarity"], FRAMES["normal"])
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_outline.shader = preload("res://shaders/augment_card_outline.gdshader")
	frame.material = _outline
	_place(frame, Rect2(Vector2.ZERO, CARD_SIZE))
	_add_icon(id, str(card["family"]))
	_title = _label(str(card["name"]), Rect2(43, 202, 202, 38), 22, Color("#fff5de"))
	_label(grade, Rect2(91, 253, 106, 23), 16, Color("#fff5de"))
	_label("선택하기", Rect2(80, 375, 128, 29), 17, Color("#fff5de"))
	_description = RichTextLabel.new()
	_description.name = "EffectDescription"
	_description.scroll_active = false
	_description.bbcode_enabled = true
	_description.add_theme_color_override("default_color", Color("#fbf2df"))
	FontService.use_light(_description, "normal_font")
	_place(_description, DESC_RECT)
	_layout_description(str(card["desc"]))


## 설명을 의미 단위로 나눠 보여 준다 (문구는 바꾸지 않고 줄이 갈리는 자리만 정한다).
## 큰 글자부터 맞춰 보고, 한 줄로 묶을 띄어쓰기에는 단어 결합 기호를 붙인다. 칸 너비를 가장 긴 줄에 맞춰 정한 자리에서만 줄이 갈린다.
func _layout_description(desc: String) -> void:
	var words := desc.split(" ")
	var font := _description.get_theme_font("normal_font")
	var lines: Array = []
	var font_size := DESC_FONT_MAX
	while font_size >= DESC_FONT_MIN:
		lines = _best_lines(words, font, font_size)
		if not lines.is_empty():
			break
		font_size -= 1
	font_size = maxi(font_size, DESC_FONT_MIN)
	_description.add_theme_font_size_override("normal_font_size", font_size)
	if lines.is_empty():  # 하한에서도 의미 단위로 못 나누는 장문: 어절만 묶어 보여 주고 text_fits() 로 검수한다
		_description.text = "[center]%s[/center]" % _markup(words, " ")
		return
	var widest := 0.0
	var parts := PackedStringArray()
	for line: PackedStringArray in lines:
		widest = maxf(widest, _text_width(font, font_size, " ".join(line)))
		parts.append(_markup(line, " \u2060"))
	var width := minf(ceilf(widest) + 2.0, DESC_RECT.size.x)
	_description.position.x = DESC_RECT.position.x + (DESC_RECT.size.x - width) / 2.0
	_description.size.x = width
	_description.text = "[center]%s[/center]" % " ".join(parts)


## 어절들을 칸 안에 들어가는 줄로 나누는 모든 방법 중 가장 읽기 좋은 것. 없으면 빈 배열
static func _best_lines(words: PackedStringArray, font: Font, font_size: int) -> Array:
	var max_lines := int(DESC_RECT.size.y / font.get_height(font_size))
	var best: Array = []
	var best_cost := INF
	var stack: Array = [[0, [], 0.0]]  # [다음 어절, 지금까지의 줄, 끊은 자리 점수]
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var from: int = top[0]
		if from == words.size():
			var cost: float = top[2] + _shape_cost(top[1], font, font_size)
			if cost < best_cost:
				best_cost = cost
				best = top[1]
			continue
		if top[1].size() >= max_lines:
			continue
		for to in range(from + 1, words.size() + 1):
			var line := words.slice(from, to)
			if _text_width(font, font_size, " ".join(line)) > DESC_RECT.size.x - 2.0:
				break
			var lines: Array = top[1].duplicate()
			lines.append(line)
			stack.append([to, lines, top[2] + (_break_cost(words, to) if to < words.size() else 0.0)])
	return best


## 줄 모양 점수: 줄 수가 적고 길이가 고를수록 좋다. 이웃한 두 줄이 한 줄에 들어가면 그 자리에서 갈리지 않으므로 쓰지 않는다
static func _shape_cost(lines: Array, font: Font, font_size: int) -> float:
	var widths: Array[float] = []
	for line: PackedStringArray in lines:
		widths.append(_text_width(font, font_size, " ".join(line)))
	var widest: float = widths.max()
	var cost := lines.size() * 0.5
	for i in widths.size():
		cost += pow((widest - widths[i]) / DESC_RECT.size.x, 2.0) * 3.0
		if i > 0 and widths[i - 1] + widths[i] <= widest + 2.0:
			return INF
		for j in lines[i].size() - 1:
			if lines[i][j].ends_with("면") or lines[i][j] == "시":
				cost += 0.6  # 조건이 줄 가운데에서 끝난다
	return cost


## words[at] 앞에서 줄을 끊을 때의 어색함 (0 이면 자연스럽다)
static func _break_cost(words: PackedStringArray, at: int) -> float:
	var prev := words[at - 1]
	var next := words[at]
	var before := " ".join(words.slice(0, at))
	if before.count("(") > before.count(")"):
		return 3.0  # 괄호 안
	if next in CLAUSE_WORDS or next in BOUND_WORDS:
		return 3.0  # 보관 시, 70% 이상, 줍기 범위
	if next.begins_with("("):
		return 0.0  # 덧붙인 설명은 새 줄에서 시작해도 자연스럽다
	if prev in ["같은", "다른", "새"]:
		return 3.0
	if prev in CLAUSE_WORDS or _ends_with_any(prev, CLAUSE_ENDS):
		return 0.0
	if _ends_with_any(prev, MODIFIER_ENDS):
		return 2.0  # 같은 종류, 표시된 선반
	if _ends_with_any(prev, PARTICLES):
		return 0.4
	if next.left(1) in "+-0123456789":
		return 3.0  # 최대 10개, 이동 속도 +25%, 대기시간 60초
	return 1.0


static func _ends_with_any(word: String, ends: Array) -> bool:
	return ends.any(func(e: String) -> bool: return word.ends_with(e))


static func _text_width(font: Font, font_size: int, text: String) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## 숫자만 금색, 나머지는 일반 글꼴 · 일반 색. 어절 안에서는 (숫자와 단위 사이도) 줄이 갈리지 않는다
static func _markup(words: PackedStringArray, space: String) -> String:
	var number := RegEx.create_from_string("[0-9]+(?:[.,][0-9]+)?")
	var out := PackedStringArray()
	for word in words:
		var spans := PackedStringArray()
		var cursor := 0
		for m in number.search_all(word):
			if m.get_start() > cursor:
				spans.append(_join(word.substr(cursor, m.get_start() - cursor)))
			spans.append("[color=#ffdf88]%s[/color]" % _join(m.get_string()))
			cursor = m.get_end()
		if cursor < word.length():
			spans.append(_join(word.substr(cursor)))
		out.append("\u2060".join(spans))
	return space.join(out)


## 도감의 증강 설명 (BBCode): 카드와 같은 숫자 금색 강조, 띄어쓰기 자리에서만 줄이 갈린다
static func highlight_numbers(text: String) -> String:
	return _markup(text.split(" "), " ")


## 글자 사이에 단어 결합 기호 (U+2060) 를 넣어 어절 중간에서 줄이 갈리지 않게 한다
static func _join(text: String) -> String:
	return "\u2060".join(text.split(""))


func text_fits() -> bool:
	return _description.get_content_height() <= _description.size.y and _title.get_minimum_size().x <= 202.0


func play_intro(index: int) -> void:
	_visual.modulate.a = 0.0
	var intro := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	intro.tween_property(_visual, "modulate:a", 1.0, 0.3).set_delay(index * 0.08)


func select(active: bool) -> void:
	if _selected == active:
		return
	_selected = active
	if _selection:
		_selection.kill()
	_selection = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_selection.tween_property(_visual, "position:y", -12.0 if active else 0.0, 0.15)
	_selection.tween_property(_visual, "scale", Vector2.ONE * (1.05 if active else 1.0), 0.15)
	_selection.tween_method(_set_highlight, _highlight, 1.0 if active else 0.0, 0.15)
	z_index = 1 if active else 0


func _set_highlight(value: float) -> void:
	_highlight = value
	_outline.set_shader_parameter("highlight", value)


func _add_icon(id: String, family: String) -> void:
	var icon_path := ICON_DIR + id.to_lower() + ".png"
	if not ResourceLoader.exists(icon_path, "Texture2D") and ICONS.has(id):
		icon_path = SkillPanel.icon_path(str(ICONS[id]))
	if ResourceLoader.exists(icon_path, "Texture2D"):
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var bounds := Rect2(103, 82, 82, 82)
		if icon_path.begins_with(ICON_DIR):
			if not _icon_layouts.has(icon_path):
				_icon_layouts[icon_path] = _measure_icon(icon.texture)
			bounds = _icon_layouts[icon_path]
		_place(icon, bounds)
	else:
		_label(str(FAMILY_SYMBOLS.get(family, "◆")), Rect2(94, 73, 100, 66), 42, Color("#ffe4a5"))
		_label(id, Rect2(94, 137, 100, 26), 18, Color("#fff5de"))


## 투명 여백을 제외한 그림의 중심과 실루엣을 한 번만 측정한다.
static func _measure_icon(texture: Texture2D) -> Rect2:
	var image := texture.get_image()
	if image == null or image.is_empty():
		return Rect2(103, 82, 82, 82)
	if image.is_compressed() and image.decompress() != OK:
		return Rect2(103, 82, 82, 82)
	var ink := image.get_used_rect()
	if not ink.has_area():
		return Rect2(103, 82, 82, 82)
	var center := Vector2(ink.position) + Vector2(ink.size) / 2.0
	var radius_squared := 0.0
	for y in range(ink.position.y, ink.end.y):
		for x in range(ink.position.x, ink.end.x):
			if image.get_pixel(x, y).a > 0.0:
				var pixel_center := Vector2(x + 0.5, y + 0.5)
				radius_squared = maxf(radius_squared, center.distance_squared_to(pixel_center))
	var scale_to_ring := minf(ICON_TARGET / maxf(ink.size.x, ink.size.y),
		ICON_SAFE_RADIUS / maxf(1.0, sqrt(radius_squared)))
	return Rect2(ICON_CENTER - center * scale_to_ring, Vector2(image.get_size()) * scale_to_ring)


func _label(value: String, bounds: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_place(label, bounds)
	return label


func _place(child: Control, bounds: Rect2) -> void:
	child.mouse_filter = MOUSE_FILTER_IGNORE
	child.position = bounds.position
	child.size = bounds.size
	_visual.add_child(child)
