# 증강 상점은 전투 중에도 B 로 열 수 있다 (닫으면 게임이 다시 움직인다)
extends TestBase

var tree: SceneTree


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await tree.process_frame
		await tree.process_frame


func test_shop_opens_during_battle() -> void:
	SaveService.delete_save()
	EconomyManager.reset_run()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui._running = false
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	var growth = room.get_node("GrowthUi")
	await _key(KEY_B)
	expect(growth._open and tree.paused, "B opens the shop during battle and pauses it")
	await _key(KEY_B)
	expect(not growth._open and not tree.paused, "B closes the shop and the game moves again")
	room.free()
	DungeonManager.flow.state = DungeonFlow.State.READY
	tree.paused = false
