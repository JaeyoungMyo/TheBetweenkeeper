# 설정 (SET-07~09, GFX, SND, LNG): 값 보정 · 적용 전 미반영 · 기본값 · 저장 · 번역. 실제 사용자 설정 파일은 쓰지 않는다
extends TestBase

const TEST_PATH := "user://test_settings.cfg"


func _svc():
	return Engine.get_main_loop().root.get_node("SettingsService")


func test_volume_is_clamped_to_zero_one() -> void:
	expect(SettingsService.clamp_volume(-0.5) == 0.0, "below zero clamps to 0")
	expect(SettingsService.clamp_volume(1.7) == 1.0, "above one clamps to 1")
	expect(is_equal_approx(SettingsService.clamp_volume(0.4), 0.4), "in range is kept")


func test_zero_volume_is_silent_and_full_is_zero_db() -> void:
	expect(SettingsService.volume_to_db(0.0) <= -80.0, "zero volume is silent")
	expect(is_equal_approx(SettingsService.volume_to_db(1.0), 0.0), "full volume is 0 dB")


func test_sanitize_fixes_out_of_range_values() -> void:
	var s := SettingsService.sanitize({"window_size": 9, "max_fps": 75, "bgm_volume": 3.0, "language": "fr"})
	expect(s["window_size"] == 5, "window size index clamped to the last 16:9 choice")
	expect(s["max_fps"] == 60, "unknown fps falls back to 60")
	expect(s["bgm_volume"] == 1.0, "volume clamped")
	expect(s["language"] == "ko", "unknown language falls back to ko")
	expect(SettingsService.FPS_CHOICES == [30, 60, 120, 144, 0], "fps choices 30 / 60 / 120 / 144 / unlimited(0)")


func test_buses_exist() -> void:
	SettingsService.ensure_buses()
	expect(AudioServer.get_bus_index("BGM") != -1 and AudioServer.get_bus_index("SFX") != -1, "BGM and SFX buses")


func test_apply_save_load_roundtrip_and_panel_draft() -> void:
	var svc = _svc()
	var before: Dictionary = svc.values()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	# 설정창: 바꾸기만 하고 적용하지 않으면 서비스 값이 그대로다 (SET-08)
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.set_draft_value("sfx_volume", 0.25)
	panel.set_draft_value("max_fps", 144)
	expect(svc.sfx_volume == before["sfx_volume"], "draft change is not applied yet")
	panel.cancel()
	expect(svc.max_fps == before["max_fps"], "cancel discards draft")
	# 적용하면 반영 · 저장된다
	panel.show_panel()
	panel.set_draft_value("max_fps", 144)
	panel.set_draft_value("language", "en")
	panel._draft["keys"]["interact"] = KEY_C  # 키는 화면에서 못 바꾼다. 저장 경로만 확인
	panel.apply()
	expect(svc.max_fps == 144 and Engine.max_fps == SettingsService.effective_max_fps(svc.vsync, 144), "applied fps (vsync on: engine uncapped)")
	expect(TranslationServer.get_locale().begins_with("en"), "locale switched")
	expect(TranslationServer.translate("설정") == "Settings", "english text for menu")
	svc.load_settings()
	expect(svc.max_fps == 144 and svc.keys["interact"] == KEY_C, "values survive save and reload")
	# 기본값으로: 현재 탭 (화면) 의 사본만 기본값, 적용해야 반영. 키 설정은 이 탭이 건드리지 않는다
	panel.reset_defaults()
	expect(panel.draft()["max_fps"] == SettingsService.defaults()["max_fps"], "screen tab reset in draft")
	expect(panel.draft()["keys"]["interact"] == KEY_C, "keys untouched by a per-tab reset")
	expect(svc.max_fps == 144, "defaults not applied until apply")
	panel.queue_free()
	svc.apply_values(before)
	svc.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_old_key_layout_resets_to_new_defaults() -> void:
	# 옛 키 배치 (방향키 · X) 로 저장된 설정은 키만 버리고 새 기본값 (WASD · Space) 으로 시작한다
	var svc = _svc()
	var before: Dictionary = svc.values()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	var cfg := ConfigFile.new()
	cfg.set_value("options", "max_fps", 30)
	cfg.set_value("keys", "move_up", KEY_UP)
	cfg.set_value("keys", "interact", KEY_X)
	cfg.save(TEST_PATH)
	svc.load_settings()
	expect(svc.keys == KeyBindings.defaults(), "old keys dropped, new defaults used")
	expect(svc.max_fps == 30, "other settings kept")
	svc.save_settings()
	cfg = ConfigFile.new()
	cfg.load(TEST_PATH)
	expect(int(cfg.get_value("options", "keys_version", 0)) == KeyBindings.VERSION, "layout version saved")
	svc.apply_values(before)
	svc.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_english_covers_settings_texts() -> void:
	for t in SettingsPanel.TABS:
		expect(UiText.EN.has(t), "tab translated: %s" % t)
	for a in KeyBindings.LABELS:
		expect(UiText.EN.has(KeyBindings.LABELS[a]), "action translated: %s" % a)
	for row in KeyBindings.FIXED_ROWS:
		expect(UiText.EN.has(row[0]), "fixed row translated: %s" % row[0])
	for t in ["새 게임", "이어하기", "설정", "게임 종료", "계속하기 (P)", "적용", "기본값으로"]:
		expect(UiText.EN.has(t), "menu translated: %s" % t)


