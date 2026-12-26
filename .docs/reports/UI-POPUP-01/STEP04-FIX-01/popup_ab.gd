# POP-QA-01 A/B 진단 (제품 코드 수정 없이 실행 중에만 렌더 경로를 끈다). 저장소 루트에서:
#   POPUPAB_OUT=/tmp/popupab tools/isolated_run.sh godot --path . --audio-driver Dummy -s popup_ab.gd
# (검수와 같은 Xvfb + Xfwm4 안에서 실행). 마지막의 RESULT 4줄을 보내 주세요.
extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func wait_frames(n: int) -> void:
	for i in n:
		await process_frame


func all_nodes(n: Node, out: Array) -> Array:
	out.append(n)
	for c in n.get_children():
		all_nodes(c, out)
	return out


func run() -> void:
	var out := OS.get_environment("POPUPAB_OUT")
	if out == "":
		out = "user://popupab"
	DirAccess.make_dir_recursive_absolute(out)
	await create_timer(0.5).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	await create_timer(0.4).timeout
	root.size = Vector2i(1920, 1080)
	await wait_frames(3)
	print("ENV ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_video_adapter_api_version(), " | mode=", DisplayServer.window_get_mode())
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await wait_frames(4)
	for spec in [["A_as_is", false, false], ["B_no_clip", true, false], ["C_no_button_art", false, true], ["D_both_off", true, true]]:
		menu._open_new_game_confirm()
		await create_timer(0.5).timeout
		var clips := 0
		for n in all_nodes(menu._confirm._frame, []):
			if n is CanvasItem and (n.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED or n.has_meta("was_clip")):
				n.set_meta("was_clip", true)
				n.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED if spec[1] else CanvasItem.CLIP_CHILDREN_AND_DRAW
				clips += 1
			if n.name == "PopupPlate":
				n.visible = not spec[2]
		await wait_frames(6)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, spec[0]])
		var broken := 0
		for y in range(560, 720):
			for x in range(540, 1380):
				var c := img.get_pixel(x, y)
				if c.g8 > c.r8 + 25 and c.g8 > c.b8 + 15:
					broken += 1
		print("RESULT ", spec[0], " broken_pixels=", broken, " clip_nodes=", clips)
		menu._confirm.visible = false
	quit()
