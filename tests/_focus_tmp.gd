extends SceneTree
func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
func _initialize() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate() if ResourceLoader.exists("res://scenes/main_menu.tscn") else null
	if menu == null:
		print("NO MENU SCENE")
		quit(0)
		return
	root.add_child(menu)
	for i in 10: await process_frame
	menu._open_skills()
	for i in 5: await process_frame
	var sp = menu._skills
	var vp = root.get_viewport()
	print("focus after open=", vp.gui_get_focus_owner(), " sel=", sp._sel_id)
	await _key(KEY_RIGHT)
	print("after RIGHT focus=", vp.gui_get_focus_owner(), " sel=", sp._sel_id)
	await _key(KEY_DOWN)
	print("after DOWN focus=", vp.gui_get_focus_owner(), " sel=", sp._sel_id)
	quit(0)
