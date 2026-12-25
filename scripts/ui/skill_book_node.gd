# 스킬 노드 한 개: 아이콘 · 상태 그림 · 최대 레벨 링 · 선택 링 · 레벨 보석 (렌더링 순서 고정)
# 렌더링 순서: 연결선 (패널) → 아이콘 배경 → 스킬 아이콘 → 상태 링 (최대 레벨 금색 이중 링) → 선택 링 (보라) → 레벨 보석
extends Control

const SELECT_SCALE := 1.08
const HOVER_SCALE := 1.05
const PRESS_SCALE := 0.96
const LEARN_SCALE := 1.12
const SCALE_TIME := 0.15
const HOVER_TIME := 0.10
const PRESS_TIME := 0.12
const LEARN_TIME := 0.20
const GEM_SCALE := 1.2
const GEM_RETURN_TIME := 0.2
## 보석: 12px, 중심 간격 15px (1536×864 기준)
const GEM_SIZE := Vector2(12, 12)
const GEM_SPACING := 15.0
## 최대 레벨 링 (임시 렌더링): 얇은 금색 이중 테두리 + 상단 중앙 마름모 1개
const MAX_OUTER := Color("#D9A441")
const MAX_INNER := Color("#FFE39A")
## 선택 링 (임시 렌더링): 보라색 외곽 링 + 상하좌우 마름모. 노드보다 약 18% 큰 외경
const SEL_LIGHT := Color("#D8A4FF")
const SEL_DARK := Color("#572970")
const SEL_OUTER := 1.18
## 선택 링 마름모가 링 중심선 밖으로 튀어나오는 거리 (마름모 반폭 4px)
const SEL_DIAMOND := 4.0


## 노드 본체가 보일 수 있는 최대 반경 (중심에서 가장 바깥 픽셀까지).
## 선택 링 (1.18배 + 마름모 4px) 에 선택 상태 배율 (1.08) 과 습득 펄스 배율 (1.12) 중 큰 값을 곱한다.
static func body_reach(diameter: float) -> float:
	return (diameter * 0.5 * SEL_OUTER + SEL_DIAMOND) * maxf(SELECT_SCALE, LEARN_SCALE)


## 노드 중심에서 보석 중심까지의 거리. 보석은 노드 본체와 함께 움직이지 않고 (고정), 보석 자체 펄스 (1.2배) 의 반높이를 여유로 잡는다.
## 평상시 선택 상태에서는 보석 윗변과 선택 링 사이 약 2.9px 여백이 남고, 습득 펄스 (1.12 · 보석 1.2) 순간에만 맞닿는다 (0.2초).
## 보석은 노드 본체 안에 있어서 선택 · 호버 · 습득 확대와 같이 움직인다. 그래서 선택 링 아랫 마름모 끝에서 2px 띄운 자리에 둔다
const GEM_GAP := 2.0
static func gem_center_offset(diameter: float) -> float:
	return diameter * 0.5 * SEL_OUTER + SEL_DIAMOND + GEM_GAP + GEM_SIZE.y * 0.5


## 보석 아랫변 (보석 펄스 포함). 연결선은 이 아래에서 재개한다.
static func gem_bottom_offset(diameter: float) -> float:
	return gem_center_offset(diameter) + GEM_SIZE.y * 0.5 * GEM_SCALE

var _visual := Control.new()
var _body := Control.new()
var _icon: TextureRect
var _frame: TextureRect
var _previous: TextureRect
var _max_ring: Control
var _selection: Control
var _gems: Array[TextureRect] = []
var _gem_tweens: Dictionary[int, Tween] = {}
var _scale_tween: Tween
var _frame_tween: Tween
var _level := -1
var _selected := false
var _hover := false
var _is_max := false


func setup(diameter: float, max_level: int) -> void:
	size = Vector2.ONE * diameter
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body.size = size
	_body.pivot_offset = size * 0.5
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_body.add_child(_visual)
	_visual.size = size
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = _layer(_visual, 1.0)
	_previous = _layer(_visual, 1.0)
	_frame = _layer(_visual, 1.0)
	_max_ring = _overlay(_body, size, _draw_max_ring)
	_selection = _overlay(_body, size * 1.5, _draw_selection)
	_selection.position = (size - _selection.size) * 0.5
	_selection.hide()
	var gem_y := size.y * 0.5 + gem_center_offset(size.x)
	for i in max_level:
		var gem := _image(GEM_SIZE)
		gem.position = Vector2(size.x * 0.5 + (i - (max_level - 1) * 0.5) * GEM_SPACING, gem_y) - GEM_SIZE * 0.5
		gem.pivot_offset = GEM_SIZE * 0.5
		_body.add_child(gem)
		_gems.append(gem)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	gui_input.connect(_on_gui_input)


