# UI-AUGMENT-HUD-01-STEP02: 현재 런 보유 증강 HUD (Q01~Q10). 실제 StorageRoom 인스턴스와 실제 입력 이벤트를 쓴다.
extends TestBase

const HELPERS := preload("res://tests/support/storage_test_helpers.gd")
const NINE := ["M01", "M04", "C02", "M06", "C05", "O04", "D04", "A07", "A05"]
const HERB := "res://data/items/herb.tres"

var tree: SceneTree
var room
var _snap: Dictionary
var _size: Vector2i


func _setup(ids: Array = []) -> void:
	_snap = HELPERS.snapshot_globals()
	_size = tree.root.size
	tree.root.size = Vector2i(1280, 720)
	EconomyManager.reset_run(true)
	room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	for id in ids:
		_grant(id)
	room.augment_hud.update()
	await tree.process_frame
	await tree.process_frame


func _teardown() -> void:
	MagicService.clear()
	tree.paused = false
	GrowthUi.any_open = false
	tree.root.size = _size
	tree.root.remove_child(room)
	room.free()
	HELPERS.restore_globals(_snap)


func _grant(id: String) -> void:
	EconomyManager.choose_augment(id, ItemManager, null, false)


func _hud() -> AugmentHud:
	return room.augment_hud


func _center(id: String) -> Vector2:
	return _hud().icon_of(id).get_global_rect().get_center()


func _send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _move_to(at: Vector2, mask := 0, relative := Vector2.ZERO) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	ev.button_mask = mask
	ev.relative = relative
	_send(ev)


