extends Control

const SELECT_SCALE := 1.08
const SELECT_TIME := 0.15
const GEM_SCALE := 1.2
const GEM_RETURN_TIME := 0.2
const GEM_SIZE := Vector2(11, 11)
const GEM_SPACING := 13.0

var _visual := Control.new()
var _icon: TextureRect
var _frame: TextureRect
var _previous: TextureRect
var _selection: TextureRect
var _gems: Array[TextureRect] = []
var _gem_tweens: Dictionary[int, Tween] = {}
var _selection_tween: Tween
var _frame_tween: Tween
var _level := -1
var _selected := false


func setup(diameter: float, max_level: int, selection: Texture2D) -> void:
	size = Vector2.ONE * diameter
	_visual.size = size
	_visual.pivot_offset = size * 0.5
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	_icon = _layer(1.0)
	_previous = _layer(1.0)
	_frame = _layer(1.0)
	_selection = _image(size * 1.2)
	_selection.position = (size - _selection.size) * 0.5
	add_child(_selection)
	_selection.texture = selection
	_selection.hide()
	for i in max_level:
		var gem := _image(GEM_SIZE)
		gem.position = Vector2(size.x / 2.0 + (i - (max_level - 1) * 0.5) * GEM_SPACING, diameter * 1.1 + 7.0) - GEM_SIZE * 0.5
		gem.pivot_offset = GEM_SIZE * 0.5
		add_child(gem)
		_gems.append(gem)


func _image(dimensions: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.size = dimensions
	return image


func _layer(factor: float) -> TextureRect:
	var image := _image(size * factor)
	image.position = (size - image.size) * 0.5
	_visual.add_child(image)
	return image


func update_state(icon: Texture2D, frame: Texture2D, empty: Texture2D, filled: Texture2D, level: int, selected: bool) -> void:
	_icon.texture = icon
	if frame != _frame.texture:
		if _frame_tween:
			_frame_tween.kill()
		_previous.texture = _frame.texture
		_frame.texture = frame
		_frame.modulate.a = 1.0
		if _previous.texture:
			_frame.modulate.a = 0.0
			_frame_tween = create_tween()
			_frame_tween.tween_property(_frame, "modulate:a", 1.0, SELECT_TIME)
			_frame_tween.tween_callback(func() -> void: _previous.texture = null)
	if selected != _selected:
		_selected = selected
		_selection.visible = selected
		if _selection_tween:
			_selection_tween.kill()
		_selection_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_selection_tween.tween_property(_visual, "scale", Vector2.ONE * (SELECT_SCALE if selected else 1.0), SELECT_TIME)
	for i in _gems.size():
		var gem := _gems[i]
		gem.texture = filled if i < level else empty
		if i >= level and _gem_tweens.has(i):
			_gem_tweens[i].kill()
			_gem_tweens.erase(i)
			gem.scale = Vector2.ONE
		elif _level >= 0 and i >= _level and i < level:
			gem.scale = Vector2.ONE * GEM_SCALE
			var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(gem, "scale", Vector2.ONE, GEM_RETURN_TIME)
			_gem_tweens[i] = tween
	_level = level
