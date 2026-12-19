# 설정창 4개 탭 (그래픽 · 사운드 · 키보드 · 언어) 화면 캡처, 1280x720.
# 실행: XDG_DATA_HOME=<빈 폴더> OUT=<폴더> xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s res://tests/support/settings_tabs_capture.gd
extends SceneTree

var out := OS.get_environment("OUT")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	await process_frame
	current_scene._open_settings()
	var panel = current_scene._settings
	for i in 4:
		if i > 0:
			panel.next_tab(1)
		await create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var tab_name: String = ["graphics", "sound", "keyboard", "language"][i]
		print("CAPTURE ", tab_name, " ", img.get_size(), " tab=", panel.current_tab(), " ok=", img.save_png(out.path_join("settings-%d-%s-1280x720.png" % [i + 1, tab_name])) == OK)
	quit(0)
