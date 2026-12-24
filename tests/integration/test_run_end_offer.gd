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


## ---- COVERAGE-IMPROVE-11: 증강 선택창 (실제 입력 이벤트) ----

const AXE_COV11 := preload("res://data/items/battle_hammer.tres")
const COV11_DIR := "user://cov11/"
var _cov11 := {}


func _send_key(keycode: Key, pressed: bool, echo := false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = pressed
	ev.echo = echo
	Input.parse_input_event(ev)


func _send_button(button: MouseButton, at: Vector2, pressed: bool, double := false) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.position = at
	ev.global_position = at
	ev.pressed = pressed
	ev.double_click = double
	Input.parse_input_event(ev)


func _send_move(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	Input.parse_input_event(ev)


func _mouse_click(button: MouseButton, at: Vector2) -> void:
	_send_move(at)
	_send_button(button, at, true)
	_send_button(button, at, false)
	await _wait_frames(2)


func _wait_frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func _v22_room() -> StorageRoom:
	_cov11 = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"levels": MetaService.levels, "codex": MetaService.codex_augments.duplicate(), "size": tree.root.size}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(COV11_DIR))
	SaveService.path = COV11_DIR + "save.dat"
	SaveService.settle_path = COV11_DIR + "settlement.cfg"
	MetaService.path = COV11_DIR + "meta.cfg"
	MetaService.levels = {}
	tree.root.size = Vector2i(1280, 720)
	DungeonManager.reset_run()
	var room: StorageRoom = _game_room()
	room.find_child("DungeonUi", true, false).set_process(false)
	for view in room.views.values():
		view.free()
	room.views.clear()
	var blocked := ItemManager.floor_blocked.duplicate()
	ItemManager.reset_run()
	ItemManager.floor_blocked = blocked
	EconomyManager.reset_run(true)
	await _wait_frames(2)
	return room


## no 번째 던전 끝의 선택 화면을 연다
func _open_offer(room: StorageRoom, no: int, done: Callable) -> void:
	DungeonManager.start_dungeon(no)
	DungeonManager.flow.begin_sleep()
	EconomyManager.v22_mark_pending(no)
	room.growth.open_run_end(done)
	await _wait_frames(3)
	expect(room.growth._open and tree.paused and room.growth._cards.size() == 3, "precondition: offer %d is open" % no)


func _close_v22_room(room: StorageRoom) -> void:
	room.free()
	tree.paused = false
	GrowthUi.any_open = false
	DungeonManager.set_process(true)
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	for f in ["save.dat", "save.dat.bak", "save.dat.old", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(COV11_DIR + f))
	SaveService.path = _cov11["save"]
	SaveService.settle_path = _cov11["settle"]
	MetaService.path = _cov11["meta"]
	MetaService.levels = _cov11["levels"]
	MetaService.codex_augments = _cov11["codex"]
	tree.root.size = _cov11["size"]


func _screen_of(control: Control) -> Vector2:
	return tree.root.get_final_transform() * control.get_global_rect().get_center()


