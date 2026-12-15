extends Button

const CAPTION_MARGIN := 22.0
const CAPTION_FONT_SIZE := 22
const INK := Color("#351923")
const CREAM := Color("#fff2bd")
const DISABLED_INK := Color("#382b26")

# 애니메이션 수치 (1280×720 표시 기준)
const ITEM_FLOAT_DISTANCE := 3.0
const ITEM_FLOAT_DURATION := 0.75
const ITEM_RETURN_DURATION := 0.15
const BUTTON_NORMAL_SCALE := 1.0
const BUTTON_FOCUS_SCALE := 1.03
const BUTTON_PRESSED_SCALE := 0.97
const BUTTON_FOCUS_DURATION := 0.15
const BUTTON_PRESS_DURATION := 0.07
const BUTTON_RELEASE_DURATION := 0.10

var _visual := Control.new()
var _plate := TextureRect.new()
var _caption := Label.new()
var _item := TextureRect.new()
var _item_button := TextureButton.new()
var _plates: Dictionary
var _scale_tween: Tween
var _float_tween: Tween
var _float_on := false
var _last_state := "normal"


func configure(plates: Dictionary) -> void:
	_plates = plates
	self_modulate.a = 0.0
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	# 눌림 · 확대는 시각 노드 (_visual) 에만 적용하고, 클릭 판정 (이 버튼) 은 원래 크기를 유지한다
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.size = size
	_visual.pivot_offset = size * 0.5
	add_child(_visual)
	resized.connect(func() -> void:
		_visual.size = size
		_visual.pivot_offset = size * 0.5
	)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.size = size
	_visual.add_child(_plate)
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
	_visual.add_child(_caption)
	for state_changed: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited, button_down, button_up]:
		state_changed.connect(_refresh_state)
	# 마우스로 올린 메뉴가 곧 선택 메뉴가 되도록 포커스를 맞춘다 (선택은 한 번에 한 개). 비활성 행은 제외
	mouse_entered.connect(_take_focus_if_enabled)
	pressed.connect(_pulse)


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
	_item_button.mouse_entered.connect(_take_focus_if_enabled)
	_item_button.mouse_entered.connect(_refresh_state)
	_item_button.mouse_exited.connect(_refresh_state)
	_item_button.button_down.connect(func() -> void:
		_take_focus_if_enabled()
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


# 비활성 행은 마우스로 포커스를 얻지 않는다 (비활성 포커스는 방향키로 빠져나갈 수 없다)
func _take_focus_if_enabled() -> void:
	if not disabled:
		grab_focus()


# 상태가 바뀐 뒤 메뉴가 호출한다. 비활성이 된 행에 포커스가 남아 있으면 같은 메뉴의 활성 행으로 옮긴다
func sync_state() -> void:
	_refresh_state()


func _release_if_disabled_focus() -> void:
	if not disabled or not has_focus():
		return
	release_focus()
	var parent := get_parent()
	if parent == null:
		return
	for sibling in parent.get_children():
		if sibling != self and sibling.get_script() == get_script() and not sibling.disabled:
			sibling.call_deferred("grab_focus")
			return


# 비활성 행은 포커스 모드를 끈다 (클릭 · 엔진 기본 포커스가 붙지 않도록). 활성화되면 기본 모드로 되돌린다.
# 포커스 해제 (_release_if_disabled_focus) 가 모드 변경보다 먼저 실행되어야 활성 행으로의 이동이 유지된다.
func _sync_disabled_focus() -> void:
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	_item_button.disabled = disabled


func _refresh_state() -> void:
	_release_if_disabled_focus()
	_sync_disabled_focus()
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
	_set_scale_state(state)
	_set_floating(selected and not down)


# 상태별 크기: 눌림 0.97 · 선택 1.03 · 기본 1.0 (비활성은 1.0)
func _set_scale_state(state: String) -> void:
	var target := BUTTON_NORMAL_SCALE
	var duration := BUTTON_FOCUS_DURATION
	match state:
		"pressed":
			target = BUTTON_PRESSED_SCALE
			duration = BUTTON_PRESS_DURATION
		"focus":
			target = BUTTON_FOCUS_SCALE
			duration = BUTTON_RELEASE_DURATION if _last_state == "pressed" else BUTTON_FOCUS_DURATION
		_:
			duration = BUTTON_FOCUS_DURATION
	_last_state = state
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(_visual, "scale", Vector2.ONE * target, duration)


# 클릭 한 번 (마우스 · 키보드 · 게임패드) 에 눌림 → 복귀 효과
func _pulse() -> void:
	if disabled:
		return
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(_visual, "scale", Vector2.ONE * BUTTON_PRESSED_SCALE, BUTTON_PRESS_DURATION)
	_scale_tween.tween_property(_visual, "scale", Vector2.ONE * BUTTON_FOCUS_SCALE, BUTTON_RELEASE_DURATION)


# 선택된 대표 아이템만 위아래로 떠 있는다 (기존 위치 기준 위로 3px, 아래로는 내려가지 않음)
func _set_floating(on: bool) -> void:
	if on == _float_on:
		return
	_float_on = on
	if _float_tween:
		_float_tween.kill()
	var scale_y := _item_button.scale.y
	if on:
		var up := -ITEM_FLOAT_DISTANCE / scale_y
		_float_tween = create_tween().set_loops()
		_float_tween.tween_property(_item, "position:y", up, ITEM_FLOAT_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_float_tween.tween_property(_item, "position:y", 0.0, ITEM_FLOAT_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_float_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_float_tween.tween_property(_item, "position:y", 0.0, ITEM_RETURN_DURATION)
