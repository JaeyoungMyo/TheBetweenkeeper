extends "lib.gd"
func run() -> void:
	await scene("res://scenes/game/game.tscn")
	for p in [Vector2(300, 200), Vector2(900, 400)]:
		await move(p)
		await frames(5)
		print("INFO want=%s got=%s final=%s win=%s" % [p, root.get_mouse_position(), root.get_final_transform(), DisplayServer.window_get_size()])
