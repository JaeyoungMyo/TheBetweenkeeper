# 긴급 요청 알람 (URGENT-SOUND-01): 요청 발생 시 1회, 남은 시간 20% 도달 시 1회 추가, 퀘스트당 최대 2회,
# 중첩 금지, 완료 · 실패 시 즉시 중단, 다음 요청에서 상태 초기화, 음량은 SFX 버스 설정을 따른다 (Q01~Q07 의 로직 검증).
extends TestBase


func _bgm():
	return Engine.get_main_loop().root.get_node("BgmService")


func _dm():
	return Engine.get_main_loop().root.get_node("DungeonManager")


## 알람 상태를 시험 요청으로 맞추고 테스트 뒤 원래 요청으로 되돌린다
func _with_quest(q: Quest, body: Callable) -> void:
	var dm = _dm()
	var saved = dm.quests.quest
	dm.quests.quest = q
	body.call()
	dm.quests.quest = saved
	_bgm().stop_alarm()
	_bgm()._alarm_quest = null


func _alarm_quest(limit: float) -> Quest:
	var q := Quest.new([{"item_kind": "potion_hp", "required": 1}], limit, 0)
	q.start()
	return q


func test_q01_first_alarm_plays_once_on_quest_start() -> void:
	var bgm = _bgm()
	var q := _alarm_quest(30.0)
	_with_quest(q, func() -> void:
		bgm._update_alarm()
		expect(bgm.alarm_playing(), "alarm plays when an urgent quest starts")
		expect(bgm.alarm_count() == 1, "first play counts once")
		bgm._alarm.stop()  # 재생 종료를 흉내낸다
		bgm._update_alarm()
		expect(bgm.alarm_count() == 1, "no repeat once the first alarm ends (no loop, no re-call)")
	)


func test_q02_warning_alarm_at_twenty_percent() -> void:
	var bgm = _bgm()
	var q := _alarm_quest(30.0)
	_with_quest(q, func() -> void:
		bgm._update_alarm()
		bgm._alarm.stop()
		q.remaining = 6.5  # 21.7%: 아직 임박 전
		bgm._update_alarm()
		expect(bgm.alarm_count() == 1, "no warning above 20 percent")
		q.remaining = 5.9  # 20% 이하 도달
		bgm._update_alarm()
		expect(bgm.alarm_count() == 2, "warning alarm plays at 20 percent")
		bgm._alarm.stop()
		q.remaining = 3.0
		bgm._update_alarm()
		expect(bgm.alarm_count() == 2, "warning plays only once per quest")
	)


func test_q03_never_more_than_two_per_quest() -> void:
	var bgm = _bgm()
	var q := _alarm_quest(30.0)
	_with_quest(q, func() -> void:
		for i in 20:
			q.remaining = maxf(0.0, 30.0 - float(i) * 1.6)  # 30 → 0 까지 내려간다
			bgm._update_alarm()
			bgm._alarm.stop()
		expect(bgm.alarm_count() <= 2, "at most 2 plays per quest (got %d)" % bgm.alarm_count())
		expect(bgm.alarm_count() == 2, "both plays happen over the quest")
	)


func test_q04_warning_cancelled_when_first_alarm_still_playing() -> void:
	var bgm = _bgm()
	var q := _alarm_quest(30.0)
	_with_quest(q, func() -> void:
		bgm._update_alarm()  # 첫 알림이 아직 재생 중
		q.remaining = 2.0
		bgm._update_alarm()
		expect(bgm.alarm_count() == 1, "overlapping warning is cancelled, not played on top")
		bgm._alarm.stop()  # 첫 알림 종료
		bgm._update_alarm()
		expect(bgm.alarm_count() == 1 and not bgm.alarm_playing(), "cancelled warning is not replayed later")
	)


func test_q05_completion_and_failure_stop_immediately() -> void:
	var bgm = _bgm()
	var q := _alarm_quest(30.0)
	_with_quest(q, func() -> void:
		bgm._update_alarm()
		expect(bgm.alarm_playing(), "alarm playing before the result")
		q.status = Quest.Status.SUCCESS  # 실제 QuestController 가 판정 시 하는 상태 전환
		bgm.on_quest_result({"result": "success", "sp": 1})
		expect(not bgm.alarm_playing(), "success stops the alarm at once")
		q.remaining = 1.0
		bgm._update_alarm()
		expect(bgm.alarm_count() == 1 and not bgm.alarm_playing(), "a finished quest never re-arms the alarm")
	)
	var f := _alarm_quest(30.0)
	_with_quest(f, func() -> void:
		bgm._update_alarm()
		f.status = Quest.Status.FAILED  # 실제 QuestController.tick 의 실패 전환
		bgm._update_alarm()
		expect(not bgm.alarm_playing(), "failure stops the alarm at once")
	)


func test_q06_next_urgent_quest_resets_state() -> void:
	var bgm = _bgm()
	var first := _alarm_quest(30.0)
	_with_quest(first, func() -> void:
		bgm._update_alarm()
		first.remaining = 1.0
		bgm._update_alarm()
		bgm._alarm.stop()
	)
	var second := _alarm_quest(30.0)
	_with_quest(second, func() -> void:
		bgm._update_alarm()
		expect(bgm.alarm_playing() and bgm.alarm_count() == 1, "new urgent quest plays its first alarm again")
		bgm._alarm.stop()  # 첫 알림이 끝난 뒤 (다음 요청은 보통 이보다 훨씬 뒤에 온다)
		second.remaining = 5.9
		bgm._update_alarm()
		expect(bgm.alarm_count() == 2, "new quest gets its own 20 percent warning")
	)


func test_q07_alarm_follows_sfx_bus_and_volume_setting() -> void:
	var bgm = _bgm()
	expect(bgm._alarm.bus == "SFX", "alarm uses the SFX bus (volume setting applies)")
	expect(bgm._alarm.stream != null, "urgent_alarm.ogg loads")
	expect(not (bgm._alarm.stream is AudioStreamOggVorbis and bgm._alarm.stream.loop), "alarm stream loop is off")
	expect(is_equal_approx(bgm._alarm.volume_db, bgm.ALARM_DB), "alarm volume follows ALARM_DB target")
