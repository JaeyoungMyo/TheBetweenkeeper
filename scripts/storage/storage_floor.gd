# 창고 바닥 레이어 (FLOOR-WALL-01 B06 STEP04-R01). 텍스처 · 페이드 폭 · 강도를 독립적으로 바꿀 수 있다.
class_name StorageFloor
extends RefCounted

const SHADER := preload("res://shaders/storage_floor.gdshader")
## 현재 테마: 사용자 제공 목재 바닥 타일 (384x256, 원본 크기 그대로 반복)
const THEME_TEXTURE := "res://assets/art/environment/floor/room/floor_b02_wood.png"
## 창고 외곽 검은 페이드 폭 (화면 px). 실제 캡처로 조정한 최종값은 보고서에 기록
const FADE_SCREEN_PX := 50.0
const FADE_INTENSITY := 1.0


## 창고 전체 영역 (논리 좌표) 을 덮는 바닥 ColorRect 를 만든다. 셰이더는 이 노드에만 붙는다
static func build(area: Rect2, texture: Texture2D = null, fade_screen_px: float = FADE_SCREEN_PX, intensity: float = FADE_INTENSITY) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = area.position
	rect.size = area.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var tex: Texture2D = texture if texture != null else load(THEME_TEXTURE)
	mat.set_shader_parameter("floor_tex", tex)
	mat.set_shader_parameter("tile_size", tex.get_size())
	mat.set_shader_parameter("area_size", area.size)
	mat.set_shader_parameter("fade_w", fade_screen_px / WorldView.zoom())
	mat.set_shader_parameter("intensity", intensity)
	rect.material = mat
	return rect
