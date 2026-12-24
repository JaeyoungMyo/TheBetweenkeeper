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


## ---- COVERAGE-IMPROVE-07: 선반 · 칸 증강 적용 (옛 저장의 기존 증강 경로) 과 후보 없는 제안 ----

func _game_room():
	var room = load("res://scenes/game/game.tscn").instantiate()
	tree.root.add_child(room)
	DungeonManager.set_process(false)
	return room


func _offer_ids() -> Array:
	var ids: Array = EconomyManager.offers.map(func(o): return str(o["id"]))
	ids.sort()
	return ids


## 선반 · 칸 증강만 후보로 남긴다 (나머지는 이미 최대로 보유)
func _only_shelf_augments() -> void:
	EconomyManager.augments = {}
	for a: Dictionary in EconomyManager.augment_table:
		if not (a["id"] in ["shelf_add", "slot_add"]):
			EconomyManager.augments[a["id"]] = int(a["max"])


func _buy_offered(growth, id: String) -> void:
	for i in EconomyManager.offers.size():
		if EconomyManager.offers[i]["id"] == id:
			growth._buy(i)
			return
	expect(false, "precondition: %s offered in %s" % [id, str(_offer_ids())])


func _skip_offer(growth) -> void:
	growth._request_skip()
	growth._request_skip()


func test_cov07_shelf_and_slot_augments_apply_to_the_room_and_stop_at_the_maximum() -> void:
	var saved_path := MetaService.path
	var saved_codex: Array = MetaService.codex_augments.duplicate()
	MetaService.path = "user://meta_cov07.cfg"
	var room = _game_room()
	var growth = room.growth
	EconomyManager.v22_mode = false  # V2.2 표시가 없는 옛 저장을 이어한 판
	_only_shelf_augments()
	EconomyManager.run_sp = 200
	var calls := [0]
	var done := func() -> void: calls[0] += 1
	var shelves: int = room.shelves.size()
	growth.open_run_end(done)
	expect(_offer_ids() == ["shelf_add", "slot_add"], "both offered below the maximum: %s" % str(_offer_ids()))
	_buy_offered(growth, "shelf_add")
	expect(room.shelves.size() == shelves + 1 and EconomyManager.aug_count("shelf_add") == 1, "the bought shelf is in the room")
	expect(calls[0] == 1 and not growth._open and not tree.paused, "selection ends and the game resumes")
	var slots: int = room.shelves[0].state.slot_count
	growth.open_run_end(done)
	expect(_offer_ids() == ["slot_add"], "a taken augment is not offered again: %s" % str(_offer_ids()))
	_buy_offered(growth, "slot_add")
	expect(room.shelves[0].state.slot_count == slots + 1 and calls[0] == 2, "the bought slot is on the first shelf")
	growth.open_run_end(done)
	expect(calls[0] == 3 and not growth._open and not tree.paused, "nothing left to offer: continues at once")
	expect(not EconomyManager.choose_augment("shelf_add", ItemManager, room) and room.shelves.size() == shelves + 1, "no second shelf from the same augment")

	# 최대 확장
	_only_shelf_augments()
	while room.grant_shelf():
		pass
	expect(room.shelves.size() == 6, "precondition: six shelves")
	growth.open_run_end(done)
	expect(_offer_ids() == ["slot_add"], "no shelf offer at six shelves: %s" % str(_offer_ids()))
	_skip_offer(growth)
	while room.add_slot_next():
		pass
	var sp := EconomyManager.run_sp
	expect(not EconomyManager.choose_augment("shelf_add", ItemManager, room), "shelf purchase refused at six")
	expect(not EconomyManager.choose_augment("slot_add", ItemManager, room), "slot purchase refused when every shelf is full size")
	expect(EconomyManager.aug_count("shelf_add") == 0 and EconomyManager.aug_count("slot_add") == 0 and EconomyManager.run_sp == sp, "no count, no SP spent")
	expect(room.shelves.all(func(s): return s.state.slot_count == 6), "slot count stays at six")
	room.free()
	tree.paused = false
	DungeonManager.set_process(true)
	DungeonManager.reset_run()
	EconomyManager.reset_run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meta_cov07.cfg"))
	MetaService.path = saved_path
	MetaService.codex_augments = saved_codex


func test_cov07_offer_with_no_candidates_lets_the_rest_continue() -> void:
	var room = _game_room()
	var ui: DungeonUi = room.find_child("DungeonUi", true, false)
	ui.set_process(false)
	for card: Dictionary in AugmentV22Round.cards():
		EconomyManager.augments[card["id"]] = 1
	DungeonManager.start_dungeon(1)
	DungeonManager.flow.begin_sleep()
	EconomyManager.v22_mark_pending(1)
	expect(EconomyManager.v22.is_active(), "precondition: a selection is pending")
	ui._on_dungeon_completed(1)
	expect(not room.growth._open and not GrowthUi.any_open and not tree.paused, "no empty selection screen, not paused")
	expect(EconomyManager.v22.stage == "done" and EconomyManager.offers.is_empty(), "the round is closed")
	var left: float = DungeonManager.flow.sleep_left
	DungeonManager._process(1.0)
	expect(DungeonManager.flow.sleep_left < left, "rest time runs again")
	ui._on_dungeon_completed(1)
	expect(not room.growth._open and not tree.paused, "the closed round is not offered again")
	room.free()
	DungeonManager.set_process(true)
	DungeonManager.reset_run()
	EconomyManager.reset_run()
