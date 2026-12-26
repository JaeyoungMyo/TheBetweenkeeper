extends "lib.gd"

func node_of(name_: String):
	for n in all_nodes(root):
		var s = n.get_script()
		if s != null and str(s.resource_path).ends_with(name_):
			return n
	return null

func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	# 0467 · 0317 엔딩 입력 보호 · 한 번에 한 컷
	EndingPlayback.request = {"id": "G00", "source": "gameover", "settle": ["이번 판 스킬 포인트 +3"]}
	change_scene_to_file("res://scenes/ending/ending.tscn")
	await frames(2)
	while node_of("ending.gd") == null:
		await frames(1)
	var e = node_of("ending.gd")
	e._show_cut(0)
	e._started_ms = Time.get_ticks_msec()  # 장면 로딩이 400ms 를 넘겨 보호 구간을 다시 시작
	var at: int = Time.get_ticks_msec() - e._started_ms
	for i in 3:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER; ev.physical_keycode = KEY_ENTER; ev.pressed = true
		Input.parse_input_event(ev)
		var up := ev.duplicate(); up.pressed = false
		Input.parse_input_event(up)
		Input.flush_buffered_events()
	var spent: int = Time.get_ticks_msec() - e._started_ms
	var early: int = e._index
	check("0467", early == 0, "3 Enter presses at %d~%d ms after start (guard 400): cut index=%d of %d" % [at, spent, early, e._cuts.size()])
	e._show_cut(0)
	await wait(0.8)
	var i0: int = e._index
	await key(KEY_ENTER)
	var i1: int = e._index
	# 누르고 있기 (echo) 는 더 넘기지 않는다
	var down := InputEventKey.new()
	down.keycode = KEY_ENTER; down.physical_keycode = KEY_ENTER; down.pressed = true
	Input.parse_input_event(down)
	await frames(3)
	var i2: int = e._index
	for k in 10:
		var echo := down.duplicate(); echo.echo = true
		Input.parse_input_event(echo)
		await frames(2)
	var i3: int = e._index
	down.pressed = false
	Input.parse_input_event(down)
	check("0317-onecut", i1 == i0 + 1 and i3 == i2, "one press %d->%d, holding with echo %d->%d" % [i0, i1, i2, i3])
	await shot("0317_cut")
	var seen := [e._index]
	var guard := 0
	while current_scene != null and str(current_scene.scene_file_path).ends_with("ending.tscn") and guard < 30:
		await click(Vector2(640, 360))
		await wait(0.3)
		if is_instance_valid(e) and e._index != seen.back():
			seen.append(e._index)
		guard += 1
	await wait(1.0)
	check("0317-full", str(current_scene.scene_file_path).ends_with("main_menu.tscn"), "clicked through cuts %s -> %s" % [seen, current_scene.scene_file_path])
	# 0313 T00 도감 다시 보기
	var meta = au("MetaService")
	var owned := ["N00", "H01", "H02", "H03", "H04", "H05", "T00"]
	meta.codex_endings.assign(owned)
	var menu = current_scene
	await wait(1.0)
	await click_c(menu._rows[3])
	await wait(0.8)
	var cx = node_of("codex_panel.gd")
	await click_c(cx._tab_buttons[4])
	await wait(0.4)
	var idx := -1
	for i in cx._entries.size():
		cx._select(i)
		if str(cx._entries[i]).contains("T00"):
			idx = i
			break
	print("INFO T00 entry index=", idx, " name=", cx._d_name.text, " replay_visible=", cx._replay_btn.visible, " special=", cx._replay_special_btn.visible)
	await key(KEY_ENTER)
	var f := root.gui_get_focus_owner()
	var ftext: String = f.text if f is Button else str(f)
	await shot("0313_t00")
	await key(KEY_ENTER)
	await wait(1.5)
	var p = node_of("ending.gd")
	var cuts: int = p._cuts.size() if p != null else -1
	check("0313-play", p != null and p._id == "T00", "keyboard starts T00 replay: focus=%s cuts=%d" % [ftext, cuts])
	await wait(0.5)
	await key(KEY_ESCAPE)
	await wait(1.5)
	var cx2 = node_of("codex_panel.gd")
	check("0313-skip", cx2 != null and cx2.visible, "ESC skips and returns to the codex: scene=%s" % current_scene.scene_file_path)
	await shot("0313_back")
