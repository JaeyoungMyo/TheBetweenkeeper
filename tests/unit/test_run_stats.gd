# 판 통계 (엔딩 크레딧용): 올리기, 판 초기화, 엔딩 화면이 통계를 읽는지
extends TestBase


func test_stat_add_accumulates_and_reset_run_clears() -> void:
	var e = load("res://autoload/economy_manager.gd").new()
	e.run_stats = {}
	e.stat_add("intake", 3)
	e.stat_add("intake")
	expect(e.stat("intake") == 4, "intake adds up (got %d)" % e.stat("intake"))
	expect(e.stat("quest_failed") == 0, "missing keys read as 0")
	e.run_stats = {}
	expect(e.stat("intake") == 0, "clearing the run stats resets them")
	e.free()


func test_ending_scene_reads_the_run_stats() -> void:
	var eco = Engine.get_main_loop().root.get_node("EconomyManager")
	eco.reset_run()
	eco.stat_add("sold", 7)
	eco.stat_add("quest_success", 2)
	var ending = load("res://scenes/ending/ending.tscn").instantiate()
	Engine.get_main_loop().root.add_child(ending)
	expect(ending._credits_text().contains("마을에서 판매  7개"), "credits show the sold count")
	expect(ending._credits_text().contains("긴급 요청 성공  2회"), "credits show the quest success count")
	expect(ending._time_text(125000) == "02:05", "time shows minutes and seconds")
	expect(ending._time_text(3725000) == "1:02:05", "time shows hours when over an hour")
	ending.queue_free()
	eco.reset_run()


func test_play_time_keeps_fractions_of_a_millisecond() -> void:
	EconomyManager.reset_run()
	var dm = load("res://autoload/dungeon_manager.gd").new()
	for i in 600:
		dm._add_play_ms(1.0 / 60.0)
	var ms := EconomyManager.stat("play_ms")
	expect(ms >= 9999 and ms <= 10001, "600 frames at 60fps add up to about 10000 ms (got %d)" % ms)
	dm.free()
	EconomyManager.reset_run()
