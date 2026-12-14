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


func test_white_fade_is_real_single_and_cleans_up() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var lr := LastRequestMode.new()
	tree.root.add_child(lr)
	lr.enter(Rect2(580, 470, 120, 120), Vector2(40, 40))
	var started := [0]
	var finished := [0]
	lr.fade_started.connect(func() -> void: started[0] += 1)
	lr.fade_finished.connect(func() -> void: finished[0] += 1)
	lr.begin_fade()
	lr.begin_fade()  # 중복 호출
	var layers := 0
	for c in lr.get_children():
		if c is CanvasLayer:
			layers += 1
	expect(layers == 1, "one fade layer only")
	expect(started[0] == 1, "fade_started once")
	await tree.create_timer(LastRequestMode.FADE_IN_SEC + LastRequestMode.FADE_HOLD_SEC + 0.8).timeout
	expect(finished[0] == 1, "white reached exactly once")
	lr.begin_fade()  # 백색 뒤 재호출도 새 Tween 을 만들지 않는다
	await tree.process_frame
	expect(started[0] == 1, "no restart after white")
	lr.end_fade()
	await tree.create_timer(LastRequestMode.FADE_OUT_SEC + 0.6).timeout
	expect(not lr.is_input_locked() or lr.is_completed(), "input unlocked after fade clear (non-completed)")
	var left := 0
	for c in lr.get_children():
		if c is CanvasLayer:
			left += 1
	expect(left == 0, "fade layer removed after clear")
	lr.exit()
	lr.queue_free()
	await tree.process_frame


func test_retry_clears_white_screen() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var lr := LastRequestMode.new()
	tree.root.add_child(lr)
	lr.enter(Rect2(580, 470, 120, 120), Vector2(40, 40))
	lr.check_feet(Vector2(640, 530))
	lr.begin_fade()
	await tree.process_frame
	lr.retry()
	var layers := 0
	for c in lr.get_children():
		if c is CanvasLayer:
			layers += 1
	expect(layers == 0, "retry removes white layer immediately")
	expect(not lr.is_input_locked(), "retry unlocks input")
	lr.exit()
	lr.queue_free()
	await tree.process_frame