func _button(button: MouseButton, at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.position = at
	ev.global_position = at
	ev.pressed = pressed
	_send(ev)


func _click(button: MouseButton, at: Vector2) -> void:
	_move_to(at)
	_button(button, at, true)
	_button(button, at, false)


## 증강 HUD 의 낙하 금지 영역 (창고 목록과 ItemManager 목록에 모두 있어야 한다). 없으면 빈 배열
func _guards() -> Array:
	var r: Rect2 = room._augment_guard
	if not r.has_area():
		return []
	return [r] if room.extra_blocked.count(r) == 1 and ItemManager.floor_blocked.count(r) == 1 else ["mismatch"]


## Q01: 0개 · 1개 · 다수 · 9개의 표시, 좌표 · 크기 · 간격 · 정렬
func test_q01_counts_layout_and_order() -> void:
	await _setup()
	var hud := _hud()
	expect(not hud.visible and hud.shown_ids().is_empty(), "0 augments: hidden")
	expect(_guards().is_empty(), "0 augments: no drop guard")
	_grant("M01")
	hud.update()
	expect(hud.visible and hud.shown_ids() == ["M01"], "1 augment shown")
	expect(hud.get_global_rect() == Rect2(40, 464, 40, 40), "1 augment rect (got %s)" % hud.get_global_rect())
	for id in NINE.slice(1):
		_grant(id)
	hud.update()
	expect(hud.shown_ids().size() == 9, "9 augments shown (got %s)" % str(hud.shown_ids()))
	expect(hud.get_global_rect() == Rect2(40, 464, 392, 40), "9 augments width 392 (got %s)" % hud.get_global_rect())
	var rank := {"epic": 0, "rare": 1, "normal": 2}
	var prev := ""
	for i in hud.shown_ids().size():
		var id: String = hud.shown_ids()[i]
		var icon := hud.icon_of(id)
		expect(icon.get_global_rect() == Rect2(40 + i * 44, 464, 40, 40), "icon %d rect (got %s)" % [i, icon.get_global_rect()])
		var key := "%d_%s" % [rank[str(AugmentV22Round.card_by_id(id)["rarity"])], id]
		expect(key > prev, "order epic > rare > normal then id (%s after %s)" % [key, prev])
		prev = key
	expect(EconomyManager.augments.keys() == NINE, "run data order untouched")
	_teardown()


## Q02: 새 증강은 선택창이 닫힌 뒤 1회만 강조. 같은 목록은 다시 만들지 않는다
func test_q02_highlight_once_after_offer_closes() -> void:
	await _setup(["M01"])
	var hud := _hud()
	expect(not hud.is_highlighting("M01") and hud.pending_highlight().is_empty(), "augments already held at first update are not highlighted")
	DungeonManager.flow.dungeon_no = 2
	EconomyManager.v22_mark_pending(2)
	room.growth.open_run_end(Callable())
	expect(GrowthUi.any_open and tree.paused, "offer screen open")
	var picked := str(EconomyManager.offers[0]["id"])
	EconomyManager.buy_offer(0, ItemManager, room)
	hud.update()
	expect(hud.pending_highlight() == [picked] and not hud.is_highlighting(picked), "waits while the offer screen is open")
	room.growth.close()
	hud.update()
	expect(hud.is_highlighting(picked) and not hud.is_highlighting("M01"), "only the new icon is highlighted")
	expect(hud.shown_ids().count(picked) == 1, "new augment listed once")
	await tree.create_timer(AugmentHud.HIGHLIGHT_SEC + 0.3).timeout
	expect(not hud.is_highlighting(picked), "highlight ends after about 1s")
	expect(hud.icon_of(picked).scale == Vector2.ONE, "icon back to normal size")
	var same := hud.icon_of(picked)
	room.open_inventory()
	hud.update()
	room.close_inventory()
	hud.update()
	expect(hud.icon_of(picked) == same, "unchanged list is not rebuilt")
	expect(not hud.is_highlighting(picked) and hud.pending_highlight().is_empty(), "opening and closing windows does not replay the highlight")
	expect(hud.shown_ids().size() == 2, "two augments (got %s)" % str(hud.shown_ids()))
	_teardown()


## Q03: 새 런에는 이전 증강 · 낙하 금지 영역이 남지 않는다
func test_q03_new_run_clears() -> void:
	await _setup(NINE)
	expect(_guards().size() == 1, "one guard while shown")
	EconomyManager.reset_run(true)
	_hud().update()
	expect(not _hud().visible and _hud().shown_ids().is_empty(), "hidden after reset")
	expect(_guards().is_empty(), "guard removed after reset")
	_grant("C02")
	_hud().update()
	expect(_hud().shown_ids() == ["C02"], "only the new run's augment")
	_teardown()


## Q04 · Q05: 오버로 툴팁 표시 · 벗어나면 닫힘, 42종의 이름 · 등급 · 설명 · 아이콘 일치
func test_q04_q05_tooltip_matches_card() -> void:
	await _setup(NINE)
	var hud := _hud()
	_move_to(_center("M04"))
	await tree.process_frame
	expect(hud.hovered() == "M04" and hud.tip().visible, "hover opens the tooltip")
	var r := hud.tip().get_global_rect()
	expect(r.end.y <= 464.0 and r.position.x >= 0.0 and r.end.x <= 1280.0 and r.position.y >= 0.0, "tooltip above the icons and on screen (got %s)" % r)
	_move_to(Vector2(700, 300))
	await tree.process_frame
	expect(hud.hovered() == "" and not hud.tip().visible, "leaving closes the tooltip")
	var bad: Array = []
	for card: Dictionary in AugmentV22Round.cards():
		var id := str(card["id"])
		EconomyManager.augments = {id: 1}
		hud.update()
		hud.open_tip(id)
		var texts: Array = [hud._tip_name.text, hud._tip_grade.text, hud._tip_desc.text]
		var want: Array = [str(card["name"]), str(CodexPanel.RARITY[card["rarity"]][0]), str(card["desc"])]
		var art := hud.icon_of(id).get_node_or_null("Art") as TextureRect
		if texts != want or art == null or not art.texture.resource_path.ends_with("/%s.png" % id.to_lower()):
			bad.append(id)
	expect(bad.is_empty() and AugmentV22Round.cards().size() == 42, "all 42 cards match (bad: %s)" % str(bad))
	_teardown()


## Q06: 보자기 · 선반 · 전달 창 (3줄 보자기) · 액티브 스킬과 함께 표시되고 겹치지 않는다
func test_q06_stays_with_windows_and_skill_bar() -> void:
	await _setup(NINE)
	var hud := _hud()
	for id in ["dash", "find_same", "auto_pick", "auto_sort", "time_stop"]:
		MetaService.levels[id] = 1
	room.skill_bar.refresh()
	ItemManager.bag_size = CarryRules.MAX_BAG
	for mode in [InventoryMode.Mode.BAG, InventoryMode.Mode.SHELF, InventoryMode.Mode.ZONE]:
		room.open_inventory()
		room.inventory.set_mode(mode, false)
		room.inventory.refresh([], ItemManager.capacity())
		hud.update()
		expect(hud.visible, "visible with window mode %s (15 slots, bag %s)" % [mode, room.inventory.bag_rect()])
		expect(not room.inventory.bag_rect().intersects(hud.get_global_rect()), "no overlap at normal height")
		room.close_inventory()
	for id in ["dash", "find_same", "auto_pick", "auto_sort", "time_stop"]:
		expect(not room.skill_bar.slot_of(id).get_global_rect().intersects(hud.get_global_rect()), "no overlap with skill %s" % id)
		MetaService.levels.erase(id)
	expect(not Rect2(1048, 58, 184, 400).intersects(hud.get_global_rect()), "request panel column is clear")
	_teardown()


## Q07: 상세를 보는 동안 게임 시간 · 요청 타이머가 흐르고, 키 입력 · 포커스에 영향이 없다
func test_q07_time_and_keys_keep_going() -> void:
	await _setup(NINE)
	var hud := _hud()
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})
	var before: float = DungeonManager.quests.quest.remaining
	_move_to(_center("M04"))
	await tree.create_timer(0.3).timeout
	expect(hud.tip().visible and not tree.paused, "tooltip does not pause")
	expect(DungeonManager.quests.quest.remaining < before, "request timer keeps running")
	_click(MOUSE_BUTTON_LEFT, _center("M04"))
	expect(tree.root.gui_get_focus_owner() == null, "HUD takes no keyboard focus")
	await tree.process_frame  # 타이머 뒤가 아니라 프레임 시작에서 눌러야 이번 프레임의 just_pressed 로 읽힌다
	Input.action_press("open_shelf")
	await tree.process_frame
	await tree.process_frame
	Input.action_release("open_shelf")
	await tree.process_frame
	expect(room.inventory_open(), "keys still work while hovering")
	_teardown()


