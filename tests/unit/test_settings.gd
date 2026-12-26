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
	for t in ["새 게임", "이어하기", "설정", "게임 종료", "계속하기 (ESC)", "적용", "기본값으로"]:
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


func test_unapplied_change_closes_without_asking() -> void:
	# SETTINGS-UI-01-R03-R01: 닫기 확인 팝업 없음. 변경이 있어도 취소는 바로 버리고 닫는다
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel._cancel_button.pressed.emit()
	expect(not panel.visible, "no change -> closes at once")
	panel.show_panel()
	panel.set_draft_value("max_fps", 30)
	expect(panel.is_dirty(), "change marks dirty")
	panel._cancel_button.pressed.emit()
	expect(not panel.visible and _svc().max_fps != 30, "cancel closes without asking and without applying")
	panel.queue_free()


## PLAY-FIX-13 P01 (RQA-0028): 영어를 적용하면 열린 설정창에 한글이 남지 않고, 제목 · 15초 안내문이 제 칸 안에 있다
func test_english_settings_panel_has_no_korean_and_fits() -> void:
	var locale := TranslationServer.get_locale()
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()  # 한국어로 만든 뒤 언어를 바꾼다
	TranslationServer.set_locale("en")
	panel.next_tab(0)
	var left: Array[String] = []
	var note: Label = null
	var title: Label = null
	for node in panel.find_children("*", "Control", true, false):
		if node is Label or node is Button:
			var text: String = node.tr(node.text) if node.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else ""
			for i in text.length():
				if text.unicode_at(i) >= 0xAC00 and text.unicode_at(i) <= 0xD7A3 and not node is OptionButton:
					left.append(text)
					break
			if node.text == "설정":
				title = node
			if node.text.begins_with("화면 모드나 해상도"):
				note = node
	expect(left.is_empty(), "no Korean left in English: %s" % str(left))
	expect(title != null and title.position.x + title.get_minimum_size().x <= SettingsPanel.TAB_RECTS[0].position.x, "title stays left of the tabs")
	expect(note != null and note.get_minimum_size().x <= 780.0, "15s note fits in the panel")
	panel.cancel()
	panel.queue_free()
	TranslationServer.set_locale(locale)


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


# ---- R02 자체 검증 (Q03 · Q04 · Q07 · Q08 · Q09 · Q10 · Q11 · Q12) ----

func test_q08_apply_disabled_until_changed_and_tab_keeps_draft() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	expect(panel._apply_button.disabled, "Q08: apply disabled when nothing changed")
	panel.set_draft_value("sfx_volume", 0.33)
	expect(not panel._apply_button.disabled, "Q08: apply enabled after a change")
	panel.next_tab(1)
	panel.next_tab(-1)
	expect(panel.draft()["sfx_volume"] == 0.33, "Q08: temporary change survives tab moves")
	panel.cancel()
	expect(svc.sfx_volume == SettingsService.defaults()["sfx_volume"], "Q08: cancel restores saved volume")
	panel.queue_free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


func test_q08_apply_persists_across_reload() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults().merged({"max_fps": 120, "bgm_volume": 0.55}, true))
	svc.load_settings()
	expect(svc.max_fps == 120 and is_equal_approx(svc.bgm_volume, 0.55), "Q08: applied values survive reload from file")
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


func test_q09_reset_does_not_save_before_apply() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.set_draft_value("sfx_volume", 0.2)
	panel.reset_defaults()  # 화면 탭 기준 (현재 탭만)
	expect(panel.draft()["sfx_volume"] == 0.2, "Q09: reset touches only the current tab")
	panel.next_tab(1)
	panel.reset_defaults()
	expect(panel.draft()["sfx_volume"] == SettingsService.defaults()["sfx_volume"], "Q09: sound tab reset to 80%")
	var saved := ConfigFile.new()
	saved.load(TEST_PATH)
	expect(float(saved.get_value("options", "sfx_volume", -1.0)) == SettingsService.defaults()["sfx_volume"], "Q09: reset is not written to file before apply")
	panel.next_tab(1)
	expect(not panel._reset_button.visible, "Q09: reset button hidden on the controls tab")
	panel.cancel()
	panel.queue_free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


