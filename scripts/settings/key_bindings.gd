# 키 재지정 규칙 (순수 함수). 다시 정할 수 있는 동작 · 고정 키 · 겹치면 교환 (KEY-01~05)
class_name KeyBindings
extends RefCounted

## 키 배치 판. 저장된 키가 이 판보다 옛것이면 버리고 기본값으로 시작한다 (보자기 창 6단계: WASD · Space · 1)
const VERSION := 2

## 다시 정할 수 있는 동작과 기본 키 (순서 = 설정창 표시 순서). 선반 조작은 마우스로만 한다 (KEY-14)
const DEFAULTS := {
	"move_up": KEY_W,
	"move_down": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"interact": KEY_SPACE,
	"open_shelf": KEY_E,
	"dash": KEY_SHIFT,
	"find_same": KEY_1,
	"auto_pick": KEY_2,
	"auto_sort": KEY_3,
	"time_stop": KEY_4,
}

## 설정창에 보이는 이름 (번역 키 = 한국어 원문)
const LABELS := {
	"move_up": "위로 이동",
	"move_down": "아래로 이동",
	"move_left": "왼쪽으로 이동",
	"move_right": "오른쪽으로 이동",
	"interact": "줍기",
	"open_shelf": "보자기 창 열기 · 닫기",
	"dash": "대시 (스킬)",
	"find_same": "같은 아이템 찾기 (스킬)",
	"auto_pick": "자동 줍기 (스킬)",
	"auto_sort": "자동 정리 (스킬)",
	"time_stop": "시간 정지 (스킬)",
}

## 바꿀 수 없는 동작 (설정창에 보이기만 한다): [이름, 키 표시]
const FIXED_ROWS := [
	["메뉴", "ESC"],
	["리롤", "R"],
	["넘기기 · 구매", "Enter"],
	["개발용 메뉴", "F1"],
]

## 고정 동작이 쓰는 키: 재지정에 쓸 수 없다 (KEY-12). 숫자 1 · 2 · 3 · 4 는 액티브 스킬 기본 키
const FIXED_KEYS := [
	KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_F1,
]


static func defaults() -> Dictionary:
	return DEFAULTS.duplicate()


## 저장값을 읽을 때: 모르는 동작 · 고정 키 · 중복은 버리고 기본값으로 채운다
static func sanitize(binds: Dictionary) -> Dictionary:
	var out := defaults()
	var used := {}
	for action in DEFAULTS:
		if not binds.has(action):
			continue
		var v: Variant = binds[action]
		var key := int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0
		if key <= 0 or FIXED_KEYS.has(key) or used.has(key):
			continue
		out[action] = key
		used[key] = true
	# 기본값으로 채운 것과 겹치면 전부 기본값으로 (안전)
	var seen := {}
	for action in out:
		if seen.has(out[action]):
			return defaults()
		seen[out[action]] = true
	return out


## action 에 key 를 정한다. 결과: {ok, binds, swapped (교환한 동작 또는 ""), reason}
## 고정 키는 거부, 다른 동작이 쓰던 키면 두 동작의 키를 맞바꾼다 (KEY-04)
static func rebind(binds: Dictionary, action: String, key: int) -> Dictionary:
	var out := binds.duplicate()
	if not DEFAULTS.has(action):
		return {"ok": false, "binds": out, "swapped": "", "reason": "unknown_action"}
	if FIXED_KEYS.has(key):
		return {"ok": false, "binds": out, "swapped": "", "reason": "fixed_key"}
	var old := int(out[action])
	var swapped := ""
	for other in out:
		if other != action and int(out[other]) == key:
			out[other] = old
			swapped = other
			break
	out[action] = key
	return {"ok": true, "binds": out, "swapped": swapped, "reason": ""}


## 방향 입력 (PLAY-FIX-01-P20): 메뉴 · 팝업 · 도감 등 모든 UI 방향 액션 (ui_*) 은 WASD 와 방향키를 둘 다 받는다.
## 이 표는 고정이다 (메뉴 조작 키는 재지정 대상이 아님)
const UI_DIRECTION_KEYS := {
	"ui_up": [KEY_W, KEY_UP],
	"ui_down": [KEY_S, KEY_DOWN],
	"ui_left": [KEY_A, KEY_LEFT],
	"ui_right": [KEY_D, KEY_RIGHT],
}

## 인게임 이동 (move_*) 의 방향키 보조 키. 재지정한 주 키 (WASD 기본) 는 그대로 두고 방향키를 덧붙인다.
## 방향키가 다른 동작의 주 키로 쓰이면 덧붙이지 않는다 (키 하나가 두 동작을 움직이지 않게)
const MOVE_ARROW_KEYS := {
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
}


## 실제 입력 맵에 반영한다 (주 키 + 방향 입력 보조 키)
static func apply_to_input_map(binds: Dictionary) -> void:
	for action in binds:
		_set_key(action, int(binds[action]))
	apply_direction_aliases(binds)


## WASD · 방향키 동등 입력을 입력 맵에 채운다. 이미 있는 키는 다시 넣지 않는다 (여러 번 불러도 안전)
static func apply_direction_aliases(binds: Dictionary) -> void:
	for action in UI_DIRECTION_KEYS:
		for key in UI_DIRECTION_KEYS[action]:
			_add_key_if_missing(action, key)
	var taken := {}
	for action in binds:
		taken[int(binds[action])] = true
	for action in MOVE_ARROW_KEYS:
		var arrow: int = MOVE_ARROW_KEYS[action]
		if taken.has(arrow) and int(binds.get(action, 0)) != arrow:
			continue
		_add_key_if_missing(action, arrow)


static func _add_key_if_missing(action: String, key: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev.physical_keycode == key or ev.keycode == key):
			return
	var added := InputEventKey.new()
	added.physical_keycode = key
	InputMap.action_add_event(action, added)


static func _set_key(action: String, key: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


static func key_name(key: int) -> String:
	return OS.get_keycode_string(key)
