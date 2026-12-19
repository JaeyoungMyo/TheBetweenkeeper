# 키 재지정 규칙 (순수 함수). 다시 정할 수 있는 동작 · 고정 키 · 겹치면 교환 (KEY-01~05)
# PLAY-FIX-01-P20-R01: 방향 키 (WASD · 방향키) 충돌 방지 정책 · 표시와 입력을 같은 함수로 맞춤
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

## 방향 입력 (PLAY-FIX-01-P20): 메뉴 · 팝업 · 도감 등 모든 UI 방향 액션 (ui_*) 은 WASD 와 방향키를 둘 다 받는다.
## 이 표는 고정이다 (메뉴 조작 키는 재지정 대상이 아님)
const UI_DIRECTION_KEYS := {
	"ui_up": [KEY_W, KEY_UP],
	"ui_down": [KEY_S, KEY_DOWN],
	"ui_left": [KEY_A, KEY_LEFT],
	"ui_right": [KEY_D, KEY_RIGHT],
}

## 인게임 이동 (move_*) 과 방향키 보조 키. 방향키는 항상 해당 방향 이동에 묶여 있다 (누락 방지)
const MOVE_ARROW_KEYS := {
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
}

## 방향 키 (WASD · 방향키). 이동 동작만 쓸 수 있다 (충돌 방지 정책 R01)
const WASD_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D]
const ARROW_KEYS := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]

## 방향키 기호 (설정창 표시용)
const ARROW_SYMBOLS := {
	KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→",
}


static func defaults() -> Dictionary:
	return DEFAULTS.duplicate()


static func is_move_action(action: String) -> bool:
	return MOVE_ARROW_KEYS.has(action)


static func is_direction_key(key: int) -> bool:
	return WASD_KEYS.has(key) or ARROW_KEYS.has(key)


## action 이 key 를 쓸 수 없는 이유 ("" = 가능). 방향 키 충돌 방지 정책 (R01):
## - 고정 키는 거부 (fixed_key)
## - 방향 키 (WASD · 방향키) 는 이동 동작만 쓴다 (direction_reserved)
## - 방향키는 그 방향의 이동 동작만 쓴다 (arrow_reserved)
static func conflict_reason(action: String, key: int) -> String:
	if FIXED_KEYS.has(key):
		return "fixed_key"
	if not is_move_action(action) and is_direction_key(key):
		return "direction_reserved"
	if is_move_action(action) and ARROW_KEYS.has(key) and int(MOVE_ARROW_KEYS[action]) != key:
		return "arrow_reserved"
	return ""


## 저장값을 읽을 때: 모르는 동작 · 고정 키 · 중복 · 방향 키 충돌은 버리고 기본값으로 채운다
static func sanitize(binds: Dictionary) -> Dictionary:
	var out := defaults()
	var used := {}
	for action in DEFAULTS:
		if not binds.has(action):
			continue
		var v: Variant = binds[action]
		var key := int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0
		if key <= 0 or used.has(key) or conflict_reason(action, key) != "":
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
## 고정 키 · 방향 키 충돌은 거부 (reason 을 돌려준다, 묵시적 비활성화 없음). 다른 동작이 쓰던 키면 맞바꾼다 (KEY-04).
## 맞바꾼 결과가 상대 동작의 정책을 어기면 거부한다 (swap_conflict)
static func rebind(binds: Dictionary, action: String, key: int) -> Dictionary:
	var out := binds.duplicate()
	if not DEFAULTS.has(action):
		return {"ok": false, "binds": out, "swapped": "", "reason": "unknown_action"}
	var reason := conflict_reason(action, key)
	if reason != "":
		return {"ok": false, "binds": out, "swapped": "", "reason": reason}
	var old := int(out[action])
	var swapped := ""
	for other in out:
		if other != action and int(out[other]) == key:
			if conflict_reason(other, old) != "":
				return {"ok": false, "binds": binds.duplicate(), "swapped": "", "reason": "swap_conflict"}
			out[other] = old
			swapped = other
			break
	out[action] = key
	return {"ok": true, "binds": out, "swapped": swapped, "reason": ""}


## 방향 키 표시 문자열 (설정창 키캡). 실제 입력과 같은 키를 보인다: 주 키 / 방향키. 예: "W / ↑"
static func direction_label(binds: Dictionary, action: String) -> String:
	var parts: Array[String] = []
	for key in move_keys(binds, action):
		parts.append(ARROW_SYMBOLS[key] if ARROW_SYMBOLS.has(key) else key_name(key))
	return " / ".join(parts)


## 이동 동작이 실제로 받는 키 목록 (주 키 + 방향키). 표시와 입력이 이 목록을 함께 쓴다
static func move_keys(binds: Dictionary, action: String) -> Array:
	var keys: Array = [int(binds[action])]
	if is_move_action(action) and not keys.has(int(MOVE_ARROW_KEYS[action])):
		keys.append(int(MOVE_ARROW_KEYS[action]))
	return keys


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
	for action in MOVE_ARROW_KEYS:
		_add_key_if_missing(action, int(MOVE_ARROW_KEYS[action]))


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
