# 월드 축소 · 화면 확대 기반 (MAP-LAYOUT-01 STEP 04-R01 · STEP 05)
# 기본 실행 (옵션 없음) 은 기존 100% 방 좌표를 그대로 쓴다.
# 실행 옵션 `-- --dlayout` 을 주면 D안 150% 시험 화면 (카메라 배율 1.5, 축소 월드 821.33 x 400) 을 쓴다.
# 시험 저장은 tools/isolated_run.sh 로 격리해서 돌린다.
class_name WorldView
extends RefCounted

## D안 시험 배율 (단일 설정 지점). 125% 는 아직 배치가 없어 옵션으로 열지 않는다
const TRIAL_ZOOM := 1.5
## 화면(1280x720 논리 뷰포트) 위의 맵 영역. 기존 방 ROOM 과 같은 값
const MAP_SCREEN := Rect2(24, 24, 1232, 600)
## D안 축소 월드 논리 크기 (1232 / 1.5 x 600 / 1.5)
const D_WORLD := Rect2(0, 0, 821.3333, 400.0)
## 기존 100% 방 (선반 · 포탈 · 입고 좌표 원본)
const CLASSIC_ROOM := Rect2(24, 24, 1232, 600)
const CLASSIC_SHELVES := [Vector2(640, 180), Vector2(470, 180), Vector2(810, 180), Vector2(470, 330), Vector2(640, 330), Vector2(810, 330)]
const CLASSIC_DELIVERY := Rect2(580, 470, 120, 120)
const CLASSIC_INTAKE := [Rect2(60, 430, 490, 170), Rect2(730, 430, 490, 170)]
## D안 150% 초안 (보고서 2-3 과 같은 값). 선반 순서: 초기 3개 ②→③→①, 추가 ④→⑤→⑥
const D_SHELVES := [Vector2(318, 67), Vector2(501, 67), Vector2(135, 67), Vector2(684, 67), Vector2(60, 220), Vector2(761, 220)]
const D_DELIVERY := Rect2(350.67, 268, 120, 120)
const D_PLAYER := Vector2(410.67, 190)
## 입고 영역: 상단 선반 아래 · 포탈 왼쪽 · 오른쪽 (선반 · 포탈 · 벽과 겹치지 않게 임시 산정)
const D_INTAKE := [Rect2(130, 125, 200, 135), Rect2(491, 125, 200, 135)]


## 실행 옵션으로 D안 시험 화면을 켠다
static func d_layout() -> bool:
	return "--dlayout" in OS.get_cmdline_user_args()


## 카메라 배율 (기본 1.0, D안 시험 1.5)
static func zoom() -> float:
	return TRIAL_ZOOM if d_layout() else 1.0


## 월드 논리 크기 (화면 맵 영역을 zoom 으로 나눈 값)
static func logical_size(z: float = 1.0) -> Vector2:
	return MAP_SCREEN.size / z


## 월드 논리 좌표 → 화면 좌표 (맵 원점 24,24 기준)
static func to_screen(p: Vector2, z: float = 1.0) -> Vector2:
	return MAP_SCREEN.position + p * z


## 화면 좌표 → 월드 논리 좌표
static func to_world(p: Vector2, z: float = 1.0) -> Vector2:
	return (p - MAP_SCREEN.position) / z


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