func test_cov11_repeated_confirm_input_picks_exactly_one_augment() -> void:
	var room := await _v22_room()
	var growth := room.growth
	var calls := [0]
	var done := func() -> void: calls[0] += 1
	await _open_offer(room, 1, done)
	var first: String = EconomyManager.v22.offer_ids[0]
	_send_key(KEY_ENTER, true)
	await _wait_frames(2)
	for i in 3:
		_send_key(KEY_ENTER, true, true)
		await _wait_frames(2)
	_send_key(KEY_ENTER, false)
	await _wait_frames(2)
	expect(not growth._open and not tree.paused, "held Enter closes the offer")
	expect(EconomyManager.augments == {first: 1} and calls[0] == 1, "one augment, one callback: %s / %d" % [str(EconomyManager.augments), calls[0]])
	expect(DungeonManager.flow.state == DungeonFlow.State.SLEEP, "the held key does not also wake the hero")

	await _open_offer(room, 2, done)
	var third: String = EconomyManager.v22.offer_ids[2]
	var at := _screen_of(growth._cards[2])
	_send_move(at)
	_send_button(MOUSE_BUTTON_LEFT, at, true)
	_send_button(MOUSE_BUTTON_LEFT, at, false)
	_send_button(MOUSE_BUTTON_LEFT, at, true, true)
	_send_button(MOUSE_BUTTON_LEFT, at, false)
	_send_key(KEY_ENTER, true)
	_send_key(KEY_ENTER, false)
	Input.flush_buffered_events()  # 같은 프레임에 몰린 입력
	await _wait_frames(3)
	expect(not growth._open and calls[0] == 2, "a click burst closes once")
	expect(EconomyManager.augments == {first: 1, third: 1}, "the clicked card, once: %s" % str(EconomyManager.augments))
	_close_v22_room(room)


func test_cov11_game_input_is_blocked_while_the_offer_is_open() -> void:
	var room := await _v22_room()
	var shelf: StorageFacility = room.shelves[0]
	room.player.position = Vector2(shelf.bounds().get_center().x, shelf.bounds().end.y + 20)
	var item: ItemInstance = room.add_item(AXE_COV11, room.player.position + Vector2(0, 20))
	await _wait_frames(2)
	await _open_offer(room, 1, Callable())
	var pause = room.get_node("PauseMenu")
	var at: Vector2 = room.player.position
	_send_key(KEY_D, true)
	for i in 6:
		await tree.physics_frame
	for key in [KEY_E, KEY_SHIFT, KEY_1]:  # Space · Enter 는 구매 확정 키라 아래에서 따로 본다
		await _key(key)
	_send_key(KEY_D, false)
	expect(item.state == ItemInstance.State.INCOMING and not room.inventory_open(), "keys do not pick up or open the shelf")
	expect(room.player.position == at, "the keeper does not move")
	var floor_at := tree.root.get_final_transform() * room.get_canvas_transform() * room.to_global(room.views[item.instance_id].position)
	var shelf_at := tree.root.get_final_transform() * room.get_canvas_transform() * shelf.bounds().get_center()
	for point in [floor_at, shelf_at, Vector2(20, 20)]:
		if not room.growth._cards.any(func(c: Control) -> bool: return c.get_global_rect().has_point(point)):
			await _mouse_click(MOUSE_BUTTON_LEFT, point)
		await _mouse_click(MOUSE_BUTTON_RIGHT, point)
	expect(item.state == ItemInstance.State.INCOMING and not room.inventory_open(), "clicks do not reach the room")
	expect(room.growth._open and tree.paused and EconomyManager.augments.is_empty() and not pause._overlay.visible, "the offer is still the only thing open")

	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _wait_frames(3)
	expect(not tree.paused and item.state == ItemInstance.State.INCOMING and not room.inventory_open(), "nothing blocked is replayed afterwards")
	await _key(KEY_SPACE)
	expect(item.state == ItemInstance.State.CARRIED, "control: the same Space picks it up after closing")
	_send_key(KEY_D, true)
	for i in 6:
		await tree.physics_frame
	_send_key(KEY_D, false)
	expect(room.player.position.x > at.x, "control: D moves the keeper after closing")
	await _wait_frames(2)
	_close_v22_room(room)