## Q08: 보자기 18칸 (15 + 가벼운 짐 3) 이 HUD 와 겹치면 HUD · 툴팁 · 금지 영역이 사라지고, 닫으면 바로 돌아온다
func test_q08_hidden_under_tall_bag_and_restored() -> void:
	await _setup(NINE)
	var hud := _hud()
	hud.open_tip("M04")
	ItemManager.bag_size = CarryRules.MAX_BAG
	MagicService._apply_timed(ScrollEffects.find("bag_light"))
	expect(ItemManager.capacity() == 18, "capacity 18 (got %d)" % ItemManager.capacity())
	hud.update()
	expect(hud.visible, "capacity alone does not hide (bag closed)")
	room.open_inventory()
	hud.update()
	expect(room.inventory.bag_rect().intersects(Rect2(40, 464, 392, 40)), "tall bag overlaps (got %s)" % room.inventory.bag_rect())
	expect(not hud.visible and hud.hovered() == "" and _guards().is_empty(), "HUD, tooltip and guard gone while overlapped")
	room.close_inventory()
	hud.update()
	expect(hud.visible and _guards().size() == 1, "restored after closing")
	room.open_inventory()
	hud.update()
	MagicService.clear()
	room._refresh()
	hud.update()
	expect(hud.visible, "restored when the bag shrinks back while still open (got %s)" % room.inventory.bag_rect())
	_teardown()


