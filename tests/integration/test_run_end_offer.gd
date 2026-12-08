# 던전 끝 증강 제안: B 키로는 상점이 열리지 않는다. 제안은 고르거나 넘기면 닫히고 다시 볼 수 없다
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
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_b_no_longer_opens_a_shop() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	await _key(KEY_B)
	expect(not growth._open and not tree.paused, "B does not open any augment panel")
	room.free()
	tree.paused = false


func test_skip_closes_the_offer_and_discards_it() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	EconomyManager.run_sp = 50
	var calls := [0]
	growth.open_run_end(func() -> void: calls[0] += 1)
	expect(growth._open and tree.paused and not EconomyManager.offers.is_empty(), "run end opens the offer and pauses")
	growth._finish()
	expect(calls[0] == 1, "skipping calls the run-end callback once")
	expect(not growth._open and EconomyManager.offers.is_empty(), "skipping discards the offers")
	expect(EconomyManager.run_sp == 50, "skipping spends no SP")
	room.free()
	tree.paused = false


func test_buying_closes_the_offer_and_calls_back() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	EconomyManager.run_sp = 50
	var calls := [0]
	growth.open_run_end(func() -> void: calls[0] += 1)
	growth._buy(0)
	expect(calls[0] == 1 and not growth._open, "buying closes the offer and calls back once")
	expect(EconomyManager.offers.is_empty(), "the other offers are gone after buying")
	expect(EconomyManager.bought_count() == 1, "one augment was bought")
	room.free()
	tree.paused = false


func _esc_event() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	return ev


func test_esc_asks_once_more_before_skipping() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	EconomyManager.run_sp = 50
	var calls := [0]
	growth.open_run_end(func() -> void: calls[0] += 1)
	growth._input(_esc_event())
	expect(growth._open and calls[0] == 0, "the first Esc only asks to confirm the skip")
	growth._input(_esc_event())
	expect(not growth._open and calls[0] == 1, "the second Esc skips the offer")
	room.free()
	tree.paused = false


func test_skip_esc_does_not_reopen_the_pause_menu() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	EconomyManager.run_sp = 50
	growth.open_run_end(func() -> void: pass)
	growth._input(_esc_event())
	growth._input(_esc_event())
	expect(GrowthUi.closed_by_esc_frame == Engine.get_process_frames(), "the skip marks this frame so the pause menu ignores the same Esc")
	room.free()
	tree.paused = false


func test_tutorial_offer_is_always_affordable_and_selects_buyable_card() -> void:
	# 튜토리얼 증강 연습: 제안된 카드 (에픽 44 SP 포함) 는 모두 살 수 있고, 처음 골라진 카드는 살 수 있는 카드다
	for n in 8:
		EconomyManager.reset_run()
		var room = _room()
		await tree.process_frame
		var growth = room.get_node("GrowthUi")
		room._grant_sp(20)
		room._tut_open_offer()
		var top := 0
		for o in EconomyManager.offers:
			top = maxi(top, EconomyManager.price_of(o))
		expect(EconomyManager.run_sp >= top, "tutorial SP %d covers the priciest card %d" % [EconomyManager.run_sp, top])
		var sel: Dictionary = EconomyManager.offers[growth._sel]
		expect(EconomyManager.run_sp >= EconomyManager.price_of(sel), "selected card is affordable")
		growth.close()
		tree.root.remove_child(room)
		room.free()
	EconomyManager.reset_run()


func test_run_end_offer_starts_on_first_affordable_card() -> void:
	EconomyManager.reset_run()
	var room = _room()
	await tree.process_frame
	var growth = room.get_node("GrowthUi")
	EconomyManager.offers = [{"id": "bag", "rarity": "epic"}, {"id": "fail_limit", "rarity": "rare"}, {"id": "floor", "rarity": "normal"}]
	var prices: Array = EconomyManager.offers.map(func(o): return EconomyManager.price_of(o))
	EconomyManager.run_sp = 0
	var want := -1
	for i in prices.size():
		if prices[i] <= 0 and want < 0:
			want = i
	expect(growth.first_affordable() == maxi(0, want), "first affordable index %d (prices %s)" % [growth.first_affordable(), prices])
	tree.root.remove_child(room)
	room.free()
	EconomyManager.reset_run()
