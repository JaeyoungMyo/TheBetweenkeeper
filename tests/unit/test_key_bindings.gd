# 키 재지정 규칙 (KEY-01~05, 10~15): 겹치면 교환, 고정 키 거부, 손상된 저장값 정리, 새 기본 키 (WASD · Space · 1)
extends TestBase


func test_rebind_to_free_key_changes_only_that_action() -> void:
	var r := KeyBindings.rebind(KeyBindings.defaults(), "dash", KEY_C)
	expect(r["ok"] and r["swapped"] == "", "free key is accepted without swap")
	expect(r["binds"]["dash"] == KEY_C, "dash is now C")
	expect(r["binds"]["interact"] == KEY_SPACE, "other actions unchanged")


func test_rebind_to_used_key_swaps_the_two_actions() -> void:
	var r := KeyBindings.rebind(KeyBindings.defaults(), "interact", KEY_1)
	expect(r["ok"] and r["swapped"] == "find_same", "1 was find_same, so they swap")
	expect(r["binds"]["interact"] == KEY_1 and r["binds"]["find_same"] == KEY_SPACE, "keys exchanged")


func test_fixed_keys_are_rejected() -> void:
	for key in [KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_F1]:
		var r := KeyBindings.rebind(KeyBindings.defaults(), "dash", key)
		expect(not r["ok"] and r["reason"] == "fixed_key", "fixed key %d rejected" % key)
		expect(r["binds"]["dash"] == KEY_SHIFT, "binding unchanged after reject")


func test_no_duplicate_keys_after_many_rebinds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261205
	var pool := [KEY_A, KEY_S, KEY_D, KEY_W, KEY_X, KEY_Z, KEY_E, KEY_Q, KEY_C, KEY_V, KEY_SPACE, KEY_SHIFT, KEY_UP, KEY_1, KEY_P]
	var binds := KeyBindings.defaults()
	var actions := KeyBindings.DEFAULTS.keys()
	for i in 300:
		binds = KeyBindings.rebind(binds, actions[rng.randi() % actions.size()], pool[rng.randi() % pool.size()])["binds"]
		var seen := {}
		for a in binds:
			expect(not seen.has(binds[a]), "no two actions share a key (step %d)" % i)
			seen[binds[a]] = true


func test_sanitize_drops_bad_values() -> void:
	var s := KeyBindings.sanitize({"dash": KEY_ESCAPE, "interact": KEY_C, "unknown": KEY_A})
	expect(s["dash"] == KEY_SHIFT, "fixed key in save falls back to default")
	expect(s["interact"] == KEY_C, "valid value kept")
	expect(not s.has("unknown"), "unknown action dropped")
	var dup := KeyBindings.sanitize({"interact": KEY_W})
	expect(dup == KeyBindings.defaults(), "a save that collides with a default resets to defaults")


func test_new_default_layout() -> void:
	# 이동 WASD, 줍기 Space, 창 E, 대시 Shift, 같은 아이템 찾기 1. 선반 조작 키는 없다 (KEY-10 ~ 14)
	var d := KeyBindings.defaults()
	expect(d["move_up"] == KEY_W and d["move_left"] == KEY_A and d["move_down"] == KEY_S and d["move_right"] == KEY_D, "move = WASD")
	expect(d["interact"] == KEY_SPACE and d["open_shelf"] == KEY_E and d["dash"] == KEY_SHIFT and d["find_same"] == KEY_1, "Space · E · Shift · 1")
	expect(d["auto_pick"] == KEY_2, "auto pick = 2 (rebindable, no longer a fixed key)")
	expect(not KeyBindings.FIXED_KEYS.has(KEY_2), "2 is not fixed any more")
	expect(d["auto_sort"] == KEY_3 and not KeyBindings.FIXED_KEYS.has(KEY_3), "auto sort = 3 (rebindable)")
	for gone in ["drop_item", "mark_item"]:
		expect(not d.has(gone), "%s removed" % gone)
	for gone in ["drop_item", "mark_item", "shelf_up", "shelf_left", "slot_1", "slot_6"]:
		expect(not InputMap.has_action(gone), "no input action %s" % gone)


func test_apply_sets_move_key() -> void:
	var binds := KeyBindings.defaults()
	binds["move_up"] = KEY_I
	KeyBindings.apply_to_input_map(binds)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_I
	expect(InputMap.action_has_event("move_up", ev), "move_up uses I")
	KeyBindings.apply_to_input_map(KeyBindings.defaults())


