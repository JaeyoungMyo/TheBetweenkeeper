# EPILOGUE-01-P03: 에필로그 씬 (재생 요청 source epilogue) 의 표시 · 시간 제한 없음 · 입력 보호 (END 씬 전환은 하지 않는다)
extends TestBase


func _key() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.pressed = true
	return ev


func test_epilogue_stays_until_new_input_and_ignores_input_guard() -> void:
	EndingPlayback.request = {"id": "EPI", "source": "epilogue", "special": false, "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(scene)
	expect(scene._epi_active and scene._epi != null, "epilogue starts directly from the codex replay")
	expect(scene._cuts.is_empty(), "epilogue replay plays no playback cuts")
	# 입력 보호 (EPI_GUARD_MSEC) 안의 키 입력은 무시한다
	scene._unhandled_input(_key())
	expect(scene._epi_active, "key inside the entry guard does not end the epilogue")
	await tree.create_timer(1.0).timeout
	expect(scene._epi_active, "no timer ends the epilogue (display time unlimited)")
	scene.queue_free()
	EndingPlayback.request = {}