func test_siren_follows_active_quest() -> void:
	var root: Window = Engine.get_main_loop().root
	var bgm = root.get_node("BgmService")
	var dm = root.get_node("DungeonManager")
	var saved = dm.quests.quest
	dm.quests.quest = null
	expect(not bgm.quest_active(), "no quest -> siren off")
	var q := Quest.new([], 10.0, 0)
	dm.quests.quest = q
	q.start()
	expect(bgm.quest_active(), "active quest -> siren on")
	q.status = Quest.Status.FAILED
	expect(not bgm.quest_active(), "finished quest -> siren off")
	dm.quests.quest = saved


func test_bgm_changes_only_instruments_by_situation() -> void:
	# 곡은 하나, 상황마다 악기 구성만 바뀐다: 5개 구성이 모두 같은 길이로 함께 돌고, 지금 장면만 들리게 교차한다
	var root: Window = Engine.get_main_loop().root
	var bgm = root.get_node("BgmService")
	var length := -1.0
	for key in bgm.SCENE_PATHS:
		expect(ResourceLoader.exists(bgm.SCENE_PATHS[key]), "%s arrangement exists" % key)
		var st: AudioStream = load(bgm.SCENE_PATHS[key])
		if length < 0.0:
			length = st.get_length()
		expect(absf(st.get_length() - length) < 0.01, "%s has the same length (stays in sync)" % key)
	expect(bgm.pick_scene(false, false, false, false) == "main", "main menu")
	expect(bgm.pick_scene(false, true, false, false) == "dungeon", "in the dungeon")
	expect(bgm.pick_scene(false, true, false, true) == "sleep", "sleeping")
	expect(bgm.pick_scene(false, true, true, true) == "urgent", "urgent quest wins")
	expect(bgm.pick_scene(true, false, false, false) == "ending", "ending")
	var before: String = bgm.current_scene()
	bgm.set_scene("urgent")
	bgm._update_mix(bgm.FADE_SEC / 2.0)
	expect(is_equal_approx(bgm.level("urgent"), 0.5), "half way into the urgent arrangement")
	bgm._update_mix(bgm.FADE_SEC)
	expect(bgm.level("urgent") == 1.0 and bgm.level("main") == 0.0 and bgm.level("dungeon") == 0.0, "only the urgent arrangement is heard")
	bgm.set_scene(before)
	bgm._update_mix(bgm.FADE_SEC * 2.0)
	expect(bgm.level(before) == 1.0, "back to %s" % before)


