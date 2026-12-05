# 키 재지정 규칙 (KEY-01~05): 겹치면 교환, 고정 키 거부, 이동 → 선반 이동 동기화, 손상된 저장값 정리
extends TestBase


func test_rebind_to_free_key_changes_only_that_action() -> void:
	var r := KeyBindings.rebind(KeyBindings.defaults(), "dash", KEY_C)
	expect(r["ok"] and r["swapped"] == "", "free key is accepted without swap")
	expect(r["binds"]["dash"] == KEY_C, "dash is now C")
	expect(r["binds"]["interact"] == KEY_X, "other actions unchanged")


func test_rebind_to_used_key_swaps_the_two_actions() -> void:
	var r := KeyBindings.rebind(KeyBindings.defaults(), "interact", KEY_Z)
	expect(r["ok"] and r["swapped"] == "drop_item", "Z was drop_item, so they swap")
	expect(r["binds"]["interact"] == KEY_Z and r["binds"]["drop_item"] == KEY_X, "keys exchanged")


func test_fixed_keys_are_rejected() -> void:
	for key in [KEY_P, KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_1, KEY_F1]:
		var r := KeyBindings.rebind(KeyBindings.defaults(), "dash", key)
		expect(not r["ok"] and r["reason"] == "fixed_key", "fixed key %d rejected" % key)
		expect(r["binds"]["dash"] == KEY_SHIFT, "binding unchanged after reject")


func test_no_duplicate_keys_after_many_rebinds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261205
	var pool := [KEY_A, KEY_S, KEY_D, KEY_W, KEY_X, KEY_Z, KEY_E, KEY_Q, KEY_C, KEY_V, KEY_SPACE, KEY_SHIFT, KEY_UP, KEY_P]
	var binds := KeyBindings.defaults()
	var actions := KeyBindings.DEFAULTS.keys()
	for i in 300:
		binds = KeyBindings.rebind(binds, actions[rng.randi() % actions.size()], pool[rng.randi() % pool.size()])["binds"]
		var seen := {}
		for a in binds:
			expect(not seen.has(binds[a]), "no two actions share a key (step %d)" % i)
			seen[binds[a]] = true


func test_sanitize_drops_bad_values() -> void:
	var s := KeyBindings.sanitize({"dash": KEY_P, "interact": KEY_C, "unknown": KEY_A})
	expect(s["dash"] == KEY_SHIFT, "fixed key in save falls back to default")
	expect(s["interact"] == KEY_C, "valid value kept")
	expect(not s.has("unknown"), "unknown action dropped")
	var dup := KeyBindings.sanitize({"interact": KEY_Z})
	expect(dup == KeyBindings.defaults(), "a save that collides with a default resets to defaults")


func test_apply_mirrors_move_keys_to_shelf_keys() -> void:
	var binds := KeyBindings.defaults()
	binds["move_up"] = KEY_W
	KeyBindings.apply_to_input_map(binds)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	expect(InputMap.action_has_event("move_up", ev), "move_up uses W")
	expect(InputMap.action_has_event("shelf_up", ev), "shelf_up follows move_up")
	KeyBindings.apply_to_input_map(KeyBindings.defaults())
