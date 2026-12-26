extends "lib.gd"
var menu

func find_script_node(name_: String):
	for n in all_nodes(root):
		var s = n.get_script()
		if s != null and str(s.resource_path).ends_with(name_):
			return n
	return null

func run() -> void:
	var meta = au("MetaService")
	meta.path = "user://m_b3.cfg"
	var st = au("SettingsService")
	st.path = "user://s_b3.cfg"
	au("SaveService").delete_save()
	menu = await scene("res://scenes/main_menu.tscn")
	await wait(1.0)
	# 설정 0024 · 0035
	await click_c(menu._rows[5])
	await wait(0.8)
	var p = find_script_node("settings_panel.gd")
	check("set-open", p != null and p.visible, "settings open")
	await shot("0035_tab0")
	var seen := [p.current_tab()]
	var foc := [str(root.gui_get_focus_owner())]
	for i in 3:
		await key(KEY_TAB, true)
		await frames(6)
		seen.append(p.current_tab())
		var f := root.gui_get_focus_owner()
		foc.append("%s@%s" % [f.text if f is Button else str(f), str(f.get_global_rect().position) if f else ""])
	await key(KEY_TAB, true, true)
	await frames(6)
	seen.append(p.current_tab())
	await shot("0035_tabback")
	check("0035", seen[1] == 1 and seen[4] == seen[2], "tabs %s focus=%s" % [seen, foc])
	# 화면 탭 적용
	while p.current_tab() != 0:
		await key(KEY_TAB, true)
	print("INFO tab0 texts=", texts(p))
	var before := [DisplayServer.window_get_size(), Engine.max_fps, DisplayServer.window_get_vsync_mode(), DisplayServer.window_get_mode()]
	p.set_draft_value("resolution", Vector2i(1280, 720))
	p.set_draft_value("vsync", false)
	p.set_draft_value("max_fps", 30)
	print("INFO draft keys=", st.defaults())
	var apply = button_with(p, "적용")
	await click_c(apply)
	await wait(1.0)
	await shot("0024_applied")
	var after := [DisplayServer.window_get_size(), Engine.max_fps, DisplayServer.window_get_vsync_mode(), DisplayServer.window_get_mode()]
	check("0024", after[1] == 30, "size/fps/vsync/mode %s -> %s" % [before, after])
	var ok = button_with(p, "확인")
	if ok != null and ok.is_visible_in_tree():
		await click_c(ok)
		await wait(0.5)
	for m in [30, 60, 120, 144, 0]:
		p.set_draft_value("max_fps", m)
		await click_c(button_with(p, "적용"))
		await wait(0.4)
		var c = button_with(p, "확인")
		if c != null and c.is_visible_in_tree():
			await click_c(c)
			await wait(0.3)
		print("INFO max_fps draft=%d engine=%d" % [m, Engine.max_fps])
	await key(KEY_ESCAPE)
	await wait(0.6)
	# 0479 미해금 엔딩
	await click_c(menu._rows[3])
	await wait(0.8)
	var cx = find_script_node("codex_panel.gd")
	await click_c(cx._tab_buttons[4])
	await wait(0.4)
	await key(KEY_RIGHT)
	await wait(0.4)
	await shot("0479_locked_detail")
	check("0479", cx._d_name.text.contains("?") and not cx._d_icon.visible, "locked ending detail name='%s' icon_visible=%s q=%s desc='%s'" % [cx._d_name.text, cx._d_icon.visible, cx._d_q.visible, cx._d_desc.text])
	check("0475-replaybtn", not cx._replay_btn.is_visible_in_tree() or cx._replay_btn.disabled, "no replay for a locked ending")
	await key(KEY_LEFT)
	await wait(0.3)
	await key(KEY_ENTER)
	var f := root.gui_get_focus_owner()
	check("0474-focus", f == cx._replay_btn, "Enter on the prologue cell focuses the replay button: %s" % (f.text if f is Button else str(f)))
	await key(KEY_ENTER)
	await wait(1.5)
	var host = find_script_node("prologue_player.gd")
	check("0474-play", host != null, "Enter on the button plays the prologue replay")
	await shot("0475_replay")
	await key(KEY_ESCAPE)
	await wait(1.0)
	check("0475-back", cx.visible and find_script_node("prologue_player.gd") == null, "ESC returns to the codex")
	await click_c(cx._replay_btn)
	await wait(1.5)
	check("0474-mouse", find_script_node("prologue_player.gd") != null, "mouse click plays the replay")
	await key(KEY_ESCAPE)
	await wait(1.0)
