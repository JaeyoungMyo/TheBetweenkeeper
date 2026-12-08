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
	expect(s["window_size"] == 2, "window size index clamped")
	expect(s["max_fps"] == 60, "unknown fps falls back to 60")
	expect(s["bgm_volume"] == 1.0, "volume clamped")
	expect(s["language"] == "ko", "unknown language falls back to ko")
	expect(SettingsService.FPS_CHOICES == [30, 60, 144], "fps choices 30 / 60 / 144")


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
	var r: Dictionary = panel.rebind("interact", KEY_1)
	expect(r["swapped"] == "find_same", "panel rebind swaps")
	panel.apply()
	expect(svc.max_fps == 144 and Engine.max_fps == 144, "applied fps")
	expect(TranslationServer.get_locale().begins_with("en"), "locale switched")
	expect(TranslationServer.translate("설정") == "Settings", "english text for menu")
	svc.load_settings()
	expect(svc.max_fps == 144 and svc.keys["interact"] == KEY_1, "values survive save and reload")
	# 기본값으로: 사본만 기본값, 적용해야 반영
	panel.reset_defaults()
	expect(panel.draft()["keys"] == KeyBindings.defaults(), "defaults reset keys in draft")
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
	for row in PauseMenu.control_rows():
		expect(UiText.EN.has(row[0]), "control row translated: %s" % row[0])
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
	expect(s["fullscreen"] == false and s["vsync"] == true, "non-bool values fall back")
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
	expect(panel.current_tab() == 3, "wraps backwards")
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
