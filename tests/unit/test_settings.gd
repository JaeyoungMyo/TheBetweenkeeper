# 설정: 음량 범위 보정과 데시벨 변환 (파일을 건드리지 않는 순수 함수만 검사한다)
extends TestBase


func test_volume_is_clamped_to_zero_one() -> void:
	expect(SettingsService.clamp_volume(-0.5) == 0.0, "below zero clamps to 0")
	expect(SettingsService.clamp_volume(1.7) == 1.0, "above one clamps to 1")
	expect(is_equal_approx(SettingsService.clamp_volume(0.4), 0.4), "in range is kept")


func test_zero_volume_is_silent_and_full_is_zero_db() -> void:
	expect(SettingsService.volume_to_db(0.0) <= -80.0, "zero volume is silent")
	expect(is_equal_approx(SettingsService.volume_to_db(1.0), 0.0), "full volume is 0 dB")
	expect(SettingsService.volume_to_db(0.5) < 0.0, "half volume is below 0 dB")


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
