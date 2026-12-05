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
	var r: Dictionary = panel.rebind("interact", KEY_Z)
	expect(r["swapped"] == "drop_item", "panel rebind swaps")
	panel.apply()
	expect(svc.max_fps == 144 and Engine.max_fps == 144, "applied fps")
	expect(TranslationServer.get_locale().begins_with("en"), "locale switched")
	expect(TranslationServer.translate("설정") == "Settings", "english text for menu")
	svc.load_settings()
	expect(svc.max_fps == 144 and svc.keys["interact"] == KEY_Z, "values survive save and reload")
	# 기본값으로: 사본만 기본값, 적용해야 반영
	panel.reset_defaults()
	expect(panel.draft()["keys"] == KeyBindings.defaults(), "defaults reset keys in draft")
	expect(svc.max_fps == 144, "defaults not applied until apply")
	panel.queue_free()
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


func test_fail_sound_only_on_failed_quest() -> void:
	var bgm = Engine.get_main_loop().root.get_node("BgmService")
	bgm._fail.stop()
	bgm.on_quest_result({"result": "success", "sp": 3})
	expect(not bgm.fail_sound_playing(), "success plays no spill sound")
	bgm.on_quest_result({"result": "failed"})
	expect(bgm._fail.stream != null, "spill sound loaded")
	bgm._fail.stop()
