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
const GOLD_PORTAL_PATH := "res://assets/art/environment/floor/delivery_zone/open_gold.png"
## 일반 전달 포탈 그림의 기준 크기 (px): 이 크기가 판정 사각형에 대응한다 (WorldView.zone_floor_rect 와 같은 기준)
const PORTAL_REF_PX := 220.0

## 전역 차단 플래그: 켜진 동안 던전 진행 · 마법 효과 · 던전 UI 의 매 프레임 처리가 멈춘다 (autoload 는 씬과 무관하게 돈다)
static var running := false

var active := false
var _pod_rect := Rect2()
var _outside := true
var _completed := false
var _locked := false
var _pod: Node2D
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
	_reset_fade()
	_completed = false
	_locked = false
	_outside = false


## 화이트 페이드 (진엔딩 5-2 F). 투명 → 백색 1.2초, 백색 유지 0.6초 뒤 fade_finished.
## 정산 · 저장은 하지 않는다 (5-3 이 end_fade 호출 시점과 순서를 정한다). 중복 호출은 무시한다.
const FADE_IN_SEC := 1.2
const FADE_HOLD_SEC := 0.6
const FADE_OUT_SEC := 0.6
signal fade_ended

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _fade_tween: Tween


func begin_fade() -> void:
	if _fade_rect != null or not active:
		return  # 이미 진행 중이거나 끝난 페이드 (중복 Tween · 중복 신호 금지). end_fade 로만 걷는다
	_locked = true
	fade_started.emit()
	_ensure_fade_layer()
	_fade_rect.color.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, FADE_IN_SEC)
	_fade_tween.tween_interval(FADE_HOLD_SEC)
	_fade_tween.tween_callback(_on_white_reached)


## 백색 상태에서 밝게 되돌린다 (5-3 의 후속 처리가 끝난 뒤). 페이드 중이 아니면 바로 정리한다.
func end_fade() -> void:
	if _fade_rect == null:
		return
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, FADE_OUT_SEC)
	_fade_tween.tween_callback(_on_fade_cleared)


func _on_white_reached() -> void:
	_fade_tween = null
	fade_finished.emit()


func _on_fade_cleared() -> void:
	_fade_tween = null
	_drop_fade_layer()
	_locked = false
	fade_ended.emit()


func _ensure_fade_layer() -> void:
	if _fade_layer != null:
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 50  # 일반 HUD 위, 실패 안내는 5-3 에서 이 위에 두지 않는다
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(1, 1, 1, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func _drop_fade_layer() -> void:
	if _fade_layer != null:
		remove_child(_fade_layer)  # 즉시 트리에서 뺀다 (queue_free 는 프레임 끝에 실행)
		_fade_layer.queue_free()
	_fade_layer = null
	_fade_rect = null


## 저장 실패 등으로 되돌릴 때 페이드를 즉시 걷고 입력을 연다 (백색 화면에 갇히지 않음)
func _reset_fade() -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = null
	_drop_fade_layer()


func exit() -> void:
	active = false
	running = false
	_reset_fade()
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
	# P07-R02: 바닥 (z 0) 아래로 내려가면 번짐이 가려진다. z 0 에서 포탈 앞 순서로 그리고, 관리인 (z 1) 은 위에 남는다
	add_child(_glow)
	var gold := load(GOLD_PORTAL_PATH) as Texture2D
	if gold != null:
		# 황금 포탈 원화: 일반 열림 포탈과 같은 배율 · 중심으로 놓는다 (두 원화는 크기 · 여백이 같다). 판정 · 충돌은 전달 영역 그대로
		var sprite := Sprite2D.new()
		sprite.texture = gold
		sprite.centered = false
		sprite.scale = _pod_rect.size / PORTAL_REF_PX
		sprite.position = _pod_rect.get_center() - gold.get_size() * sprite.scale / 2.0
		_pod = sprite
		add_child(_pod)
		return
	var poly := Polygon2D.new()
	poly.polygon = _rect_poly(_pod_rect)
	poly.color = POD_COLOR_PURPLE
	_pod = poly
	add_child(_pod)
	_tween = create_tween().set_loops()
	_tween.tween_property(poly, "color", POD_COLOR_GOLD, PULSE_SEC * 0.5)
	_tween.tween_property(poly, "color", POD_COLOR_PURPLE, PULSE_SEC * 0.5)


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	])
