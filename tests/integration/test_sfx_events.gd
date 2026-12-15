# 승인 효과음 (TUT-06-S01): 파일 로드, 간격 중복 방지, 동시 음성 상한, 튜토리얼 일반 빵 요청 무경보,
# 정식 요청 기본 경보 유지, 경보 요청만 사이렌 대상.
extends TestBase

var tree: SceneTree


func _bgm():
	return Engine.get_main_loop().root.get_node("BgmService")


## 다른 테스트에 상태를 남기지 않도록 던전 · 아이템 상태를 되돌린다
func _reset(dm) -> void:
	dm.quests.clear_pending()
	dm.quests.quest = null
	dm.reset_run()
	ItemManager.reset_run()


func _dm():
	return Engine.get_main_loop().root.get_node("DungeonManager")


func test_every_approved_sfx_loads_as_ogg() -> void:
	var bgm = _bgm()
	for key in bgm.SFX_EVENTS:
		var path: String = str(bgm.SFX_EVENTS[key]["path"])
		expect(path.ends_with(".ogg"), "%s is an OGG" % key)
		expect(load(path) is AudioStreamOggVorbis, "%s loads" % key)


func test_same_event_inside_gap_is_dropped() -> void:
	var bgm = _bgm()
	bgm._sfx_last.clear()
	expect(bgm.play_sfx("success"), "first success plays")
	expect(not bgm.play_sfx("success"), "second success inside the gap is dropped")
	bgm._sfx_last.clear()


func test_voices_are_capped_per_event() -> void:
	var bgm = _bgm()
	bgm._sfx_last.clear()
	for i in 6:
		bgm._sfx_last.clear()  # 간격 검사를 풀고 음성 상한만 본다
		bgm.play_sfx("pickup")
	expect(bgm._sfx_pool["pickup"].size() <= int(bgm.SFX_EVENTS["pickup"]["voices"]), "pickup never exceeds its voice cap")
	bgm._sfx_last.clear()


func test_unknown_event_is_ignored() -> void:
	expect(not _bgm().play_sfx("no_such_event"), "unknown event plays nothing")


func test_quest_alarm_defaults_to_on_for_formal_requests() -> void:
	var q := Quest.new([], 10.0, 0)
	expect(q.alarm, "a quest without an explicit flag is an alarm quest (formal policy kept)")


func test_non_alarm_quest_does_not_drive_siren_or_urgent_bgm() -> void:
	var dm = _dm()
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "bread", "required": 1}], "time_limit": 30.0, "sp": 2, "alarm": false})
	expect(dm.quests.is_active(), "non-alarm quest is active")
	expect(not _bgm().quest_active(), "non-alarm quest does not count as an alarm")
	_reset(dm)


func test_alarm_quest_drives_siren() -> void:
	var dm = _dm()
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}], "time_limit": 30.0, "sp": 2})
	expect(_bgm().quest_active(), "default quest counts as an alarm")
	_reset(dm)
	expect(not _bgm().quest_active(), "siren condition ends with the quest")


func test_tutorial_bread_request_is_marked_non_alarm_in_source() -> void:
	# 튜토리얼 씬을 띄우면 뒤 테스트의 던전 상태가 남아, 소스 문자열로 확인한다 (test_settings 와 같은 방식)
	var src := FileAccess.get_file_as_string("res://scripts/storage/tutorial_storage.gd")
	expect(src.contains('spec["alarm"] = false'), "tutorial bread request sets alarm = false")
	expect(not src.contains('spec["alarm"] = true'), "tutorial never forces alarm on for the bread request")
