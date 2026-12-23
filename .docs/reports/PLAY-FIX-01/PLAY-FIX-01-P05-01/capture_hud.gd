# 조사용 캡처 (제품 아님, 저장소 밖). 실행: xvfb-run godot --rendering-method gl_compatibility --display-driver x11 --path <worktree> -s <this> -- <label> <out.png>
extends SceneTree

func _initialize() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := args[0]
	var out := args[1]
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var lv := {}
	match label:
		"A_dash_only": lv = {"dash": 1}
		"B_mid": lv = {"dash": 1, "find_same": 1, "auto_pick": 1}
		"C_all": lv = {"dash": 1, "find_same": 1, "auto_pick": 1, "auto_sort": 1, "time_stop": 1}
	var ms = root.get_node("MetaService")
	ms.levels = lv
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	root.add_child(room)
	for i in 60:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("CAPTURED %s %s skill_bar=%s" % [label, out, str(room.get("skill_bar") != null)])
	quit(0)