func test_q04_vsync_on_uncaps_engine_and_fps_choices() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults().merged({"vsync": true, "max_fps": 144}, true))
	expect(Engine.max_fps == 0, "Q04: vsync on -> engine cap removed")
	svc.apply_values(SettingsService.defaults().merged({"vsync": false, "max_fps": 144}, true))
	expect(Engine.max_fps == 144, "Q04: vsync off -> previous fps used")
	svc.apply_values(SettingsService.defaults().merged({"vsync": false, "max_fps": 0}, true))
	expect(Engine.max_fps == 0, "Q04: unlimited means engine uncapped")
	for f in [30, 60, 120, 144, 0]:
		expect(SettingsService.sanitize({"max_fps": f})["max_fps"] == f, "Q04: fps %d accepted" % f)
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


func test_q10_volume_defaults_and_percent_steps() -> void:
	var d := SettingsService.defaults()
	expect(d["master_volume"] == 1.0 and d["bgm_volume"] == 0.8 and d["sfx_volume"] == 0.8, "Q10: defaults 100/80/80")
	for pct in [0, 1, 99, 100]:
		var v := SettingsService.clamp_volume(pct / 100.0)
		expect(is_equal_approx(v * 100.0, float(pct)), "Q10: %d%% maps back exactly" % pct)
	expect(SettingsService.volume_to_db(0.0) <= -80.0 and is_equal_approx(SettingsService.volume_to_db(1.0), 0.0), "Q10: 0% silent, 100% 0 dB")


func test_q11_preview_clips_are_static_checked() -> void:
	# 정적 검증: 미리 듣기 4종의 실제 음원 길이. 간격 1초와 비교한다 (청취 검증 아님)
	var long_clips := []
	for event in SettingsPanel.PREVIEW_EVENTS:
		var spec: Dictionary = BgmService.SFX_EVENTS[event]
		var stream: AudioStream = load(spec["path"])
		expect(stream != null, "Q11: clip loads for %s" % event)
		if stream != null:
			long_clips.append("%s=%.3fs" % [event, stream.get_length()])
	print("Q11 clip lengths (s): ", long_clips)
	expect(SettingsPanel.PREVIEW_INTERVAL == 1.0, "Q11: start interval is 1 second")


func test_q11_preview_is_removed_on_leave_and_on_close() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	panel.next_tab(1)
	panel._toggle_preview()
	panel.next_tab(-1)
	expect(not panel._preview_on and panel._preview_timer.is_stopped(), "Q11: leaving the sound tab stops preview")
	panel.queue_free()


func test_q12_english_labels_fit_their_boxes() -> void:
	var old_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	var problems := []
	for page in panel._pages:
		_check_fit(page, problems)
	_check_fit(panel._stage, problems)
	print("Q12 English fit problems: ", problems)
	expect(problems.is_empty(), "Q12: no English label wider than its box")
	panel.queue_free()
	TranslationServer.set_locale(old_locale)


func _check_fit(node: Node, problems: Array) -> void:
	if node is Label and not (node as Label).autowrap_mode:
		var l := node as Label
		var need := l.get_minimum_size().x
		if need > l.size.x + 1.0 and l.size.x > 0.0:
			problems.append("%s need %.0f have %.0f" % [l.text.left(24), need, l.size.x])
	for c in node.get_children():
		_check_fit(c, problems)


func test_q02_window_larger_than_screen_is_fitted_without_saving() -> void:
	expect(SettingsService.fitted_window_size(Vector2i(2560, 1440), Vector2i(1920, 1080)) == Vector2i(1920, 1080), "Q02: 2560x1440 on 1080p screen -> 1920x1080")
	expect(SettingsService.fitted_window_size(Vector2i(1536, 864), Vector2i(1920, 1080)) == Vector2i(1536, 864), "Q02: fitting size kept")
	expect(SettingsService.fitted_window_size(Vector2i(3840, 2160), Vector2i(1280, 720)) == Vector2i(1280, 720), "Q02: tiny screen -> 1280x720")
	expect(SettingsService.fitted_window_size(Vector2i(2560, 1440), Vector2i(0, 0)) == Vector2i(2560, 1440), "Q02: unknown screen size leaves the value")


