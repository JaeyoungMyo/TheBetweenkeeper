extends "lib.gd"
func grab(n: String, res: Vector2i) -> void:
	await frames(20)
	OS.execute("import", ["-window", "root", "-crop", "%dx%d+0+0" % [res.x, res.y], "+repage", out + "/" + n + ".png"])

func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size_w = Vector2i(int(p[0]), int(p[1]))
	await frames(10)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(size_w)
	await frames(10)
	await run()
	print("PROBE DONE")
	quit()

func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	var menu = await scene("res://scenes/main_menu.tscn")
	await wait(1.0)
	await click_c(menu._rows[3])
	await wait(0.8)
	print("INFO window=", DisplayServer.window_get_size(), " texture=", root.get_texture().get_size(), " canvas->window=", root.get_final_transform())
	await grab("0477s_%dx%d" % [size_w.x, size_w.y], size_w)
	current_scene.free()
	var g = await scene("res://scenes/game/game.tscn")
	var ec = au("EconomyManager"); var dm = au("DungeonManager")
	dm.start_dungeon(1); dm.flow.begin_sleep(); ec.v22_mark_pending(1)
	g.growth.open_run_end(func() -> void: pass)
	await wait(0.8)
	await grab("0170s_%dx%d" % [size_w.x, size_w.y], size_w)
	check("scale-grab", true, "captured")
