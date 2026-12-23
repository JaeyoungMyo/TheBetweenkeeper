# 야간 조명 마스크 스프라이트 (CAMP-ATMOSPHERE-01 STEP02~03). 원형 그라데이션을 마스크에 쌓는다. 실제 램프 그림 · 발광은 쓰지 않는다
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
		# 중심 평탄 (0~0.55 는 완전 복원), 바깥으로 부드럽게 0 까지 (관리인 · 선반 중심부가 평상시 밝기에 가깝게)
		g.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.97), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = TEX_SIZE
		t.height = TEX_SIZE
		_tex = t
	return _tex


## 마스크용 조명 스프라이트. 흰색 그라데이션을 덧셈으로 쌓는다 (겹쳐도 1 에서 멈춘다). 색 · 발광은 주지 않는다
static func make_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture()
	s.centered = true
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