func test_cov11_skip_and_focus_leave_nothing_behind_for_the_next_offer() -> void:
	var room := await _v22_room()
	var growth := room.growth
	var pause = room.get_node("PauseMenu")
	var calls := [0]
	var done := func() -> void: calls[0] += 1
	var focused := func() -> String:
		var owner := tree.root.gui_get_focus_owner()
		return "" if owner == null else str(owner.name)
	EconomyManager.run_sp = 50
	await _open_offer(room, 1, done)
	await _key(KEY_TAB)
	expect(focused.call() == "reroll-button", "Tab focuses reroll, got " + focused.call())
	await _key(KEY_ENTER)
	expect(EconomyManager.v22.rerolls_used == 1 and EconomyManager.augments.is_empty() and growth._open, "Enter on reroll rerolls and does not pick")
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	expect(focused.call() == "skip-button", "Tab reaches skip, got " + focused.call())
	await _key(KEY_ENTER)
	expect(growth._skip_armed and growth._open, "the first Enter on skip only asks")
	await _key(KEY_ENTER)
	expect(not growth._open and not tree.paused and calls[0] == 1 and EconomyManager.augments.is_empty(), "the second Enter skips")
	expect(not pause._overlay.visible, "no pause menu")

	await _open_offer(room, 2, done)
	expect(not growth._skip_armed and growth._normal_hints.visible and not growth._skip_hints.visible and not growth._offer_warning.visible, "no leftover skip confirmation")
	var reroll := growth._offer_canvas.find_child("reroll-button", true, false) as TextureButton
	expect(focused.call() == "" and not reroll.disabled and EconomyManager.v22.rerolls_used == 0, "no leftover focus or reroll count: " + focused.call())
	await _key(KEY_ESCAPE)
	expect(growth._skip_armed and not pause._overlay.visible, "first Esc asks, and does not open the pause menu")
	await _key(KEY_ESCAPE)
	await _wait_frames(3)
	expect(not growth._open and not tree.paused and calls[0] == 2 and not pause._overlay.visible, "second Esc skips, the same Esc does not open the pause menu")

	await _open_offer(room, 3, done)
	await _key(KEY_ESCAPE)
	await _key(KEY_RIGHT)
	expect(not growth._skip_armed and growth._open, "moving the selection cancels the confirmation")
	var chosen: String = EconomyManager.v22.offer_ids[growth._sel]
	await _key(KEY_ENTER)
	expect(EconomyManager.augments == {chosen: 1} and calls[0] == 3, "after cancelling, Enter picks: %s" % str(EconomyManager.augments))
	await _key(KEY_ESCAPE)
	expect(pause._overlay.visible, "control: Esc opens the pause menu once no offer is open")
	pause.toggle()
	_close_v22_room(room)


## ---- COVERAGE-IMPROVE-20: Tab 으로 버튼에 갔다가 방향키로 카드로 돌아온 뒤의 Enter ----

func test_cov20_enter_after_tab_then_arrow_picks_the_card_not_reroll() -> void:
	var room := await _v22_room()
	var growth := room.growth
	var calls := [0]
	EconomyManager.run_sp = 50
	await _open_offer(room, 1, func() -> void: calls[0] += 1)
	var ids: Array = EconomyManager.v22.offer_ids.duplicate()
	await _key(KEY_TAB)
	var owner := tree.root.gui_get_focus_owner()
	expect(owner != null and str(owner.name) == "reroll-button", "precondition: Tab focuses reroll")
	var before: int = growth._sel
	await _key(KEY_RIGHT)
	expect(tree.root.gui_get_focus_owner() == null and growth._sel == posmod(before + 1, ids.size()), "the arrow returns to the cards")
	var chosen: String = ids[growth._sel]
	await _key(KEY_ENTER)
	expect(EconomyManager.v22.rerolls_used == 0, "no reroll happened")
	expect(EconomyManager.augments.keys() == [chosen] and not growth._open and calls[0] == 1, "the highlighted card is taken: %s" % str(EconomyManager.augments))
	_close_v22_room(room)

## ---- IMPROVE-25: 리롤 거절과 리롤 뒤 상태 ----

func _imp25_state(growth: GrowthUi) -> Array:
	return [EconomyManager.v22.offer_ids.duplicate(), EconomyManager.v22.rerolls_used, EconomyManager.free_rerolls,
		EconomyManager.run_sp, growth._sel, growth._cards.map(func(c: Control) -> int: return c.get_instance_id()),
		EconomyManager.augments.duplicate(), growth._open]


