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
	_quiet_sfx()  # F04: 이전 테스트가 남긴 음성 점유를 풀어 순서와 무관하게 만든다


func _dm():
	return Engine.get_main_loop().root.get_node("DungeonManager")


func test_every_approved_sfx_loads_as_ogg() -> void:
	var bgm = _bgm()
	for key in bgm.SFX_EVENTS:
		var path: String = str(bgm.SFX_EVENTS[key]["path"])
		expect(path.ends_with(".ogg"), "%s is an OGG" % key)
		expect(load(path) is AudioStreamOggVorbis, "%s loads" % key)


## F04: 음성 풀의 재생 상태 · 간격 기록을 비워 테스트 순서와 무관하게 시작한다 (실제 제품 상태는 바꾸지 않는다)
func _quiet_sfx() -> void:
	var bgm = _bgm()
	for event in bgm._sfx_pool:
		for p in bgm._sfx_pool[event]:
			p.stop()
	bgm._sfx_last.clear()


func test_same_event_inside_gap_is_dropped() -> void:
	_quiet_sfx()
	var bgm = _bgm()
	expect(bgm.play_sfx("success"), "first success plays")
	expect(not bgm.play_sfx("success"), "second success inside the gap is dropped")
	_quiet_sfx()
	expect(bgm.play_sfx("success"), "after clearing state the same event plays again (repeatable run)")
	_quiet_sfx()


## F02: 토큰으로 시작한 재생만 정지한다. 이미 끝났거나 다른 재생으로 재사용된 인스턴스는 건드리지 않는다
func test_stop_token_stops_only_its_own_playback() -> void:
	_quiet_sfx()
	var bgm = _bgm()
	var t1: int = bgm.play_sfx_token("stamp")
	expect(t1 != 0, "stamp token issued")
	expect(bgm._sfx_pool["stamp"][0].playing, "stamp is playing after the token play")
	bgm.stop_sfx_token(t1)
	expect(not bgm._sfx_pool["stamp"][0].playing, "own token stops its playback")
	var t2: int = bgm.play_sfx_token("stamp")
	bgm.stop_sfx_token(t1)  # 이미 끝난 토큰: 새 재생을 건드리면 안 된다
	expect(bgm._sfx_pool["stamp"][0].playing, "a stale token does not stop a reused instance")
	bgm.stop_sfx_token(t2)
	expect(not bgm._sfx_pool["stamp"][0].playing, "new token stops its own playback")
	_quiet_sfx()


## F03 정책: 근접 입고는 제한으로 거절된 재생을 큐에 쌓지 않고, 충분한 간격 뒤에만 다시 재생된다
func test_arrival_policy_drops_without_queueing_and_recovers() -> void:
	_quiet_sfx()
	var bgm = _bgm()
	expect(bgm.play_sfx("arrival"), "first arrival group plays")
	expect(not bgm.play_sfx("arrival"), "arrival inside the gap is refused, not queued")
	var pool_size: int = bgm._sfx_pool["arrival"].size()
	expect(pool_size <= int(bgm.SFX_EVENTS["arrival"]["voices"]), "arrival never exceeds its voice cap")
	_quiet_sfx()
	expect(bgm.play_sfx("arrival"), "arrival recovers after the state is clear (no delayed replay)")
	_quiet_sfx()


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
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "traveler_bread", "required": 1}], "time_limit": 30.0, "sp": 2, "alarm": false})
	expect(dm.quests.is_active(), "non-alarm quest is active")
	expect(not _bgm().quest_active(), "non-alarm quest does not count as an alarm")
	_reset(dm)


func test_alarm_quest_drives_siren() -> void:
	var dm = _dm()
	dm.spawn_quest_now({"fixed_lines": [{"item_kind": "potion_hp", "required": 1}], "time_limit": 30.0, "sp": 2})
	expect(_bgm().quest_active(), "default quest counts as an alarm")
	_reset(dm)
	expect(not _bgm().quest_active(), "siren condition ends with the quest")


func test_tutorial_has_no_alarm_bread_request_in_source() -> void:
	# 튜토리얼 씬을 띄우면 뒤 테스트의 던전 상태가 남아, 소스 문자열로 확인한다 (test_settings 와 같은 방식)
	var src := FileAccess.get_file_as_string("res://scripts/storage/tutorial_storage.gd")
	# TUT-FINAL-R01: 튜토리얼 일반 빵 요청 제거 (무경보 요청 경로 삭제). 튜토리얼이 경보 요청을 켜지 않는지만 확인한다
	expect(not src.contains("_spawn_bread_quest"), "tutorial no longer spawns the normal bread request")
	expect(not src.contains('spec["alarm"] = true'), "tutorial never forces alarm on")


## SOUND-FIX-01-02: 개별 효과음 게인 목표 절대값 (중복 가산 없음). 청취용 후보
func test_individual_gains_match_fix_02_targets() -> void:
	var bgm = _bgm()
	var want := {"arrival": 0.0, "pickup": 3.0, "shelve": 2.0, "success": -2.0, "stamp": -3.0, "appoint": -1.0}
	for key in want:
		expect(is_equal_approx(float(bgm.SFX_EVENTS[key]["db"]), float(want[key])), "%s target dB = %s" % [key, want[key]])
	expect(is_equal_approx(bgm.FAIL_DB, -3.0), "fail (shared with bad-order warning) target dB = -3")
	expect(is_equal_approx(bgm.SIREN_DB, -6.0), "siren target dB = -6")


## SOUND-FIX-01-02: 실제 플레이어에 목표값이 한 번만 적용된다 (실패 · 사이렌 플레이어 포함)
func test_gains_applied_to_players_once() -> void:
	_quiet_sfx()
	var bgm = _bgm()
	bgm.play_sfx("pickup")
	expect(is_equal_approx(bgm._sfx_pool["pickup"][0].volume_db, 3.0), "pickup player volume_db is 3 dB")
	bgm.play_warning()
	expect(is_equal_approx(bgm._fail.volume_db, bgm.FAIL_DB), "fail player volume_db is FAIL_DB")
	expect(is_equal_approx(bgm._siren.volume_db, bgm.SIREN_DB), "siren player volume_db is SIREN_DB")
	bgm._fail.stop()
	_quiet_sfx()