func test_fail_sound_only_on_failed_quest() -> void:
	var bgm = Engine.get_main_loop().root.get_node("BgmService")
	bgm._fail.stop()
	bgm.on_quest_result({"result": "success", "sp": 3})
	expect(not bgm.fail_sound_playing(), "success plays no spill sound")
	bgm.on_quest_result({"result": "failed"})
	expect(bgm._fail.stream != null, "spill sound loaded")
	bgm._fail.stop()


func test_wrong_types_in_file_fall_back_to_defaults() -> void:
	var s := SettingsService.sanitize({"fullscreen": "false", "vsync": 3, "max_fps": "144", "bgm_volume": NAN, "sfx_volume": "x", "keys": "bad"})
	expect(s["display_mode"] == SettingsService.MODE_WINDOWED and s["vsync"] == true, "non-bool values fall back")
	expect(s["max_fps"] == 60, "string fps falls back")
	expect(s["bgm_volume"] == 0.8 and s["sfx_volume"] == 0.8, "NaN and string volume fall back")
	expect(s["keys"] == KeyBindings.defaults(), "non-dict keys fall back")


func test_corrupt_file_loads_without_losing_other_values() -> void:
	var svc = _svc()
	var before: Dictionary = svc.values()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	var cfg := ConfigFile.new()
	cfg.set_value("options", "fullscreen", "false")
	cfg.set_value("options", "max_fps", 144)
	cfg.set_value("options", "keys_version", KeyBindings.VERSION)
	cfg.set_value("keys", "dash", KEY_C)
	cfg.set_value("keys", "old_action", KEY_V)
	cfg.save(TEST_PATH)
	svc.load_settings()
	expect(svc.max_fps == 144 and svc.keys["dash"] == KEY_C, "valid values survive a bad neighbour")
	svc.save_settings()
	var after := ConfigFile.new()
	after.load(TEST_PATH)
	expect(not after.has_section_key("keys", "old_action"), "unknown actions are not kept in the file")
	svc.apply_values(before)
	svc.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_tests_do_not_use_real_settings_file() -> void:
	var root: Window = Engine.get_main_loop().root
	expect(root.get_node("SaveService").settings_path != "user://settings.cfg", "save service uses a test path")
	expect(root.get_node("SettingsService").path != "user://settings.cfg", "settings service uses a test path")


func test_unapplied_change_asks_before_closing() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.request_close()
	expect(not panel.visible, "no change -> closes at once")
	panel.show_panel()
	panel.set_draft_value("max_fps", 30)
	expect(panel.is_dirty(), "change marks dirty")
	panel.request_close()
	expect(panel.visible and panel.confirm_visible(), "dirty close asks to confirm")
	panel.discard_and_close()
	expect(not panel.visible and _svc().max_fps != 30, "discard closes without applying")
	panel.queue_free()


func test_ctrl_tab_switches_tabs() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.next_tab(1)
	expect(panel.current_tab() == 1, "next tab")
	panel.next_tab(-1)
	panel.next_tab(-1)
	expect(panel.current_tab() == 2, "wraps backwards to the controls tab")
	panel.cancel()
	panel.queue_free()


func test_going_to_main_menu_clears_quest() -> void:
	var root: Window = Engine.get_main_loop().root
	var dm = root.get_node("DungeonManager")
	var q := Quest.new([], 10.0, 0)
	dm.quests.quest = q
	q.start()
	var menu := PauseMenu.new()
	# go_to_menu 는 씬을 바꾸므로 요청 정리 부분만 확인한다
	dm.quests.clear_pending()
	dm.quests.quest = null
	expect(not root.get_node("BgmService").quest_active(), "siren stops when the quest is cleared")
	expect(FileAccess.get_file_as_string("res://scripts/ui/pause_menu.gd").contains("DungeonManager.quests.quest = null"), "go_to_menu clears the quest")
	menu.free()


func test_unlimited_and_120_fps_are_kept() -> void:
	expect(SettingsService.sanitize({"max_fps": 0})["max_fps"] == 0, "unlimited (0) is kept")
	expect(SettingsService.sanitize({"max_fps": 120})["max_fps"] == 120, "120 fps is kept")
	expect(SettingsService.sanitize({"max_fps": 75})["max_fps"] == 60, "other values fall back to 60")