func test_imp25_a_reroll_without_sp_is_refused_and_changes_nothing() -> void:
	var room := await _v22_room()
	var growth := room.growth
	EconomyManager.run_sp = 0
	EconomyManager.free_rerolls = 0
	await _open_offer(room, 1, Callable())
	await _key(KEY_RIGHT)
	await _key(KEY_ESCAPE)
	expect(growth._skip_armed and growth._offer_warning.visible, "precondition: the skip is waiting for a second press")
	var before := _imp25_state(growth)
	await _key(KEY_R)
	expect(_imp25_state(growth) == before, "R: offers, counts, SP, selection and cards are as before")
	expect(growth._offer_status.text == "SP 가 모자라요", "the reason is shown: " + growth._offer_status.text)
	expect(not growth._skip_armed and not growth._offer_warning.visible and growth._normal_hints.visible, "the pending skip is dropped")
	var button := growth._offer_canvas.find_child("reroll-button", true, false) as TextureButton
	await _mouse_click(MOUSE_BUTTON_LEFT, _screen_of(button))
	expect(not button.disabled and _imp25_state(growth) == before, "clicking the button is refused the same way")
	expect(tree.root.gui_get_focus_owner() == button, "precondition: the click leaves the focus on reroll")
	await _key(KEY_R)
	expect(tree.root.gui_get_focus_owner() == button and _imp25_state(growth) == before, "a refusal keeps the focus")
	await _key(KEY_LEFT)
	await _key(KEY_ESCAPE)
	expect(growth._open and growth._skip_armed, "one Esc only arms the skip again")
	_close_v22_room(room)


func test_imp25_a_reroll_with_no_other_candidates_costs_nothing() -> void:
	var room := await _v22_room()
	var growth := room.growth
	EconomyManager.run_sp = 30
	EconomyManager.free_rerolls = 1
	await _open_offer(room, 1, Callable())
	for card: Dictionary in AugmentV22Round.cards():
		if not (card["id"] in EconomyManager.v22.offer_ids):
			EconomyManager.augments[card["id"]] = 1  # 남은 후보가 지금 보이는 3장뿐인 상태
	var before := _imp25_state(growth)
	await _key(KEY_R)
	expect(EconomyManager.v22_reroll_error == "no_new_set", "precondition: nothing else to draw (%s)" % EconomyManager.v22_reroll_error)
	expect(_imp25_state(growth) == before, "the free reroll is not used up and the offer stays")
	expect(growth._offer_status.text == "바꿀 수 있는 후보가 없어요", "the reason is shown: " + growth._offer_status.text)
	_close_v22_room(room)


func test_imp25_after_a_reroll_the_highlighted_new_card_is_the_one_taken() -> void:
	var room := await _v22_room()
	var growth := room.growth
	EconomyManager.free_rerolls = 1
	var calls := [0]
	await _open_offer(room, 1, func() -> void: calls[0] += 1)
	var old_ids: Array = EconomyManager.v22.offer_ids.duplicate()
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	await _key(KEY_R)
	var ids: Array = EconomyManager.v22.offer_ids.duplicate()
	expect(EconomyManager.v22.rerolls_used == 1 and ids != old_ids and growth._cards.size() == ids.size(), "precondition: new offers are shown")
	expect(growth._offer_status.text == "후보를 다시 뽑았어요" and growth._sel >= 0 and growth._sel < ids.size(), "the selection stays on a shown card")
	var from: int = growth._sel
	await _key(KEY_LEFT)
	expect(growth._sel == posmod(from - 1, ids.size()), "the left arrow moves over the new cards")
	var chosen: String = ids[growth._sel]
	await _key(KEY_ENTER)
	expect(EconomyManager.augments.keys() == [chosen] and not growth._open and calls[0] == 1, "that card is taken once: %s" % str(EconomyManager.augments))
	_close_v22_room(room)