func test_q05_pause_menu_opens_and_returns_settings() -> void:
	var menu := PauseMenu.new()
	Engine.get_main_loop().root.add_child(menu)
	menu._open_settings()
	var panel: SettingsPanel = menu._settings
	expect(panel != null and panel.visible, "Q05: pause menu opens the settings panel")
	var closed_seen := [false]
	panel.closed.connect(func() -> void: closed_seen[0] = true)
	panel.cancel()
	expect(closed_seen[0] and not panel.visible, "Q05: closing returns and emits closed")
	expect(SettingsPanel.closed_by_esc_frame == Engine.get_process_frames(), "Q05: esc-frame guard set so the same frame does not reopen")
	menu.queue_free()


func test_q07_esc_and_ctrl_tab_reach_the_panel() -> void:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	panel.get_viewport().push_input(esc)
	expect(not panel.visible, "Q07: ESC closes an unchanged panel")
	panel.show_panel()
	panel.set_draft_value("sfx_volume", 0.5)
	panel.get_viewport().push_input(esc)
	expect(panel.visible and not panel.is_dirty(), "Q07: first ESC on a dirty panel cancels the changes and keeps the panel open")
	panel.cancel()
	panel.show_panel()
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.physical_keycode = KEY_TAB
	tab.ctrl_pressed = true
	tab.pressed = true
	panel.get_viewport().push_input(tab)
	expect(panel.current_tab() == 1, "Q07: Ctrl+Tab moves to the next tab")
	panel.cancel()
	panel.queue_free()


## 하단 버튼은 화면 확인 대기 중에는 되돌리기 · 확인, 평소에는 취소 · 적용 동작을 한다 (실제 pressed 신호로 확인)
## SETTINGS-UI-01-R03-R01: 닫기 확인 팝업 (적용 후 닫기 · 버리고 닫기 · 돌아가기) 은 제거되었다
func test_bottom_buttons_follow_their_labels() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)

	# 적용 → 화면 확인 대기 → 확인: 저장하고 창은 연다
	panel.show_panel()
	panel.set_draft_value("window_size", 0)
	panel._apply_button.pressed.emit()  # 적용
	expect(panel.screen_confirm_pending(), "apply waits for screen confirmation")
	panel._apply_button.pressed.emit()  # 확인
	expect(not panel.screen_confirm_pending() and panel.visible, "confirm saves and keeps the panel open")
	expect(svc.saved_values()["window_size"] == 0, "confirm button saves the resolution")

	# 되돌리기: 이전 값으로 돌아가고 창은 연다
	panel.show_panel()
	panel.set_draft_value("window_size", 2)
	panel._apply_button.pressed.emit()  # 적용
	panel._cancel_button.pressed.emit()  # 되돌리기
	expect(panel.visible and not panel.screen_confirm_pending(), "revert button only reverts")
	expect(svc.window_size == 0, "revert restores the resolution")

	# 취소: 변경을 버리고 바로 닫는다 (확인 팝업 없음)
	panel.show_panel()
	panel.set_draft_value("window_size", 2)
	panel._cancel_button.pressed.emit()  # 취소
	expect(not panel.visible and svc.window_size == 0, "cancel discards and closes without a popup")
	panel.queue_free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


## ---- COVERAGE-IMPROVE-20: 하단 버튼 실제 클릭 · 화면 확인 중 실제 ESC ----

func _cov20_panel() -> SettingsPanel:
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	return panel


func _cov20_send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _cov20_esc() -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = pressed
		_cov20_send(ev)
	await Engine.get_main_loop().process_frame
	await Engine.get_main_loop().process_frame


func test_cov20_the_reset_button_resets_the_draft_only() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var svc = _svc()
	var old_path: String = svc.path
	var size: Vector2i = tree.root.size
	tree.root.size = Vector2i(1280, 720)
	svc.path = TEST_PATH
	var changed: Dictionary = SettingsService.defaults()
	changed["max_fps"] = 144
	changed["sfx_volume"] = 0.25
	svc.apply_values(changed)
	var panel := _cov20_panel()
	await tree.process_frame
	await tree.process_frame
	var at := tree.root.get_final_transform() * panel._reset_button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	_cov20_send(move)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = pressed
		_cov20_send(ev)
	await tree.process_frame
	expect(panel._draft["max_fps"] == SettingsService.defaults()["max_fps"] and panel.is_dirty(), "the click resets this tab's draft")
	expect(panel._draft["sfx_volume"] == 0.25, "the other tab is left alone")
	expect(svc.saved_values()["max_fps"] == 144, "nothing is saved before apply")
	panel.free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path
	tree.root.size = size


