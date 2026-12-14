# 진엔딩 5-2 잔여 B: 용사의 마지막 요청 모드 중 autoload 의 매 프레임 처리가 멈추는지 격리 검증.
# 실제 DungeonManager · MagicService 노드의 _process 를 직접 호출한다. 저장 · 메타는 건드리지 않는다.
extends TestBase


func test_running_flag_follows_mode_lifetime() -> void:
	expect(not LastRequestMode.running, "flag starts off")
	var lr := LastRequestMode.new()
	lr.enter(Rect2(580, 470, 120, 120), Vector2(40, 40))
	expect(LastRequestMode.running, "enter sets running")
	lr.exit()
	expect(not LastRequestMode.running, "exit clears running")
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(lr)
	lr.enter(Rect2(580, 470, 120, 120), Vector2(40, 40))
	lr.queue_free()
	await tree.process_frame
	await tree.process_frame
	expect(not LastRequestMode.running, "removing the node from the tree clears running")


func test_dungeon_timers_do_not_advance_in_last_request() -> void:
	var saved_stop := DungeonManager.stop_left
	var saved_cd := DungeonManager.temp_cd
	var saved_ms := DungeonManager._play_ms_acc
	DungeonManager.stop_left = 3.0
	DungeonManager.temp_cd = 3.0
	var lr := LastRequestMode.new()
	lr.enter(Rect2(580, 470, 120, 120), Vector2(40, 40))
	DungeonManager._process(5.0)
	expect(is_equal_approx(DungeonManager.stop_left, 3.0), "skill timer frozen in last request")
	expect(is_equal_approx(DungeonManager.temp_cd, 3.0), "cooldown frozen in last request")
	expect(is_equal_approx(DungeonManager._play_ms_acc, saved_ms), "play time frozen in last request")
	lr.exit()
	lr.free()
	DungeonManager._process(1.0)
	expect(DungeonManager.stop_left < 3.0, "timers resume after exit")
	DungeonManager.stop_left = saved_stop
	DungeonManager.temp_cd = saved_cd
	DungeonManager._play_ms_acc = saved_ms


func test_magic_effects_do_not_advance_in_last_request() -> void:
	var saved: Dictionary = MagicService._active.duplicate(true)
	MagicService._active = {"test_group": {"left": 4.0}}
	var lr := LastRequestMode.new()
	lr.enter(Rect2(580, 470, 120, 120), Vector2(40, 40))
	MagicService._process(2.0)
	expect(is_equal_approx(float(MagicService._active["test_group"]["left"]), 4.0), "magic effect frozen")
	lr.exit()
	lr.free()
	MagicService._active = saved