# PLAY-FIX-01-P20: WASD 와 방향키는 같은 방향 입력 (메뉴 ui_* 는 고정, 이동 move_* 는 방향키 보조)
func _key_event(key: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = true
	return ev


func test_ui_directions_accept_wasd_and_arrows() -> void:
	KeyBindings.apply_to_input_map(KeyBindings.defaults())
	var pairs := {"ui_up": [KEY_W, KEY_UP], "ui_down": [KEY_S, KEY_DOWN], "ui_left": [KEY_A, KEY_LEFT], "ui_right": [KEY_D, KEY_RIGHT]}
	for action in pairs:
		for key in pairs[action]:
			expect(InputMap.event_is_action(_key_event(key), action), "%s responds to key %d" % [action, key])


func test_move_actions_accept_arrows_as_alias() -> void:
	KeyBindings.apply_to_input_map(KeyBindings.defaults())
	expect(InputMap.event_is_action(_key_event(KEY_LEFT), "move_left"), "arrow left moves left")
	expect(InputMap.event_is_action(_key_event(KEY_A), "move_left"), "A still moves left")
	expect(not InputMap.event_is_action(_key_event(KEY_LEFT), "move_right"), "arrow left is not move_right")


func test_rebound_move_key_keeps_arrow_alias_without_duplicates() -> void:
	var binds := KeyBindings.defaults()
	binds["move_up"] = KEY_I
	KeyBindings.apply_to_input_map(binds)
	expect(InputMap.event_is_action(_key_event(KEY_I), "move_up"), "rebound key works")
	expect(not InputMap.event_is_action(_key_event(KEY_W), "move_up"), "old key removed after rebind")
	expect(InputMap.event_is_action(_key_event(KEY_UP), "move_up"), "arrow alias kept after rebind")


func test_invalid_saved_arrow_is_not_applied_to_input_map() -> void:
	# 저장값의 잘못된 방향키 (move_left = UP) 는 정리 후 입력 맵에 들어가지 않는다
	var binds := KeyBindings.sanitize({"move_left": KEY_UP})
	KeyBindings.apply_to_input_map(binds)
	expect(not InputMap.event_is_action(_key_event(KEY_UP), "move_left"), "UP is not move_left")
	expect(InputMap.event_is_action(_key_event(KEY_UP), "move_up"), "UP stays the move_up arrow")
	expect(InputMap.event_is_action(_key_event(KEY_A), "move_left"), "move_left stays on A")


# PLAY-FIX-01-P20-R01: 방향 키 충돌 방지 정책 · 표시와 입력 일치 · 저장값 정리
func test_direction_keys_rejected_for_non_move_actions() -> void:
	for key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		var r := KeyBindings.rebind(KeyBindings.defaults(), "dash", key)
		expect(not r["ok"] and r["reason"] == "direction_reserved", "dash cannot take direction key %d" % key)
		expect(r["binds"]["dash"] == KEY_SHIFT, "dash unchanged after direction key reject")


func test_arrow_only_accepted_for_its_own_move_action() -> void:
	var r := KeyBindings.rebind(KeyBindings.defaults(), "move_up", KEY_LEFT)
	expect(not r["ok"] and r["reason"] == "arrow_reserved", "move_up cannot take the left arrow")
	var ok := KeyBindings.rebind(KeyBindings.defaults(), "move_up", KEY_UP)
	expect(ok["ok"] and ok["binds"]["move_up"] == KEY_UP, "move_up may use its own up arrow")


func test_move_swap_that_breaks_policy_is_rejected_not_silently_applied() -> void:
	# move_up 을 Space 로 바꾸면 Space 를 쓰던 줍기 (interact) 가 W 를 받게 된다 → 거부
	var r := KeyBindings.rebind(KeyBindings.defaults(), "move_up", KEY_SPACE)
	expect(not r["ok"] and r["reason"] == "swap_conflict", "swap that puts a direction key on interact is refused")
	expect(r["binds"]["move_up"] == KEY_W and r["binds"]["interact"] == KEY_SPACE, "bindings unchanged on refuse")


func test_move_keys_swap_between_wasd_stays_valid() -> void:
	var r := KeyBindings.rebind(KeyBindings.defaults(), "move_up", KEY_S)
	expect(r["ok"] and r["swapped"] == "move_down", "W/S swap between two move actions is allowed")
	expect(r["binds"]["move_down"] == KEY_W, "move_down takes W")


func test_move_keys_always_include_arrow_alias() -> void:
	var binds := KeyBindings.defaults()
	binds["move_up"] = KEY_I
	var keys := KeyBindings.move_keys(binds, "move_up")
	expect(keys.has(KEY_I) and keys.has(KEY_UP), "rebound move_up keeps the up arrow")
	expect(KeyBindings.direction_label(KeyBindings.defaults(), "move_left") == "A / ←", "label shows WASD key and arrow")
	expect(KeyBindings.direction_label(binds, "move_up") == "I / ↑", "label follows the effective keys")


func test_sanitize_drops_direction_conflicts_from_saved_values() -> void:
	var s := KeyBindings.sanitize({"dash": KEY_W, "move_up": KEY_LEFT, "move_left": KEY_A})
	expect(s["dash"] == KEY_SHIFT, "saved direction key on dash falls back to default")
	expect(s["move_up"] == KEY_W, "saved arrow on the wrong move action falls back to default")
	expect(s["move_left"] == KEY_A, "valid move key kept")
