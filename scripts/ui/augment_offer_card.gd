extends Control

const CARD_SIZE := Vector2(288, 448)
const ICON_CENTER := Vector2(144, 123)
const ICON_TARGET := 96.0
const ICON_SAFE_RADIUS := 58.0
static var _icon_layouts: Dictionary = {}
const FRAMES := {
	"normal": preload("res://art/ui/augment_v22/normal.png"),
	"rare": preload("res://art/ui/augment_v22/rare.png"),
	"epic": preload("res://art/ui/augment_v22/epic.png"),
}
const ICON_DIR := "res://art/ui/augment_v22/icons/"
const SKILL_ICON_DIR := "res://art/ui/skill_screen/"
const ICONS := {
	"M02": "icon_speed.png", "M03": "icon_dash.png", "C01": "icon_pickup_skill.png",
	"C02": "icon_bag_skill.png", "C03": "icon_bag_skill.png", "C05": "icon_slot_skill.png",
	"O04": "icon_slot_skill.png", "D01": "icon_quest_mark.png", "D04": "icon_time_bonus.png",
	"A03": "icon_pickup_skill.png", "A05": "icon_floor_skill.png", "R02": "icon_find_same.png",
	"R06": "icon_fail_limit.png",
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
	tooltip_text = "%s\n%s" % [card["name"], card["desc"]]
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
	# FONT-07-03 (설백 P2): 강조 수치는 Bold. Bold 원본이 없으면 굵기 없이 색만 유지한다.
	if FontService.bold != null:
		_description.add_theme_font_override("bold_font", FontService.bold)
	_place(_description, Rect2(42, 293, 204, 71))
	var amount_pattern := "[0-9]+(?:[.,][0-9]+)?(?:%|초|개|배|회)?|두 배|한 번"
	var amounts := RegEx.create_from_string(amount_pattern)
	var joined_units := RegEx.create_from_string("(?>%s)(?=[가-힣])" % amount_pattern)
	# 수치와 바로 뒤에 붙는 조사·어미가 서로 다른 줄로 갈라지지 않게 한다.
	var effect := joined_units.sub(str(card["desc"]), "$0\u2060", true)
	var keep_markup := _effect_markup(effect, amounts, true)
	var plain_markup := _effect_markup(effect, amounts, false)
	# 어절 묶기로 15px 에 안 들어가는 장문은 묶지 않은 표시로 되돌린다 (잘림 없이 줄바꿈 우선, 설백 P2).
	var chosen := keep_markup if _fits_at(keep_markup, 15) else plain_markup
	var joined_markup := chosen
	var font_size := _fit_description(joined_markup, 19)
	if font_size < 17:
		# 줄바꿈을 묶어서 기존 폰트보다 작아지는 장문은 기존 표시를 유지한다.
		var original_markup := "[center]%s[/center]" % amounts.sub(str(card["desc"]), "[color=#ffdf88]$0[/color]", true)
		if _fit_description(original_markup, 17) <= font_size:
			_description.text = joined_markup
			_description.add_theme_font_size_override("normal_font_size", font_size)


## 수치는 금색 Bold, 나머지 문장은 어절 묶음 (keep) 여부에 따라 표시 문자열을 만든다
func _effect_markup(effect: String, amounts: RegEx, keep: bool) -> String:
	var markup := ""
	var cursor := 0
	for amount in amounts.search_all(effect):
		var gap := effect.substr(cursor, amount.get_start() - cursor)
		markup += _keep_words(gap) if keep else gap
		markup += "[b][color=#ffdf88]%s[/color][/b]" % "\u2060".join(amount.get_string().split(""))
		cursor = amount.get_end()
	var tail := effect.substr(cursor)
	return "[center]%s%s[/center]" % [markup, _keep_words(tail) if keep else tail]


## 지정 글자 크기로 본문이 칸 안에 들어가는지
func _fits_at(markup: String, font_size: int) -> bool:
	_description.text = markup
	_description.add_theme_font_size_override("normal_font_size", font_size)
	return _description.get_content_height() <= _description.size.y


## FONT-07-03 (설백 P2): 어절 중간에서 줄이 갈리지 않게 글자 사이에 단어 결합 기호 (U+2060) 를 넣는다. 띄어쓰기는 줄바꿈 자리로 남긴다.
static func _keep_words(text: String) -> String:
	var words := text.split(" ")
	var out := PackedStringArray()
	for w in words:
		out.append("\u2060".join(w.split("")))
	return " ".join(out)


func _fit_description(markup: String, max_size: int) -> int:
	_description.text = markup
	# FONT-07-03: 일반 글자 하한 15px (기존 14px). 하한에서도 안 맞으면 15px 로 표시하고 text_fits() 로 검수한다.
	for font_size in range(max_size, 14, -1):
		_description.add_theme_font_size_override("normal_font_size", font_size)
		if _description.get_content_height() <= _description.size.y:
			return font_size
	return 15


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
	var icon_path := ICON_DIR + id + ".png"
	if not ResourceLoader.exists(icon_path, "Texture2D") and ICONS.has(id):
		icon_path = SKILL_ICON_DIR + str(ICONS[id])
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