func test_legacy_fullscreen_flag_migrates_to_display_mode() -> void:
	expect(SettingsService.mode_from_saved({"fullscreen": true}) == SettingsService.MODE_FULLSCREEN, "old fullscreen=true -> fullscreen")
	expect(SettingsService.mode_from_saved({"fullscreen": false}) == SettingsService.MODE_WINDOWED, "old fullscreen=false -> windowed")
	expect(SettingsService.mode_from_saved({}) == SettingsService.MODE_WINDOWED, "missing value -> windowed")
	expect(SettingsService.mode_from_saved({"display_mode": 2, "fullscreen": true}) == SettingsService.MODE_BORDERLESS, "display_mode wins over the old flag")
	expect(SettingsService.mode_from_saved({"display_mode": "x"}) == SettingsService.MODE_WINDOWED, "wrong type falls back to windowed")


func test_resolution_candidates_fit_the_screen() -> void:
	expect(SettingsService.window_sizes_fitting(Vector2i(1920, 1080)) == [0, 1, 2, 3], "1080p screen shows up to 1600x900")
	expect(SettingsService.window_sizes_fitting(Vector2i(1280, 720)) == [0], "720p screen shows only 1280x720")
	expect(SettingsService.window_sizes_fitting(Vector2i(3840, 2160)).size() == 6, "4K screen shows every choice")
	for s in SettingsService.WINDOW_SIZES:
		expect(is_equal_approx(float(s.x) / float(s.y), 16.0 / 9.0) or s == Vector2i(1536, 864), "choice %s is 16:9" % s)


func test_screen_change_is_only_mode_or_resolution() -> void:
	var base := {"display_mode": 0, "window_size": 1, "max_fps": 60, "vsync": true}
	expect(not SettingsService.is_screen_change(base, base.merged({"max_fps": 144, "vsync": false}, true)), "fps / vsync alone needs no confirm")
	expect(SettingsService.is_screen_change(base, base.merged({"display_mode": 1}, true)), "mode change needs confirm")
	expect(SettingsService.is_screen_change(base, base.merged({"window_size": 2}, true)), "resolution change needs confirm")


func test_vsync_on_lets_vsync_govern_and_keeps_user_fps() -> void:
	expect(SettingsService.effective_max_fps(true, 30) == 0, "vsync on: engine cap is off")
	expect(SettingsService.effective_max_fps(false, 30) == 30, "vsync off: user fps is used")
	expect(SettingsService.effective_max_fps(false, 0) == 0, "vsync off + unlimited is unlimited")


func test_volume_edges_map_to_db() -> void:
	expect(SettingsService.volume_to_db(0.0) <= -80.0, "0% is silent")
	expect(is_equal_approx(SettingsService.volume_to_db(1.0), 0.0), "100% is 0 dB")
	expect(SettingsService.volume_to_db(0.01) > -80.0, "1% is audible")
	expect(SettingsService.volume_to_db(0.99) < 0.0, "99% is slightly below 0 dB")


func test_screen_change_waits_for_confirm_and_rejects_back() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.set_draft_value("display_mode", SettingsService.MODE_FULLSCREEN)
	panel.apply()
	expect(panel.screen_confirm_pending(), "screen change waits for confirmation")
	expect(svc.display_mode == SettingsService.MODE_FULLSCREEN, "change is applied temporarily")
	expect(svc.saved_values()["display_mode"] == SettingsService.MODE_WINDOWED, "but not saved yet")
	panel._reject_screen(false)
	expect(not panel.screen_confirm_pending(), "reject ends the wait")
	expect(svc.display_mode == SettingsService.MODE_WINDOWED, "reject restores the previous mode")
	expect(panel.is_dirty(), "draft is kept so it can be applied again")
	panel.queue_free()
	svc.path = old_path


