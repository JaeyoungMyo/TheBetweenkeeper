# 3단계: 시간 정지 (4), 기적의 보호막, 임시 보관함 (바닥 한도 직전, 15초, 쿨타임 120초), 저장 왕복
extends TestBase

var tree: SceneTree


func _dm():
	return tree.root.get_node("DungeonManager")


func _im():
	return tree.root.get_node("ItemManager")


func _setup():
	var dm = _dm()
	var im = _im()
	MetaService.path = "user://meta_survival_test.cfg"
	MetaService.reset_all()
	dm.reset_run()
	im.reset_run()
	return [dm, im]


func _floor(im, n: int) -> void:
	var data := load("res://data/items/potion_hp.tres")
	for i in n:
		var it = im.create_item(data, 0)
		it.state = ItemInstance.State.INCOMING


func test_time_stop_needs_skill_and_cools_down() -> void:
	var r = _setup()
	var dm = r[0]
	expect(not dm.use_time_stop(), "locked without the skill")
	MetaService.levels["time_stop"] = 1
	expect(dm.use_time_stop() and dm.time_stopped(), "stops time after learning")
	expect(not dm.use_time_stop(), "no second use while stopped / on cooldown")
	expect(dm.time_stop_cooldown() == 60.0, "cooldown 60 s")
	dm.reset_run()
	MetaService.reset_all()


func test_time_stop_halved_in_boss_battle() -> void:
	var r = _setup()
	var dm = r[0]
	MetaService.levels["time_stop"] = 1  # 5초
	dm.flow.state = DungeonFlow.State.IN_BATTLE
	dm.flow.dungeon_no = 1
	dm.flow.battle_total = 3
	dm.flow.battle_index = 1
	dm.flow.midboss_battles.clear()
	dm.stop_left = 0.0
	dm.stop_cd = 0.0
	expect(dm.use_time_stop() and is_equal_approx(dm.stop_left, 5.0), "normal battle: full duration (got %f)" % dm.stop_left)
	dm.flow.battle_index = 3
	dm.stop_left = 0.0
	dm.stop_cd = 0.0
	expect(dm.flow.is_boss_battle(), "precondition: boss battle")
	expect(dm.use_time_stop() and is_equal_approx(dm.stop_left, 2.5), "boss battle: half duration (got %f)" % dm.stop_left)
	dm.flow.battle_index = 0  # reset_run 은 전투 번호를 되돌리지 않으므로 여기서 직접 되돌린다
	dm.flow.battle_total = 0
	dm.flow.state = DungeonFlow.State.READY
	dm.reset_run()
	MetaService.reset_all()


func test_time_stop_timer_runs_on_real_time_and_ends() -> void:
	var r = _setup()
	var dm = r[0]
	MetaService.levels["time_stop"] = 2  # 7초
	dm.use_time_stop()
	dm._tick_skill_timers(2.0)
	expect(dm.time_stopped() and dm.stop_cd > 0.0, "still stopped at 2 s, cooldown running")
	dm._tick_skill_timers(5.5)
	expect(not dm.time_stopped(), "stop ends after its duration")
	dm.reset_run()
	MetaService.reset_all()


func test_guard_once_per_run() -> void:
	var r = _setup()
	var dm = r[0]
	expect(not dm.try_guard(), "no guard without the skill")
	MetaService.levels["guard"] = 1
	expect(dm.try_guard(), "first failure is free")
	expect(not dm.try_guard(), "second failure in the same run falls")
	dm.reset_run()
	expect(dm.try_guard(), "a new run gets it again")
	dm.reset_run()
	MetaService.reset_all()


func test_temp_store_moves_general_items_then_returns() -> void:
	var r = _setup()
	var dm = r[0]
	var im = r[1]
	_floor(im, 40)
	MetaService.levels["temp_store"] = 1  # 5개 (DOC-08)
	var before: int = dm.floor_count()
	expect(dm.try_temp_store(), "temp store used on overflow")
	expect(dm.floor_count() == before - 5, "5 items leave the floor count (%d -> %d)" % [before, dm.floor_count()])
	expect(not dm.try_temp_store(), "no re-entry while holding")
	dm._tick_skill_timers(20.5)
	expect(dm.floor_count() == before and dm.temp_ids.is_empty(), "items return after 20 s, nothing lost")
	expect(not dm.try_temp_store(), "90 s cooldown blocks a second use")
	dm.reset_run()
	im.reset_run()
	MetaService.reset_all()


func test_temp_store_keeps_quest_items_and_saves() -> void:
	var r = _setup()
	var dm = r[0]
	var im = r[1]
	_floor(im, 40)
	MetaService.levels["temp_store"] = 2  # 10개 (DOC-08)
	dm.temp_cd = 0.0
	expect(dm.try_temp_store(), "used")
	var ext: Dictionary = dm.ext_capture()
	expect(ext["temp_ids"].size() == 10 and ext["temp_left"] > 0.0, "temp state captured")
	dm.reset_run()
	dm.ext_restore(ext)
	expect(dm.temp_ids.size() == 10, "temp ids restored after save/load")
	dm.reset_run()
	im.reset_run()
	MetaService.reset_all()
