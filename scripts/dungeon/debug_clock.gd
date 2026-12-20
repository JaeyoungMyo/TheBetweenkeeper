# 디버그 던전 시간 제어 (디버그 빌드 전용, F1 메뉴). DebugPlay 테스트 모드에서만 켜진다 (일반 던전은 항상 꺼짐).
# held (정지): 던전 진행 시계 (전투 · 쉬는 시간 · 보스 요청 시각 · 요청 제한시간 · 수면) 가 멈춘다. 기본값은 정지.
# auto_events (자동 이벤트): 재개했을 때 입고 · 자동 요청 · 단계 자동 전환을 허락할지. 기본값은 끔.
# 시계가 멈춰 있는 동안에는 타이머 값이 줄지 않으므로, 재개 때 쌓인 이벤트가 한꺼번에 터지지 않는다.
# SceneTree 전체 pause 는 쓰지 않는다 (이동 · 아이템 조작 · UI · 연출은 그대로 돈다).
class_name DebugClock
extends RefCounted

static var active := false
static var held := false
static var auto_events := false
## 요청 제한시간만 흐르게 한다 (던전 시계는 정지 유지). D06
static var quest_clock := false


## 디버그 던전 시작 시 호출: 정지 상태, 자동 이벤트 끔
static func enter() -> void:
	active = OS.is_debug_build()
	held = true
	auto_events = false
	quest_clock = false


## 디버그 테스트 모드 종료 시 호출: 모든 상태를 일반 값으로 되돌린다
static func exit() -> void:
	active = false
	held = false
	auto_events = false
	quest_clock = false


static func set_held(on: bool) -> void:
	held = on and active


## 던전 진행 시계가 멈춰 있는가 (디버그 던전 정지 중). 일반 던전에서는 항상 false
static func frozen() -> bool:
	return active and held


## 자동 이벤트 (입고 · 자동 요청 · 전투 · 쉬는 시간 · 수면 · 자동 판매 전환) 를 막는가.
## 정지 중이거나, 재개했어도 자동 이벤트를 끈 상태면 막힌다. 일반 던전에서는 항상 false
static func auto_blocked() -> bool:
	return active and (held or not auto_events)


static func time_text() -> String:
	if not active:
		return "디버그 던전이 아님 (시간 제어 없음)"
	return "시간: %s · 재개 시 자동 이벤트: %s" % ["정지" if held else "재개", "켬" if auto_events else "끔"]


## 요청 제한시간만 흐르는가 (던전 시계는 정지 중이어도). 디버그 던전 전용
static func quest_running() -> bool:
	return active and quest_clock
