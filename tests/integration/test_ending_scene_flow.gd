# 멀티 엔딩 4단계: 엔딩 재생 씬의 수동 진행 · 뒤늦은 신호 무시 (END-TEST-37). 씬 전환은 하지 않는다 (완료 경로는 호출하지 않음)
extends TestBase


func test_manual_next_steps_once_and_stale_signal_is_ignored() -> void:
	EndingPlayback.request = {"id": "G00", "source": "gameover", "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(scene)
	expect(scene._cuts.size() == 4 and scene._index == 0, "G00 first play starts at cut 1 of 4")
	scene._advance()
	expect(scene._index == 1, "manual next moves one cut")
	scene._on_cut_done(0)  # 이미 넘어간 컷의 뒤늦은 완료 신호
	expect(scene._index == 1 and not scene._finished, "stale completion ignored")
	scene._advance()
	expect(scene._index == 2, "second manual next")
	expect(EndingPlayback.take_request().is_empty(), "request consumed when the scene starts")
	scene.queue_free()


## ---- COVERAGE-IMPROVE-16: 입력이 없어도 컷이 차례로 넘어가 끝난다 (실제 연출 타이머) ----

func test_cov16_cuts_advance_by_themselves_and_return_to_the_menu() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var previous := tree.current_scene
	EndingPlayback.request = {"id": "G00", "source": "gameover", "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	tree.root.add_child(scene)
	tree.current_scene = scene
	var total: int = scene._cuts.size()
	var seen: Array = [scene._index]
	var speed := Engine.time_scale
	Engine.time_scale = 40.0
	var deadline := Time.get_ticks_msec() + 30000
	while is_instance_valid(scene) and Time.get_ticks_msec() < deadline:
		if seen.back() != scene._index:
			seen.append(scene._index)
		await tree.process_frame
	Engine.time_scale = speed
	expect(total == 4 and seen == [0, 1, 2, 3], "every cut is shown once, in order: %s" % str(seen))
	for i in 3:
		await tree.process_frame
	expect(tree.current_scene != null and tree.current_scene.scene_file_path == "res://scenes/main_menu.tscn", "it ends on the main menu")
	if tree.current_scene != null:
		tree.current_scene.free()
	load("res://scripts/ui/main_menu.gd").guard_next_entry = false
	tree.current_scene = previous
