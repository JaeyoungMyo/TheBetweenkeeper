extends SceneTree

var out := OS.get_environment("MANUAL_QA_OUTPUT")
var e: Node
var d: Node
var room: Node


func _initialize() -> void:
	var profile := OS.get_environment("XDG_DATA_HOME")
	var user_path := ProjectSettings.globalize_path("user://")
	if not profile.begins_with("/tmp/manual019/") or not user_path.begins_with(profile + "/"):
		push_error("Use a fresh XDG_DATA_HOME directory under /tmp/manual019/ for QA.")
		quit(2)
		return
	if out.is_empty() or not DirAccess.dir_exists_absolute(out):
		push_error("Set MANUAL_QA_OUTPUT to an existing screenshot directory.")
		quit(2)
		return
	call_deferred("_run")


func _shot(name: String) -> void:
	await create_timer(0.48).timeout
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	print("CAPTURE ", name, " ", frame.get_size(), " result=", frame.save_png(out.path_join(name + ".png")))


func _tap(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


func _mouse_at(position: Vector2, click := false) -> void:
	if not click:
		var motion := InputEventMouseMotion.new()
		motion.position = position
		motion.global_position = position
		root.push_input(motion, true)
		return
	for pressed in [true, false]:
		var button := InputEventMouseButton.new()
		button.position = position
		button.global_position = position
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = pressed
		root.push_input(button, true)


func _start(path: String) -> void:
	change_scene_to_file(path)
	await scene_changed
	await process_frame
	await process_frame


func _offer(no: int) -> void:
	room.growth.close()
	d.quests.quest = null
	e.v22 = AugmentV22Round.new()
	e.augments.clear()
	e.run_id = 919
	e.set_run_sp(100)
	d.start_dungeon(no)
	d.flow.battle_index = d.flow.battle_total - 1
	d.flow.begin_battle()
	d.finish_battle()


func _run() -> void:
	print("PROFILE ", ProjectSettings.globalize_path("user://"))
	root.size = Vector2i(1280, 720)
	e = root.get_node("EconomyManager")
	d = root.get_node("DungeonManager")
	await _start("res://scenes/main_menu.tscn")
	await _shot("01-main-1280")
	current_scene._open_settings()
	await _shot("02-settings-1280")
	await _tap(KEY_ESCAPE)
	print("SETTINGS_ESCAPE ", not current_scene._settings.visible)
	current_scene._open_skills()
	root.size = Vector2i(1920, 1080)
	await _shot("03-skills-1920")
	await _tap(KEY_ESCAPE)
	print("SKILLS_ESCAPE ", not current_scene._skills.visible)
	root.size = Vector2i(1280, 720)
	current_scene._tutorial()
	await scene_changed
	await _shot("04-tutorial-1280")
	print("TUTORIAL_ENTERED ", current_scene.scene_file_path.contains("tutorial"))
	await _start("res://scenes/main_menu.tscn")
	current_scene._new_game()
	await scene_changed
	room = current_scene
	d.no_failures = true
	var ui := room.get_node("DungeonUi") as CanvasLayer
	await _tap(KEY_ESCAPE)
	await _shot("05-pause-1280")
	print("PAUSE_OPEN ", paused and room.get_node("PauseMenu")._overlay.visible)
	await _tap(KEY_ESCAPE)
	print("PAUSE_CLOSED ", not paused and not room.get_node("PauseMenu")._overlay.visible)
	# Execute real battle entry after ending the first battle. Old checklist says the first two have no request.
	d.finish_battle()
	d.start_battle()
	print("V019-QA-01 second_battle=", d.flow.battle_index, " request_active=", d.quests.is_active())
	await _shot("06-request-1280")
	d.quests.quest = null
	_offer(1)
	await _shot("07-rare-1280")
	_offer(2)
	root.size = Vector2i(1536, 864)
	await _shot("08-normal-1536")
	_offer(4)
	root.size = Vector2i(1440, 900)
	await _shot("09-epic-16x10")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_RIGHT)
	print("SKIP_CANCEL ", room.growth._normal_hints.visible and not room.growth._skip_hints.visible)
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	var last_offer: String = e.v22.offer_ids[2]
	_mouse_at(Vector2(960, 420))
	await process_frame
	print("MOUSE_HOVER ", room.growth._sel == 2)
	_mouse_at(Vector2(960, 420), true)
	print("MOUSE_PICK ", e.augments.has(last_offer))
	print("HUD_RESTORE ", ui.get("_progress").visible and not room.growth.panel.visible)
	await _tap(KEY_F1)
	var dbg := room.get_node("DebugMenu")
	dbg._v22_toggle()
	dbg._v22_grant("M01")
	await process_frame
	await _shot("10-debug-1280")
	print("DEBUG_BANNER ", dbg._banner.visible, " ", dbg._banner.get_global_rect())
	var families := 0
	var cards := 0
	for c in dbg._v22_box.get_children():
		families += int(c is Label and c.text.begins_with("■"))
		cards += int(c is HBoxContainer)
	print("CATALOG ", families, " ", cards)
	await _tap(KEY_ESCAPE)
	print("DEBUG_ESC ", dbg.panel.visible and not dbg._v22_panel.visible)
	await _tap(KEY_F1)
	print("DEBUG_F1_CLOSE ", not dbg.panel.visible and not dbg._v22_panel.visible)
	DebugPlay.end()
	ui.call("_open_village")
	await _shot("11-village-1280")
	ui.call("_on_floor_overflow", 99)
	await _shot("12-game-over-1280")
	quit()
