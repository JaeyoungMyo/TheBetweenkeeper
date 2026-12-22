# 월드 축소 · 화면 확대 기반 (MAP-LAYOUT-01 STEP 04-R01 · STEP 05)
# 대표 승인 (2026-12-19): 150% D안을 기본 게임 경로로 적용. 옵션 없음.
# MAP-LAYOUT-01-R03 (2026-12-20): 기본 배율 150% → 135%. 배율 의존 고정값은 전부 zoom() 으로 환산한다.
class_name WorldView
extends RefCounted

## 기본 배율 (단일 설정 지점). 125% 는 아직 배치가 없어 옵션으로 열지 않는다
const TRIAL_ZOOM := 1.35
## D안 좌표 원본을 산정한 배율 (아래 D_* 값은 이 배율의 논리 좌표 = 화면 기준 px / REF_ZOOM)
const REF_ZOOM := 1.5
## 창고 전체 화면 영역 (0~1280 x 0~560). 용사 영역은 제외
const STORAGE_SCREEN := Rect2(0, 0, 1280, 560)
## 화면(1280x720 논리 뷰포트) 위의 맵 영역. 기존 방 ROOM 과 같은 값
const MAP_SCREEN := Rect2(24, 48, 1232, 488)
## 기존 100% 방 (선반 · 포탈 · 입고 좌표 원본)
const CLASSIC_ROOM := Rect2(24, 24, 1232, 600)
const CLASSIC_SHELVES := [Vector2(640, 180), Vector2(470, 180), Vector2(810, 180), Vector2(470, 330), Vector2(640, 330), Vector2(810, 330)]
const CLASSIC_DELIVERY := Rect2(580, 470, 120, 120)
const CLASSIC_INTAKE := [Rect2(60, 430, 490, 170), Rect2(730, 430, 490, 170)]
## D안 기준 좌표 (REF_ZOOM 1.5 의 논리 좌표). 선반 순서: 초기 3개 ②→③→①, 추가 ④→⑤→⑥
## 상단 선반을 화면 25px 위로 올린다 (MAP-LAYOUT-02). 35px 는 선반 윗변이 맵 윗변 (화면 48px) 을 넘어 HUD 를 침범하므로 25px 로 정했다
const D_SHELF_UP := 30.0 / REF_ZOOM
const D_SHELF_TOP_Y := 60.0 - D_SHELF_UP
const D_SHELVES := [Vector2(345.67, D_SHELF_TOP_Y), Vector2(475.67, D_SHELF_TOP_Y), Vector2(215.67, D_SHELF_TOP_Y), Vector2(605.67, D_SHELF_TOP_Y), Vector2(60, 200), Vector2(761, 200)]
## 전달 영역 120 x 120 (기준 배율 150% 의 원래 크기)
const D_DELIVERY := Rect2(350.67, 190, 120, 120)
const D_PLAYER := Vector2(410.67, 160)
## 입고 영역: 상단 선반 아래 · 포탈 왼쪽 · 오른쪽
## 선반이 올라간 만큼 입고 영역 윗변도 올린다 (선반 아래 간격 15 유지, MAP-LAYOUT-02)
const D_INTAKE := [Rect2(120, 118 - D_SHELF_UP, 210, 60 + D_SHELF_UP), Rect2(491, 118 - D_SHELF_UP, 210, 60 + D_SHELF_UP)]
## 벽 두께 · 전달 앞쪽 여백 · 입고 낙하 위쪽 여백 (기준 배율 기준 논리 값)
const D_WALL_T := 20.0
const D_PORTAL_FRONT := 14.0
const D_DROP_ABOVE := 40.0


## 실행 옵션으로 D안 시험 화면을 켠다
static func d_layout() -> bool:
	return true  # 대표 승인 (2026-12-19): 옵션 없이 D안을 기본으로 적용


## 카메라 배율 (기본 1.0, D안 기본 1.35)
static func zoom() -> float:
	return TRIAL_ZOOM


## 기준 배율 대비 환산 계수: 기준 px 를 현재 배율의 논리 좌표로 바꾼다
static func k() -> float:
	return REF_ZOOM / zoom()


static func _sc(r: Rect2) -> Rect2:
	return Rect2(r.position * k(), r.size * k())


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
	return Rect2(to_world(STORAGE_SCREEN.position, zoom()), STORAGE_SCREEN.size / zoom())


## 바닥 표시 영역: 창고 영역에서 하단을 충돌 경계 (room) 에 맞춘다. 외곽 페이드도 이 영역 기준
static func floor_area() -> Rect2:
	var a := storage_area()
	var bottom := minf(a.end.y, room().end.y)
	return Rect2(a.position, Vector2(a.size.x, bottom - a.position.y))


