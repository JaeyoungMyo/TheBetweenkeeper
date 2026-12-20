# 월드 축소 · 화면 확대 기반 (MAP-LAYOUT-01 STEP 04-R01 · STEP 05)
# 대표 승인 (2026-12-19): 150% D안을 기본 게임 경로로 적용. 옵션 없음.
class_name WorldView
extends RefCounted

## 기준 배율 (배치 좌표 D_* 가 계산된 배율). 실제 배율은 current_zoom (125 / 135 / 150)
const TRIAL_ZOOM := 1.5
## 현재 배율. 기본은 150%. 캡처 · 비교용으로만 바꾼다 (FLOOR-WALL-01 B06 줌 비교)
static var current_zoom: float = TRIAL_ZOOM
## 배치 기준 원점 보정 (기준 배율에서 옛 맵 원점 24,48 과 같은 화면 위치를 유지하도록 논리 좌표로 환산)
const REF_OFFSET := Vector2(16, 32)
## 창고 전체 화면 영역 (0~1280 x 0~560). 용사 영역은 제외
const STORAGE_SCREEN := Rect2(0, 0, 1280, 560)
## 화면(1280x720 논리 뷰포트) 위의 맵 영역. 기존 방 ROOM 과 같은 값
const MAP_SCREEN := Rect2(24, 48, 1232, 488)
## D안 축소 월드 논리 크기 (1232 / 1.5 x 600 / 1.5)
const D_WORLD := Rect2(0, 0, 821.3333, 325.3333)
## 기존 100% 방 (선반 · 포탈 · 입고 좌표 원본)
const CLASSIC_ROOM := Rect2(24, 24, 1232, 600)
const CLASSIC_SHELVES := [Vector2(640, 180), Vector2(470, 180), Vector2(810, 180), Vector2(470, 330), Vector2(640, 330), Vector2(810, 330)]
const CLASSIC_DELIVERY := Rect2(580, 470, 120, 120)
const CLASSIC_INTAKE := [Rect2(60, 430, 490, 170), Rect2(730, 430, 490, 170)]
## D안 150% 초안 (보고서 2-3 과 같은 값). 선반 순서: 초기 3개 ②→③→①, 추가 ④→⑤→⑥
const D_SHELVES := [Vector2(345.67, 60), Vector2(475.67, 60), Vector2(215.67, 60), Vector2(605.67, 60), Vector2(60, 200), Vector2(761, 200)]
## 전달 영역 0.75 (기존 120 → 90, 2026-12-20 요청): 중심 유지 (410.67, 250)
const D_DELIVERY := Rect2(365.67, 205, 90, 90)
const D_PLAYER := Vector2(410.67, 160)
## 입고 영역: 상단 선반 아래 · 포탈 왼쪽 · 오른쪽 (선반 · 포탈 · 벽과 겹치지 않게 임시 산정)
const D_INTAKE := [Rect2(120, 118, 210, 60), Rect2(491, 118, 210, 60)]


## 실행 옵션으로 D안 시험 화면을 켠다
static func d_layout() -> bool:
	return true  # 대표 승인 (2026-12-19): 옵션 없이 150% D안을 기본으로 적용


## 현재 배율 (기본 1.5)
static func zoom() -> float:
	return current_zoom


## 기준 배율 좌표 → 현재 배율 논리 좌표. 화면 위치는 배율과 무관하게 같다 (여백 없이 화면 전체를 쓴다)
static func _ref(p: Vector2) -> Vector2:
	return (p + REF_OFFSET) * (TRIAL_ZOOM / current_zoom)


static func _ref_rect(r: Rect2) -> Rect2:
	return Rect2(_ref(r.position), r.size * (TRIAL_ZOOM / current_zoom))


## 월드 논리 크기 (화면 전체 창고 영역을 zoom 으로 나눈 값)
static func logical_size(z: float = 1.0) -> Vector2:
	return STORAGE_SCREEN.size / z


## 월드 논리 좌표 → 화면 좌표 (화면 원점 0,0)
static func to_screen(p: Vector2, z: float = 1.0) -> Vector2:
	return p * z


## 화면 좌표 → 월드 논리 좌표
static func to_world(p: Vector2, z: float = 1.0) -> Vector2:
	return p / z


## 창고 전체 영역 (논리). 화면 0~1280 x 0~560 을 그대로 덮는다 (바닥 레이어 · 방 경계)
static func storage_area() -> Rect2:
	return Rect2(Vector2.ZERO, STORAGE_SCREEN.size / current_zoom)


static func room() -> Rect2:
	return storage_area() if d_layout() else CLASSIC_ROOM


static func shelf_positions() -> Array:
	if not d_layout():
		return CLASSIC_SHELVES
	var out: Array = []
	for v: Vector2 in D_SHELVES:
		out.append(_ref(v))
	return out


static func delivery_zone() -> Rect2:
	return _ref_rect(D_DELIVERY) if d_layout() else CLASSIC_DELIVERY


static func player_start() -> Vector2:
	return _ref(D_PLAYER) if d_layout() else CLASSIC_ROOM.get_center()


static func intake_areas() -> Array:
	if not d_layout():
		return CLASSIC_INTAKE
	var out: Array = []
	for r: Rect2 in D_INTAKE:
		out.append(_ref_rect(r))
	return out
