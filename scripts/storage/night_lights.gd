# 야간 조명 스프라이트 (CAMP-ATMOSPHERE-01 STEP02). 원형 그라데이션을 덧셈 블렌드로 올린다. 실제 램프 그림은 쓰지 않는다
class_name NightLights
extends RefCounted

## 그라데이션 텍스처 한 변 (px). 가장자리 (반지름) 가 텍스처의 절반에 닿는다
const TEX_SIZE := 256
## 그라데이션 기준 반지름 (텍스처 안 px). 스프라이트 크기 = 원하는 반지름 / HALF
const HALF := TEX_SIZE / 2.0

static var _tex: Texture2D = null


## 중심은 밝고 바깥으로 부드럽게 0 이 되는 원형 그라데이션 (한 번 만들어 재사용)
static func texture() -> Texture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.4, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = TEX_SIZE
		t.height = TEX_SIZE
		_tex = t
	return _tex


## 덧셈 블렌드 조명 스프라이트. strength 는 세기 (NightDim.PLAYER_STRENGTH 등). 색은 따뜻한 LIGHT_COLOR
static func make_sprite(strength: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture()
	s.centered = true
	s.modulate = Color(NightDim.LIGHT_COLOR.r * strength, NightDim.LIGHT_COLOR.g * strength, NightDim.LIGHT_COLOR.b * strength, 1.0)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mat
	return s


## 원형 조명 (반지름 radius, 월드 단위)
static func set_circle(s: Sprite2D, radius: float) -> void:
	s.scale = Vector2.ONE * (radius / HALF)


## 사각형 범위 조명 (선반). rect 는 월드 좌표 범위, 가로 · 세로로 margin 만큼 넓힌다. 아래쪽 (앞) 으로 살짝 치운다
static func set_rect(s: Sprite2D, rect: Rect2, margin: float) -> void:
	var w := rect.size.x + margin * 2.0
	var h := rect.size.y + margin * 2.0
	s.position = rect.get_center() + Vector2(0, rect.size.y * 0.12)
	s.scale = Vector2(w / (HALF * 2.0), h / (HALF * 2.0))
