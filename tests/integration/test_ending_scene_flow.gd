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
