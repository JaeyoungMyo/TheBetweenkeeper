extends "lib.gd"
func run() -> void:
	var st = au("SettingsService")
	st.path = "user://s_b3.cfg"
	var menu = await scene("res://scenes/main_menu.tscn")
	await wait(1.0)
	await click_c(menu._rows[5])
	await wait(0.8)
	var p = all_nodes(root).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("settings_panel.gd"))[0]
	var seen := []
	for combo in [[0, 0, true], [0, 1, false], [0, 2, true], [1, 1, true], [2, 1, true], [0, 1, true]]:
		p.set_draft_value("display_mode", combo[0])
		p.set_draft_value("window_size", combo[1])
		p.set_draft_value("vsync", combo[2])
		await click_c(p._apply_button)
		await wait(1.0)
		var row := "want=%s window=%s mode=%d vsync=%d" % [combo, DisplayServer.window_get_size(), DisplayServer.window_get_mode(), DisplayServer.window_get_vsync_mode()]
		print("INFO ", row)
		await shot("0024_%d_%d" % [combo[0], combo[1]])
		seen.append([DisplayServer.window_get_size(), DisplayServer.window_get_mode()])
		print("INFO button after apply=", p._apply_button.text)
		if "확인" in p._apply_button.text:
			await click_c(p._apply_button)
			await wait(0.5)
	check("0024-res", seen.size() == 6 and seen[0][0] != seen[1][0] and seen[1][0] != seen[2][0] and seen[3][1] != seen[0][1], "resolution/mode applied: %s" % [seen])