## 자동 아이템 낙하 전용 영역 (ITEM-DROP-AREA-01): 아이템 중심이 놓일 수 있는 범위 (논리 좌표).
## 바닥 페이드가 실제로 걸치는 변 (좌 · 우 · 하) 은 페이드 폭 + 아이템 반지름 (외곽선 여유 포함) 만큼 안쪽으로 들인다.
## 페이드가 없는 변 (상) 은 기존 바닥 한계 (play_floor) 를 그대로 쓴다. 이동 · 충돌 · 수동 배치 영역은 바꾸지 않는다.
## item_half: 아이템 본체 반지름 + 외곽선 여유 (호출자가 넘긴다)
static func auto_drop_zone(item_half: float) -> Rect2:
	var play := play_floor()
	var fade := floor_area()
	var margin := StorageFloor.FADE_SCREEN_PX / zoom() + item_half
	var left := maxf(play.position.x + item_half, fade.position.x + margin)
	var top := play.position.y + item_half
	var right := minf(play.end.x - item_half, fade.end.x - margin)
	var bottom := minf(play.end.y - item_half, fade.end.y - margin)
	return Rect2(left, top, right - left, bottom - top)


## 방 (충돌 경계): 맵 영역 전체. 배율이 바뀌면 논리 크기가 함께 바뀐다
static func room() -> Rect2:
	return Rect2(Vector2.ZERO, logical_size(zoom())) if d_layout() else CLASSIC_ROOM


## 플레이어 스프라이트 최대 외곽 (원점 기준 논리 y, 모든 프레임 중 최상단 = player_down_dash_jump, 측정값).
## 스프라이트 위치 y -25.5, 배율 0.0575 기준. 머리가 화면 상단 (y 0) 에 닿는 원점 y 를 상단 이동 한계로 쓴다 (MAP-LAYOUT-01-R04-R01)
const HEAD_TOP_LOCAL := -59.34
## 플레이어 충돌체 반 높이 (20 x 20)
const PLAYER_HALF := 10.0


## 원점 y 의 최소값: 머리 상단이 화면 y 0 에 닿는다 (맵 상단 48px 기준 논리 환산)
static func player_top_y() -> float:
	return -HEAD_TOP_LOCAL - MAP_SCREEN.position.y / zoom()


## 상단 벽의 아래 모서리 (논리 y): 플레이어 충돌체 윗변이 여기에 닿는다
static func wall_bottom_y() -> float:
	return player_top_y() - PLAYER_HALF


## 아이템이 놓일 수 있는 바닥 영역: 플레이어가 닿을 수 있는 영역과 같게 (위쪽 한계 아래)
static func play_floor() -> Rect2:
	var r := room()
	var top := player_top_y()
	return Rect2(r.position.x, top, r.size.x, r.end.y - top)


## 벽 두께 (화면상 두께를 배율과 무관하게 유지)
static func wall_t() -> float:
	return D_WALL_T * k() if d_layout() else D_WALL_T


static func portal_front() -> float:
	return D_PORTAL_FRONT * k() if d_layout() else D_PORTAL_FRONT


static func drop_above() -> float:
	return D_DROP_ABOVE * k() if d_layout() else D_DROP_ABOVE


static func shelf_positions() -> Array:
	if not d_layout():
		return CLASSIC_SHELVES
	var out: Array = []
	for c: Vector2 in D_SHELVES:
		out.append(c * k())
	return out


## 포탈 (전달 영역) 크기 배율. 중심을 유지한 채 줄인다 (0.24.4: 75%)
const DELIVERY_ZONE_SCALE := 0.75
## 포탈 중심을 화면 12px 아래로 내린다 (MAP-LAYOUT-02)
const D_PORTAL_DROP := 12.0 / REF_ZOOM


## 포탈 기준 좌표 (REF_ZOOM 논리): 원본 120 → 75%, 중심 하향 이동
static func delivery_d() -> Rect2:
	var c := D_DELIVERY.get_center() + Vector2(0, D_PORTAL_DROP)
	var size := D_DELIVERY.size * DELIVERY_ZONE_SCALE
	return Rect2(c - size / 2.0, size)


static func delivery_zone() -> Rect2:
	return _sc(delivery_d()) if d_layout() else CLASSIC_DELIVERY


static func player_start() -> Vector2:
	return D_PLAYER * k() if d_layout() else CLASSIC_ROOM.get_center()


static func intake_areas() -> Array:
	if not d_layout():
		return CLASSIC_INTAKE
	var out: Array = []
	for r: Rect2 in D_INTAKE:
		out.append(_sc(r))
	return out


## 전달 영역 그림 (닫힘 · 열림) 의 논리 크기 · 위치. 판정 사각형 (delivery_zone) 을 기준으로 정한다.
## ref_px: 판정과 1:1 인 그림의 원본 픽셀 크기 (닫힘 그림 220 x 220, 불투명 전체). 열림 그림도 같은 축척을 쓴다
static func zone_floor_rect(tex_size: Vector2, ref_px: float = 220.0) -> Rect2:
	var r := delivery_zone()
	var s := r.size / ref_px
	var size := tex_size * s
	return Rect2(r.get_center() - size / 2.0, size)

