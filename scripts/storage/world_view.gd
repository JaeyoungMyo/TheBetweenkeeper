# 월드 축소 · 화면 확대 기반 (MAP-LAYOUT-01 STEP 04-R01 · STEP 05)
# 대표 승인 (2026-12-19): 150% D안을 기본 게임 경로로 적용. 옵션 없음.
class_name WorldView
extends RefCounted

## D안 시험 배율 (단일 설정 지점). 125% 는 아직 배치가 없어 옵션으로 열지 않는다
const TRIAL_ZOOM := 1.5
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
## 전달 영역 120 x 120 (150% 기준 원래 크기로 복구)
const D_DELIVERY := Rect2(350.67, 190, 120, 120)
const D_PLAYER := Vector2(410.67, 160)
## 입고 영역: 상단 선반 아래 · 포탈 왼쪽 · 오른쪽 (선반 · 포탈 · 벽과 겹치지 않게 임시 산정)
const D_INTAKE := [Rect2(120, 118, 210, 60), Rect2(491, 118, 210, 60)]


## 실행 옵션으로 D안 시험 화면을 켠다
static func d_layout() -> bool:
	return true  # 대표 승인 (2026-12-19): 옵션 없이 150% D안을 기본으로 적용


## 카메라 배율 (기본 1.0, D안 시험 1.5)
static func zoom() -> float:
	return TRIAL_ZOOM


## 월드 논리 크기 (화면 맵 영역을 zoom 으로 나눈 값)
static func logical_size(z: float = 1.0) -> Vector2:
	return MAP_SCREEN.size / z


## 월드 논리 좌표 → 화면 좌표 (맵 원점 24,24 기준)
static func to_screen(p: Vector2, z: float = 1.0) -> Vector2:
	return MAP_SCREEN.position + p * z


## 화면 좌표 → 월드 논리 좌표
static func to_world(p: Vector2, z: float = 1.0) -> Vector2:
	return (p - MAP_SCREEN.position) / z


## 창고 전체 영역을 논리 좌표로 (바닥 레이어 · 외곽 페이드 기준)
static func storage_area() -> Rect2:
	return Rect2(to_world(STORAGE_SCREEN.position, TRIAL_ZOOM), STORAGE_SCREEN.size / TRIAL_ZOOM)


## 바닥 표시 영역: 창고 영역에서 하단을 충돌 경계 (room) 에 맞춘다 (STEP05-R02, 이동 불가 띠 제거). 외곽 페이드도 이 영역 기준
static func floor_area() -> Rect2:
	var a := storage_area()
	var bottom := minf(a.end.y, room().end.y)
	return Rect2(a.position, Vector2(a.size.x, bottom - a.position.y))


static func room() -> Rect2:
	return D_WORLD if d_layout() else CLASSIC_ROOM


static func shelf_positions() -> Array:
	return D_SHELVES if d_layout() else CLASSIC_SHELVES


static func delivery_zone() -> Rect2:
	return D_DELIVERY if d_layout() else CLASSIC_DELIVERY


static func player_start() -> Vector2:
	return D_PLAYER if d_layout() else CLASSIC_ROOM.get_center()


static func intake_areas() -> Array:
	return D_INTAKE if d_layout() else CLASSIC_INTAKE
