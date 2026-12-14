class_name LastRequestMode
extends Node2D
## 진엔딩 5-2: 용사의 마지막 요청 (창고 모드) 의 진입 후 상태와 금빛 배달 포탈.
## - 창고 씬 (storage_room) 이 이 노드를 만들고 enter() 로 켠다. 저장 · 정산 · 보상은 하지 않는다 (5-3).
## - 완료는 "실제 플레이어 발이 포탈 영역에 들어온 순간" 한 번만 completion_requested 로 알린다.
##   클릭, Space, 타이머, 씬 시작 겹침, 눌린 키 상태는 완료가 아니다.
## - 완료 뒤 입력은 잠긴다. 저장 실패 같은 경우 retry() 로 다시 열 수 있다.
## - 전체 게임 일시정지 (tree pause) 를 쓰지 않는다.

signal completion_requested
signal fade_started
signal fade_finished

const POD_COLOR_PURPLE := Color(0.55, 0.36, 0.85)
const POD_COLOR_GOLD := Color(1.0, 0.84, 0.35)
const PULSE_SEC := 1.6

## 전역 차단 플래그: 켜진 동안 던전 진행 · 마법 효과 · 던전 UI 의 매 프레임 처리가 멈춘다 (autoload 는 씬과 무관하게 돈다)
static var running := false

var active := false
var _pod_rect := Rect2()
var _outside := true
var _completed := false
var _locked := false
var _pod: Polygon2D
var _glow: Polygon2D
var _tween: Tween


## 포탈 영역 = 기존 전달 영역 (방 좌표, DungeonUi.DELIVERY_SHELF 와 같은 값). 시작 위치가 영역 안이면 한 번 나간 뒤 다시 들어와야 완료된다.
func enter(pod_rect: Rect2, start_feet: Vector2) -> void:
	active = true
	_completed = false
	_locked = false
	_pod_rect = pod_rect
	_outside = not _pod_rect.has_point(start_feet)
	position = Vector2.ZERO
	running = true
	_build_visual()


## 발 위치 (feet) 로 완료를 판정한다. 새로 들어온 순간에만 true 를 주고 신호를 한 번 낸다.
func check_feet(feet: Vector2) -> bool:
	if not active or _completed or _locked:
		return false
	var inside := _pod_rect.has_point(feet)
	if inside and _outside:
		_outside = false
		_complete()
		return true
	_outside = not inside
	return false


func is_completed() -> bool:
	return _completed


func is_input_locked() -> bool:
	return _completed or _locked


func pod_rect() -> Rect2:
	return _pod_rect


## 5-3 이 저장 실패 시 다시 열 때 쓴다. 완료 상태를 풀고 다시 나갈 수 있게 한다.
func retry() -> void:
	if not active:
		return
	_completed = false
	_locked = false
	_outside = false


## 5-3 페이드 훅: 화이트 페이드 시작 · 끝. 이번 단계는 신호만 낸다 (실제 화면 페이드는 5-3).
func begin_fade() -> void:
	_locked = true
	fade_started.emit()


func end_fade() -> void:
	fade_finished.emit()


func exit() -> void:
	active = false
	running = false
	_completed = false
	_locked = false
	if _tween:
		_tween.kill()
	_tween = null
	for c in get_children():
		c.queue_free()
	_pod = null
	_glow = null


func _exit_tree() -> void:
	running = false


func _complete() -> void:
	_completed = true
	completion_requested.emit()


func _build_visual() -> void:
	for c in get_children():
		c.queue_free()
	_glow = Polygon2D.new()
	_glow.polygon = _rect_poly(_pod_rect.grow(10))
	_glow.color = Color(POD_COLOR_GOLD, 0.18)
	_glow.z_index = -1
	add_child(_glow)
	_pod = Polygon2D.new()
	_pod.polygon = _rect_poly(_pod_rect)
	_pod.color = POD_COLOR_PURPLE
	add_child(_pod)
	_tween = create_tween().set_loops()
	_tween.tween_property(_pod, "color", POD_COLOR_GOLD, PULSE_SEC * 0.5)
	_tween.tween_property(_pod, "color", POD_COLOR_PURPLE, PULSE_SEC * 0.5)


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	])