func test_cov20_esc_during_the_screen_wait_reverts_and_keeps_the_window() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	svc.apply_values(SettingsService.defaults())
	var panel := _cov20_panel()
	await Engine.get_main_loop().process_frame
	panel.set_draft_value("display_mode", SettingsService.MODE_FULLSCREEN)
	panel.apply()
	expect(panel.screen_confirm_pending(), "precondition: waiting for confirmation")
	await _cov20_esc()
	expect(not panel.screen_confirm_pending() and panel.visible, "the first Esc ends the wait and keeps the window")
	expect(svc.display_mode == SettingsService.MODE_WINDOWED and svc.saved_values()["display_mode"] == SettingsService.MODE_WINDOWED, "the screen is back and nothing is saved")
	await _cov20_esc()
	expect(not panel.visible, "the second Esc closes it")
	panel.free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path


# --- IMPROVE-23: R02 (시작 시 화면 모드 재적용) ---

## 화면 적용 호출만 기록한다 (headless 는 실제 창을 바꾸지 못하므로 호출 · 상태를 본다)
class SpySettings extends "res://autoload/settings_service.gd":
	var applied := []
	func _apply_display() -> void:
		applied.append(display_mode)


func test_imp23_the_saved_screen_mode_is_applied_once_more_after_the_first_frame() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var cfg := ConfigFile.new()
	cfg.set_value("options", "display_mode", SettingsService.MODE_FULLSCREEN)
	cfg.set_value("options", "window_size", 2)
	cfg.save(TEST_PATH)
	var bytes := FileAccess.get_file_as_bytes(TEST_PATH)
	var spy := SpySettings.new()
	spy.path = TEST_PATH
	tree.root.add_child(spy)
	expect(spy.applied == [SettingsService.MODE_FULLSCREEN], "boot applies the saved mode at once")
	for i in 5:
		await tree.process_frame
	expect(spy.applied == [SettingsService.MODE_FULLSCREEN, SettingsService.MODE_FULLSCREEN], "and exactly once more after the window is ready")
	expect(spy.display_mode == SettingsService.MODE_FULLSCREEN and spy.window_size == 2 and FileAccess.get_file_as_bytes(TEST_PATH) == bytes, "the values and the file are left as they were")
	spy.free()
	_svc().apply_all()
	KeyBindings.apply_direction_aliases(_svc().keys)


func test_imp23_switching_screen_modes_back_and_forth_keeps_the_other_values() -> void:
	var svc = _svc()
	var old_path: String = svc.path
	svc.path = TEST_PATH
	var start: Dictionary = SettingsService.defaults()
	start["window_size"] = 4
	start["max_fps"] = 144
	start["bgm_volume"] = 0.25
	svc.apply_values(start)
	var panel := SettingsPanel.new()
	Engine.get_main_loop().root.add_child(panel)
	panel.show_panel()
	for round_no in 2:
		for mode in [SettingsService.MODE_FULLSCREEN, SettingsService.MODE_BORDERLESS]:
			panel.set_draft_value("display_mode", mode)
			panel.apply()
			panel._reject_screen(false)
			expect(svc.values() == start and svc.saved_values() == start, "round %d mode %d: a rejected change leaves every value" % [round_no, mode])
	for mode in [SettingsService.MODE_FULLSCREEN, SettingsService.MODE_BORDERLESS, SettingsService.MODE_WINDOWED]:
		panel.set_draft_value("display_mode", mode)
		panel.apply()
		panel._confirm_screen()
		expect(svc.saved_values()["display_mode"] == mode and svc.window_size == 4 and svc.max_fps == 144 and svc.bgm_volume == 0.25, "mode %d confirmed: only the mode changed" % mode)
	expect(svc.values() == start, "back in windowed mode the values are as at the start")
	panel.free()
	svc.apply_values(SettingsService.defaults())
	svc.path = old_path