func test_screen_confirm_saves_and_timeout_restores() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.set_draft_value("window_size", 4)
	panel.apply()
	panel._confirm_screen()
	expect(svc.saved_values()["window_size"] == 4, "confirm saves the resolution")
	expect(not panel.is_dirty(), "after confirm nothing is pending")
	panel.set_draft_value("window_size", 2)
	panel.apply()
	for i in SettingsPanel.CONFIRM_SECONDS:
		panel._on_screen_tick()
	expect(not panel.screen_confirm_pending(), "15 seconds without confirm ends the wait")
	expect(svc.window_size == 4, "timeout restores the saved resolution")
	expect(svc.saved_values()["window_size"] == 4, "timeout does not save")
	panel.queue_free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


func test_fps_only_change_needs_no_confirm() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.set_draft_value("max_fps", 120)
	panel.apply()
	expect(not panel.screen_confirm_pending(), "fps change applies at once")
	expect(svc.saved_values()["max_fps"] == 120, "fps change is saved")
	panel.queue_free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


func test_tab_reset_touches_only_current_tab() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.set_draft_value("max_fps", 144)
	panel.set_draft_value("sfx_volume", 0.25)
	panel.next_tab(1)
	panel.reset_defaults()
	expect(panel.draft()["sfx_volume"] == SettingsService.defaults()["sfx_volume"], "sound tab resets sound")
	expect(panel.draft()["max_fps"] == 144, "other tabs keep their draft")
	panel.cancel()
	panel.queue_free()


func test_preview_stops_when_panel_closes() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.next_tab(1)
	panel._toggle_preview()
	expect(panel._preview_on, "preview starts")
	panel._toggle_preview()
	expect(not panel._preview_on and panel._preview_timer.is_stopped(), "second press stops it at once")
	panel._toggle_preview()
	panel.cancel()
	expect(not panel._preview_on and panel._preview_timer.is_stopped(), "closing stops the preview")
	panel.queue_free()


func test_fixed_layout_coordinates_match_brief() -> void:
	var panel := SettingsPanel.new()
	var r: Dictionary = panel.layout_rects()
	expect(r["title"] == Rect2(60, 25, 145, 52), "title rect (R01 § 2)")
	expect(r["tab_0"] == Rect2(220, 30, 180, 48) and r["tab_1"] == Rect2(418, 30, 180, 48) and r["tab_2"] == Rect2(615, 30, 180, 48), "tab rects x=220/418/615")
	expect(r["panel"] == Rect2(38, 96, 888, 476), "left content panel rect")
	expect(r["side"] == Rect2(941, 96, 307, 476), "right description panel rect")
	expect(r["reset"] == Rect2(40, 614, 210, 58), "reset button rect")
	expect(r["cancel"] == Rect2(854, 614, 188, 58), "cancel button rect")
	expect(r["apply"] == Rect2(1060, 614, 188, 58), "apply button rect")
	panel.free()


func test_key_roles_follow_default_bindings() -> void:
	var roles := {}
	for k in SettingsVisuals.key_roles(KeyBindings.defaults()):
		roles[int(k["code"])] = k["role"]
	for code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		expect(roles[code] == "move", "move key %s" % code)
	expect(roles[KEY_SPACE] == "action" and roles[KEY_E] == "action" and roles[KEY_SHIFT] == "action", "space / E / shift are actions")
	for code in [KEY_1, KEY_2, KEY_3, KEY_4]:
		expect(roles[code] == "skill", "magic key %s" % code)
	for code in [KEY_ESCAPE, KEY_R, KEY_ENTER]:
		expect(roles[code] == "menu", "menu key %s" % code)
	expect(roles[KEY_TAB] == "ui", "tab is ui focus")
	expect(roles[KEY_T] == "" and roles[KEY_F1] == "", "unused keys have no role")


func test_rects_do_not_move_between_tabs() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	var before: Dictionary = panel.layout_rects()
	panel.next_tab(2)
	expect(panel.current_tab() == 2, "controls tab selected")
	expect(panel.layout_rects() == before, "rects do not move between tabs")
	panel.queue_free()