## 미습득 아이콘: 회색 + 아이콘 안쪽만 흐림. 알파 경계는 원본 그대로 두어 번짐이 바깥으로 새지 않게 한다
const UNLEARNED_SHADER := """
shader_type canvas_item;
uniform float blur_px = 2.5;
uniform float grey = 0.85;
uniform float dim = 0.55;
void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE * blur_px * 0.5;
	vec4 acc = vec4(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			acc += texture(TEXTURE, UV + vec2(float(x), float(y)) * step_uv);
		}
	}
	acc /= 25.0;
	float lum = dot(acc.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = mix(acc.rgb, vec3(lum), grey) * dim;
	COLOR = vec4(rgb, texture(TEXTURE, UV).a);
}
"""
static var _unlearned: ShaderMaterial


## 미습득 아이콘 재질 (모든 노드와 상세창이 같은 재질을 쓴다)
static func unlearned_material() -> ShaderMaterial:
	if _unlearned == null:
		var shader := Shader.new()
		shader.code = UNLEARNED_SHADER
		_unlearned = ShaderMaterial.new()
		_unlearned.shader = shader
	return _unlearned


## 미습득이면 흐린 회색 아이콘, 습득하면 원래 아이콘 (상태 링 · 보석은 그대로)
func set_mystery(on: bool) -> void:
	var target: ShaderMaterial = unlearned_material() if on else null
	if _icon.material == target:
		return
	_icon.material = target


func _image(dimensions: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.size = dimensions
	return image


func _layer(parent: Control, factor: float) -> TextureRect:
	var image := _image(size * factor)
	image.position = (size - image.size) * 0.5
	parent.add_child(image)
	return image


func _overlay(parent: Control, dimensions: Vector2, painter: Callable) -> Control:
	var layer := Control.new()
	layer.size = dimensions
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.draw.connect(painter.bind(layer))
	parent.add_child(layer)
	return layer


## 최대 레벨 링: 금색 이중 테두리 (바깥 얇은 금색, 안쪽 밝은 금색) + 상단 중앙 마름모 1개
func _draw_max_ring(layer: Control) -> void:
	var c := size * 0.5
	var r := size.x * 0.5
	layer.draw_arc(c, r + 1.0, 0.0, TAU, 96, MAX_OUTER, 2.0, true)
	layer.draw_arc(c, r - 3.0, 0.0, TAU, 96, MAX_INNER, 1.5, true)
	var top := Vector2(c.x, c.y - r - 3.0)
	layer.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -4), top + Vector2(3.5, 0), top + Vector2(0, 4), top + Vector2(-3.5, 0)]), MAX_INNER)


## 선택 링: 보라색 외곽 링 + 상하좌우 작은 마름모 (투명한 내부)
func _draw_selection(layer: Control) -> void:
	var c := layer.size * 0.5
	var r := size.x * 0.5 * SEL_OUTER
	layer.draw_arc(c, r, 0.0, TAU, 96, SEL_DARK, 4.0, true)
	layer.draw_arc(c, r, 0.0, TAU, 96, SEL_LIGHT, 2.5, true)
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var p: Vector2 = c + dir * r
		layer.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -SEL_DIAMOND), p + Vector2(SEL_DIAMOND, 0), p + Vector2(0, SEL_DIAMOND), p + Vector2(-SEL_DIAMOND, 0)]), SEL_LIGHT)


func _on_hover(inside: bool) -> void:
	_hover = inside
	_animate_scale(_target_scale(), HOVER_TIME if inside else SCALE_TIME)


## 선택 > 마우스 hover: 선택 상태가 hover 확대보다 우선
func _target_scale() -> float:
	if _selected:
		return SELECT_SCALE
	return HOVER_SCALE if _hover else 1.0


func _animate_scale(target: float, time: float) -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(_body, "scale", Vector2.ONE * target, time)


## 클릭 시 눌림 후 현재 상태 크기로 복귀
func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _scale_tween:
			_scale_tween.kill()
		_scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_scale_tween.tween_property(_body, "scale", Vector2.ONE * PRESS_SCALE, PRESS_TIME * 0.5)
		_scale_tween.tween_property(_body, "scale", Vector2.ONE * _target_scale(), PRESS_TIME * 0.5)


## 스킬 습득 (레벨 상승): 1.12 → 현재 크기
func _learn_pulse() -> void:
	if _scale_tween:
		_scale_tween.kill()
	_body.scale = Vector2.ONE * LEARN_SCALE
	_scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(_body, "scale", Vector2.ONE * _target_scale(), LEARN_TIME)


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
			_frame_tween.tween_property(_frame, "modulate:a", 1.0, SCALE_TIME)
			_frame_tween.tween_callback(func() -> void: _previous.texture = null)
	var is_max := _gems.size() > 0 and level >= _gems.size()
	if is_max != _is_max:
		_is_max = is_max
		_max_ring.visible = is_max
		_max_ring.queue_redraw()
	if selected != _selected:
		_selected = selected
		_selection.visible = selected
		_selection.queue_redraw()
		_animate_scale(_target_scale(), SCALE_TIME)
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
	if _level >= 0 and level > _level:
		_learn_pulse()
	_level = level
