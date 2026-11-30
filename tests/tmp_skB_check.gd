extends SceneTree

var fails := 0

func check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var meta = root.get_node("MetaService")
	var saved_levels: Dictionary = meta.levels.duplicate(true)
	print("time_bonus skill: ", meta.skill("time_bonus"))
	# time_bonus
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var flow := DungeonFlow.new()
	flow.start(1, rng)
	var base: float = float(flow.config["quest_time_limit_sec"]) + 6.0 * maxi(0, int(flow.config["quest_quantity"]) - 2)
	print("dungeon1 base=", base, " quantity=", flow.config["quest_quantity"])
	for lv in [0, 1, 2, 3]:
		meta.levels = {"time_bonus": lv}
		var tl: float = float(flow.quest_spec()["time_limit"])
		check(is_equal_approx(tl - base, 3.0 * lv), "time_bonus lv%d: observed +%.2f expected +%.2f" % [lv, tl - base, 3.0 * lv])
	meta.levels = {}
	# dash
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room)
	await process_frame
	var p = room.player
	meta.levels = {}
	check(not p.try_dash(), "dash lv0 blocked")
	meta.levels = {"dash": 1}
	check(p.try_dash(), "dash lv1 first try true")
	var w1: float = p.dash_wait()
	check(is_equal_approx(w1, 4.0), "dash lv1 cooldown %.3f expected 4.0" % w1)
	check(not p.try_dash(), "dash lv1 blocked during cooldown")
	var v0: Vector2 = Vector2.ZERO
	p._physics_process(0.05)
	v0 = p.velocity
	var spd: float = p.current_speed()
	check(is_equal_approx(v0.length(), spd * 3.0), "dash speed x3 during dash (%.1f vs %.1f)" % [v0.length(), spd * 3.0])
	# advance 4.1 s in 0.1 steps (first step already 0.05)
	for i in 40:
		p._physics_process(0.1)
	check(p.dash_wait() == 0.0 or p.dash_wait() < 0.001, "cooldown ended after 4.1s (wait=%.3f)" % p.dash_wait())
	check(p.try_dash(), "dash lv1 usable again after cooldown")
	# dash speed ends after 0.15 s
	p._physics_process(0.2)
	p._physics_process(0.2)
	p._physics_process(0.2)
	check(is_equal_approx(p.velocity.length(), spd) or p.velocity.length() < spd * 1.01, "normal speed after dash ends (%.1f)" % p.velocity.length())
	room.queue_free()
	await process_frame
	# level 2 cooldown
	var room2 = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room2.auto_return = false
	root.add_child(room2)
	await process_frame
	meta.levels = {"dash": 2}
	check(room2.player.try_dash(), "dash lv2 try true")
	var w2: float = room2.player.dash_wait()
	check(is_equal_approx(w2, 2.5), "dash lv2 cooldown %.3f expected 2.5" % w2)
	room2.queue_free()
	await process_frame
	meta.levels = saved_levels
	print("TOTAL FAILS: ", fails)
	quit(1 if fails > 0 else 0)
