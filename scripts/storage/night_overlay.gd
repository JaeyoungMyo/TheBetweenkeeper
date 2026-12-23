# 야간 덮개 (CAMP-ATMOSPHERE-01 STEP03). 바닥 위 전체 영역을 차가운 색으로 덮고, 조명 마스크 (SubViewport) 가 있는 곳만 덮개를 걷는다.
# 조명은 덧셈 대신 마스크에 쌓는다 (겹쳐도 1 에서 멈춘다). 마스크가 1 인 곳은 기존 그래픽 색이 그대로 나온다.
class_name NightOverlay
extends Node2D

## 야간 덮개: 아래 화면의 밝기만 가져와 차가운 색으로 옮긴다 (갈색 나무가 회청으로 바뀐다). 밝기는 (1 - dark) 로 줄이고,
## 마스크가 1 인 곳은 원래 색을 그대로 둔다. 조명 중첩은 마스크가 1 에서 멈추므로 과하게 밝아지지 않는다
const SHADER_CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D lit_mask : filter_linear, repeat_disable;
uniform float dark = 0.0;
uniform float level = 0.0;
uniform vec3 night_ratio = vec3(0.82, 0.78, 1.0);
void fragment() {
	vec3 scene = texture(screen_tex, SCREEN_UV).rgb;
	float lit = texture(lit_mask, UV).r;
	float lum = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 night = vec3(lum) * (1.0 - dark) * night_ratio;
	COLOR = vec4(mix(scene, night, (1.0 - lit) * level), 1.0);
}
"""

## 마스크에 그림의 불투명한 부분만 흰색으로 더한다
const CUTOUT_CODE := """
shader_type canvas_item;
render_mode blend_add;
void fragment() {
	COLOR = vec4(vec3(1.0), texture(TEXTURE, UV).a);
}
"""

var _cover: ColorRect
var _mask: SubViewport
var _mask_root: Node2D
var _mat: ShaderMaterial
var _zoom := 1.0
var _area := Rect2()
var _dark := -1.0


## area: 덮을 월드 영역 (논리 좌표). zoom: 화면 배율 (WorldView.zoom). 마스크 해상도는 화면 px 와 같다
func setup(area: Rect2, zoom: float) -> void:
	_area = area
	_zoom = zoom
	_cover = ColorRect.new()
	_cover.position = area.position
	_cover.size = area.size
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_cover.material = _mat
	_cover.visible = false
	add_child(_cover)
	_mask = SubViewport.new()
	_mask.transparent_bg = true
	_mask.disable_3d = true
	_mask.size = Vector2i(ceili(area.size.x * zoom), ceili(area.size.y * zoom))
	_mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mask)
	_mask_root = Node2D.new()
	_mask_root.scale = Vector2.ONE * zoom
	_mask_root.position = -area.position * zoom
	_mask.add_child(_mask_root)
	_mat.set_shader_parameter("lit_mask", _mask.get_texture())


## 원형 조명 (월드 좌표 중심, 반지름 px 는 화면 기준). 조명 스프라이트를 돌려준다 (관리인 조명처럼 따라다니는 경우)
func add_circle(center: Vector2, radius_px: float) -> Sprite2D:
	var s := NightLights.make_sprite()
	NightLights.set_circle(s, radius_px / _zoom)
	s.position = center
	_mask_root.add_child(s)
	return s


## 사각형 범위 조명 (선반). rect 는 월드 좌표, margin_px 는 화면 px 외곽 범위
func add_rect(rect: Rect2, margin_px: float) -> Sprite2D:
	var s := NightLights.make_sprite()
	NightLights.set_rect(s, rect, margin_px / _zoom)
	_mask_root.add_child(s)
	return s


## 그림 모양 그대로 덮개를 뚫는다 (전달 영역 포탈). 그림 층은 바꾸지 않고 밝기만 원래대로 둔다. 텍스처 · 위치는 set_cutout 이 맞춘다
func add_cutout() -> TextureRect:
	var c := TextureRect.new()
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = TextureRect.STRETCH_SCALE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = CUTOUT_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	c.material = mat
	_mask_root.add_child(c)
	return c


func set_cutout(c: TextureRect, tex: Texture2D, rect: Rect2) -> void:
	c.texture = tex
	c.position = rect.position
	c.size = rect.size
	refresh_mask()


## 마스크 안에 그리는 노드 (외곽선). 월드 좌표를 그대로 쓴다
func add_mask_node(n: Node2D) -> void:
	_mask_root.add_child(n)


## 휴식 진행률에 따라 덮개 세기를 맞춘다. 0 이면 덮개와 마스크 그리기를 모두 끈다 (평상시 비용 0)
func set_progress(progress: float) -> void:
	var lv := NightDim.level(progress)
	if is_equal_approx(lv, _dark):
		return
	_dark = lv
	_cover.visible = lv > 0.0
	_mask.render_target_update_mode = SubViewport.UPDATE_ONCE if lv > 0.0 else SubViewport.UPDATE_DISABLED
	_mat.set_shader_parameter("dark", NightDim.max_dark())
	_mat.set_shader_parameter("level", lv)
	_mat.set_shader_parameter("night_ratio", Vector3(NightDim.NIGHT_RATIO.r, NightDim.NIGHT_RATIO.g, NightDim.NIGHT_RATIO.b))


## 조명이 움직이거나 바뀌었을 때 마스크를 한 번 다시 그린다 (가만히 있으면 마스크를 그리지 않는다)
func refresh_mask() -> void:
	if _dark > 0.0:
		_mask.render_target_update_mode = SubViewport.UPDATE_ONCE


func current_dark() -> float:
	return maxf(_dark, 0.0)
