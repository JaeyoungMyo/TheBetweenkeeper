extends Control

const CARD_SIZE := Vector2(288, 448)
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
	_place(_description, Rect2(42, 293, 204, 71))
	var amounts := RegEx.create_from_string("[0-9]+(?:[.,][0-9]+)?(?:%|초|개|배|회)?|두 배|한 번")
	_description.text = "[center]%s[/center]" % amounts.sub(str(card["desc"]), "[color=#ffdf88]$0[/color]", true)
	for font_size in [17, 16, 15, 14]:
		_description.add_theme_font_size_override("normal_font_size", font_size)
		if _description.get_content_height() <= _description.size.y:
			break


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
		_place(icon, Rect2(103, 82, 82, 82))
	else:
		_label(str(FAMILY_SYMBOLS.get(family, "◆")), Rect2(94, 73, 100, 66), 42, Color("#ffe4a5"))
		_label(id, Rect2(94, 137, 100, 26), 18, Color("#fff5de"))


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
