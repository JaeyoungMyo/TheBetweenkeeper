# 키 재지정 규칙 (순수 함수). 다시 정할 수 있는 동작 · 고정 키 · 겹치면 교환 (KEY-01~05)
class_name KeyBindings
extends RefCounted

## 다시 정할 수 있는 동작과 기본 키 (순서 = 설정창 표시 순서)
const DEFAULTS := {
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"interact": KEY_X,
	"open_shelf": KEY_E,
	"drop_item": KEY_Z,
	"dash": KEY_SHIFT,
	"find_same": KEY_Q,
	"mark_item": KEY_SPACE,
}

## 설정창 · 조작 안내에 보이는 이름 (번역 키 = 한국어 원문)
const LABELS := {
	"move_up": "위로 이동",
	"move_down": "아래로 이동",
	"move_left": "왼쪽으로 이동",
	"move_right": "오른쪽으로 이동",
	"interact": "줍기 · 선반에서 꺼내기",
	"open_shelf": "선반 열기 · 닫기",
	"drop_item": "전달 선반에 넣기",
	"dash": "대시 (스킬)",
	"find_same": "같은 아이템 찾기 (스킬)",
	"mark_item": "선반에서 표시",
}

## 이동 키를 따라가는 선반 안 이동 (KEY-05)
const MIRROR := {
	"shelf_up": "move_up",
	"shelf_down": "move_down",
	"shelf_left": "move_left",
	"shelf_right": "move_right",
}

## 바꿀 수 없는 동작 (설정창에 보이기만 한다): [이름, 키 표시]
const FIXED_ROWS := [
	["메뉴", "P · ESC"],
	["칸에 넣기", "1 ~ 6"],
	["리롤", "R"],
	["넘기기 · 구매", "Enter"],
	["개발용 메뉴", "F1"],
]

## 고정 동작이 쓰는 키: 재지정에 쓸 수 없다
const FIXED_KEYS := [
	KEY_P, KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_F1,
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6,
	KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6,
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


## 실제 입력 맵에 반영한다 (이동 → 선반 이동도 같이)
static func apply_to_input_map(binds: Dictionary) -> void:
	for action in binds:
		_set_key(action, int(binds[action]))
	for mirror in MIRROR:
		_set_key(mirror, int(binds[MIRROR[mirror]]))


static func _set_key(action: String, key: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


static func key_name(key: int) -> String:
	return OS.get_keycode_string(key)
