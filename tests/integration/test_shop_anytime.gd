# 증강 상점: 던전을 마치고 수면에 들어갈 때만 1번 고를 수 있다
# (전투 중에는 B 로 열리지 않고, 수면이 시작되면 저절로 열리며, 한 장 사면 다음 수면까지 닫힌다)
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


func _room():
	SaveService.delete_save()
	EconomyManager.reset_run()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	await tree.process_frame
	room.find_child("DungeonUi", true, false)._running = false
	return room


func _cleanup(room) -> void:
	room.free()
	EconomyManager.close_augment_pick()
	DungeonManager.flow.state = DungeonFlow.State.READY
	tree.paused = false


func test_shop_closed_during_battle() -> void:
	var room = await _room()
	EconomyManager.close_augment_pick()
	DungeonManager.flow.state = DungeonFlow.State.IN_BATTLE
	var growth = room.get_node("GrowthUi")
	await _key(KEY_B)
	expect(not growth._open and not tree.paused, "B does not open the shop during battle (no augment pick)")
	_cleanup(room)


func test_sleep_opens_shop_once_and_one_buy_ends_it() -> void:
	var room = await _room()
	var growth = room.get_node("GrowthUi")
	EconomyManager.set_run_sp(100)
	DungeonManager.flow.begin_sleep()
	EconomyManager.open_augment_pick()
	await tree.process_frame
	await tree.process_frame
	expect(growth._open and tree.paused, "entering sleep opens the shop by itself")
	await _key(KEY_B)
	expect(not growth._open and not tree.paused, "B closes the shop and the game moves again")
	await _key(KEY_B)
	expect(growth._open, "B reopens it while the pick is unused")
	await _key(KEY_ENTER)
	expect(EconomyManager.bought_count() == 1 and not growth._open, "buying one augment closes the shop")
	expect(not EconomyManager.can_pick_augment(), "the pick is used up")
	await _key(KEY_B)
	expect(not growth._open, "B cannot open the shop again until the next sleep")
	_cleanup(room)


func test_unused_pick_ends_when_next_dungeon_starts() -> void:
	EconomyManager.reset_run()
	EconomyManager.open_augment_pick()
	expect(EconomyManager.can_pick_augment(), "pick granted at sleep")
	DungeonManager.start_dungeon(2)
	expect(not EconomyManager.can_pick_augment(), "an unused pick is gone once the next dungeon starts")
	var m = load("res://autoload/item_manager.gd").new()
	EconomyManager.set_run_sp(100)
	expect(not EconomyManager.buy_pick(0, m), "buy_pick refuses without a pick")
	m.free()
	DungeonManager.flow.state = DungeonFlow.State.READY
