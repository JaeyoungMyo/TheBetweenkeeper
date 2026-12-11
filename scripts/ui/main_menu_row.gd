extends Button

const SELECT_TIME := 0.15
const CAPTION_MARGIN := 22.0
const ITEM_RISE := 3.0
const CAPTION_FONT_SIZE := 22
const INK := Color("#351923")
const CREAM := Color("#fff2bd")
const DISABLED_INK := Color("#382b26")

var _plate := TextureRect.new()
var _caption := Label.new()
var _item := TextureRect.new()
var _item_button := TextureButton.new()
var _plates: Dictionary
var _item_tween: Tween


func configure(plates: Dictionary) -> void:
	_plates = plates
	self_modulate.a = 0.0
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.size = size
	add_child(_plate)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bold := FontVariation.new()
	bold.base_font = _caption.get_theme_font("font")
	bold.variation_embolden = 0.6
	_caption.add_theme_font_override("font", bold)
	_caption.position.x = CAPTION_MARGIN
	_caption.size = size - Vector2(CAPTION_MARGIN * 2.0, 0.0)
	_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_caption)
	for state_changed: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited, button_down, button_up]:
		state_changed.connect(_refresh_state)


func add_item(layer: Control, texture: Texture2D, rect: Rect2) -> void:
	_item_button.position = rect.position
	_item_button.size = texture.get_size()
	_item_button.scale = rect.size / _item_button.size
	_item_button.focus_mode = Control.FOCUS_NONE
	_item_button.disabled = disabled
	var mask := BitMap.new()
	mask.create_from_image_alpha(texture.get_image())
	_item_button.texture_click_mask = mask
	layer.add_child(_item_button)
	_item.texture = texture
	_item.size = _item_button.size
	_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_button.add_child(_item)
	_item_button.mouse_entered.connect(_refresh_state)
	_item_button.mouse_exited.connect(_refresh_state)
	_item_button.button_down.connect(func() -> void:
		grab_focus()
		_refresh_state()
	)
	_item_button.button_up.connect(_refresh_state)
	_item_button.pressed.connect(func() -> void: pressed.emit())
	_refresh_state()


func set_caption(caption: String) -> void:
	text = caption
	var font := _caption.get_theme_font("font")
	var font_size := CAPTION_FONT_SIZE
	while font_size > 1 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > _caption.size.x:
		font_size -= 1
	_caption.add_theme_font_size_override("font_size", font_size)
	_caption.text = caption


func _refresh_state() -> void:
	var down := not disabled and (is_pressed() or _item_button.is_pressed())
	var selected := not disabled and (has_focus() or is_hovered() or _item_button.is_hovered())
	var state := "normal"
	if disabled:
		state = "disabled"
	elif down:
		state = "pressed"
	elif selected:
		state = "focus"
	_plate.texture = _plates[state]
	var ink := DISABLED_INK if disabled else (CREAM if selected or down else INK)
	_caption.add_theme_color_override("font_color", ink)
	var target := -ITEM_RISE / _item_button.scale.y if selected else 0.0
	if _item_tween:
		_item_tween.kill()
	_item_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_item_tween.tween_property(_item, "position:y", target, SELECT_TIME)