## Q09: 보이는 동안 좌클릭은 뒤로 넘기지 않고 우클릭은 보자기를 연다. 숨으면 아무것도 막지 않는다
func test_q09_clicks_and_no_leftover_block() -> void:
	await _setup(["M01", "M04"])
	var hud := _hud()
	var at := _center("M01")
	var gap := Vector2(82, 484)
	var item: ItemInstance = room.add_item(load(HERB), Vector2.ZERO)
	item.world_position = WorldView.to_world(at, WorldView.zoom())
	room.views[item.instance_id].position = item.world_position
	room.player.position = item.world_position
	for p in [at, gap]:
		_click(MOUSE_BUTTON_LEFT, p)
		expect(item.state == ItemInstance.State.INCOMING, "left click on the HUD does not pick the item behind (at %s)" % p)
	_click(MOUSE_BUTTON_RIGHT, at)
	expect(room.inventory_open(), "right click on the HUD still opens the bag")
	_click(MOUSE_BUTTON_RIGHT, at)
	expect(not room.inventory_open(), "and closes it")
	EconomyManager.augments = {}
	hud.update()
	await tree.process_frame
	_click(MOUSE_BUTTON_LEFT, at)
	expect(item.state == ItemInstance.State.CARRIED, "hidden HUD blocks nothing (state %d)" % item.state)
	_teardown()


## Q09: 보자기에서 끌어 HUD 위에 놓으면 바닥에 내려놓이고, 아이템은 HUD 밑에 깔리지 않는다
func test_q09_drag_onto_hud_drops_outside_guard() -> void:
	await _setup(NINE)
	var item: ItemInstance = ItemManager.create_item(load(HERB), 1)
	room.player.position = WorldView.to_world(Vector2(300, 420), WorldView.zoom())
	ItemManager.try_pick_up(item, room.player.feet_position())
	room.open_inventory()
	await tree.process_frame
	await tree.process_frame
	var from: Vector2 = room.inventory.bag_slot(0).get_global_rect().get_center()
	var to := _center("M04")
	_move_to(from)
	_button(MOUSE_BUTTON_LEFT, from, true)
	_move_to(from + Vector2(20, 20), MOUSE_BUTTON_MASK_LEFT, Vector2(20, 20))
	await tree.process_frame
	await tree.process_frame
	_move_to(to, MOUSE_BUTTON_MASK_LEFT, to - from)
	_button(MOUSE_BUTTON_LEFT, to, false)
	await tree.process_frame
	expect(item.state == ItemInstance.State.INCOMING, "dropped to the floor through the HUD (state %d)" % item.state)
	var guards := _guards()
	expect(guards.size() == 1 and not guards[0].has_point(item.world_position), "item moved off the HUD area")
	_teardown()


## Q09 · DEC-03: 증강 선택 · 일시정지 중에는 툴팁을 닫는다
func test_q09_tooltip_closes_on_offer_and_pause() -> void:
	await _setup(NINE)
	var hud := _hud()
	hud.open_tip("M04")
	tree.paused = true
	hud.update()
	expect(not hud.tip().visible and hud.visible, "pause closes the tooltip, icons stay")
	hud.open_tip("M04")
	expect(not hud.tip().visible, "no tooltip while paused")
	tree.paused = false
	hud.open_tip("M04")
	room.growth.open()
	hud.update()
	expect(not hud.tip().visible, "offer screen closes the tooltip")
	room.growth.close()
	expect((hud.get_parent() as CanvasLayer).layer == 3, "same layer as the skill bar (below offer 4 and pause 7)")
	_teardown()


## Q10: 구형 증강 판 · 마지막 요청에서는 숨긴다. 도감 발견 기록은 목록에 쓰지 않는다
func test_q10_legacy_last_request_and_codex() -> void:
	await _setup(NINE)
	var hud := _hud()
	room.enter_last_request()
	hud.update()
	expect(not hud.visible and _guards().is_empty(), "hidden during the last request")
	expect(not (hud.get_parent() as CanvasLayer).visible, "hidden together with the skill layer")
	room.exit_last_request()
	hud.update()
	expect(hud.visible, "back after the last request")
	EconomyManager.v22_mode = false
	hud.update()
	expect(not hud.visible and hud.shown_ids().is_empty(), "legacy mode: hidden")
	EconomyManager.v22_mode = true
	EconomyManager.augments = {}
	var codex: Array = MetaService.codex_augments.duplicate()
	MetaService.codex_augments = ["M01", "M04"]
	hud.update()
	expect(not hud.visible, "codex discoveries are not held augments")
	MetaService.codex_augments = codex
	_teardown()
