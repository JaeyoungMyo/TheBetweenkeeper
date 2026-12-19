# 월드 축소 · 화면 확대 기반 (MAP-LAYOUT-01 STEP 04 시험 구현)
# 월드 논리 좌표를 화면 맵 영역에 배율 zoom 으로 옮긴다. 배율은 이 파일의 ZOOM 한 곳에서만 바꾼다.
# 기본값 1.0 이면 기존 방 (ROOM 1232 x 600 논리 = 화면) 과 같다. 1.25 · 1.5 는 시험값 (확정 아님).
class_name WorldView
extends RefCounted

## 단일 설정 지점. 현재 게임 경로는 1.0 을 쓴다 (축소 월드 배치는 STEP 05~07 에서 확정)
const ZOOM := 1.0
## 화면(1280x720 논리 뷰포트) 위의 맵 영역. StorageRoom.ROOM 과 같은 값
const MAP_SCREEN := Rect2(24, 24, 1232, 600)


## 배율에 따른 월드 논리 크기 (화면 맵 영역을 zoom 으로 나눈 값)
static func logical_size(zoom: float = ZOOM) -> Vector2:
	return MAP_SCREEN.size / zoom


## 월드 논리 좌표 → 화면 좌표
static func to_screen(p: Vector2, zoom: float = ZOOM) -> Vector2:
	return MAP_SCREEN.position + p * zoom


## 화면 좌표 → 월드 논리 좌표 (to_screen 의 역)
static func to_world(p: Vector2, zoom: float = ZOOM) -> Vector2:
	return (p - MAP_SCREEN.position) / zoom


## 월드 노드에 적용할 배율 벡터
static func scale_vec(zoom: float = ZOOM) -> Vector2:
	return Vector2(zoom, zoom)
