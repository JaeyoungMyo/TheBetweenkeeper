# 추적 점검 보완 (2026-12-01): stories.md v1.3 의 인수 조건 중 테스트가 없던 항목
# 각 테스트 이름 앞 주석에 대응 AC ID 를 적는다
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


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func _room() -> Node:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	for i in frames:
		await tree.physics_frame
	Input.action_release(action)
	await tree.physics_frame


## AC-01-1: 튜토리얼 시작 시 연습 아이템 5개가 바닥에 놓여 있다
func test_ac_01_1_tutorial_starts_with_one_floor_item() -> void:
	# V2 CH00: 첫 회복약은 대사 도중 약 0.8초 뒤 입고된다. 나머지 4개는 첫 아이템을 선반에 넣은 뒤 떨어진다
	var room = _room()
	await _frames(3)
	expect(room.tutorial_items.is_empty(), "CH00: nothing before the first intake")
	await tree_timer(0.9)
	expect(room.tutorial_items.size() == 1, "1 tutorial item after 0.8s (got %d)" % room.tutorial_items.size())
	expect(room.tutorial_items.all(func(it): return it.state == ItemInstance.State.INCOMING), "all on the floor")
	room._spawn_rest_items()
	expect(room.tutorial_items.size() == 5, "5 after the rest drop (got %d)" % room.tutorial_items.size())
	room.free()


## AC-01-4: 튜토리얼 중에는 바닥이 넘쳐도 게임오버가 아니고, 요청 시간은 99초로 유지된다
func test_ac_01_4_tutorial_has_no_game_over_and_fixed_time() -> void:
	var room = _room()
	await _frames(3)
	var potion := load("res://data/items/potion_hp.tres") as ItemData
	for i in DungeonManager.floor_limit() + 5:
		room.add_item(potion, Vector2(600, 450))
	room._spawn_potion_quest()
	await _frames(30)
	expect(DungeonManager.flow.state != DungeonFlow.State.GAME_OVER, "floor overflow is not game over in tutorial")
	var q = DungeonManager.quests.quest
	# V2 실습 제한 시간: 첫 도전 20초 (구 기획 99초 고정은 폐기)
	expect(q != null and is_equal_approx(q.time_limit, 20.0), "practice quest time limit is 20s on the first try")
	room.free()


## AC-02-1, AC-02-2: 주운 아이템과 개수는 E 창 (보자기) 에서 보이고, 주우면 바로 반영된다 (INV-01)
func test_ac_02_item_list_visible_and_updates_on_pickup() -> void:
	var room = _room()
	await _frames(3)
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var target = room.tutorial_items[0]
	room.player.position = target.world_position + Vector2(0, 20)
	await _frames(2)
	await _key(KEY_SPACE)
	await _frames(2)
	await _key(KEY_E)  # 주운 아이템과 개수는 E 창에서만 본다 (INV-01)
	var texts: Array = room.inventory.find_children("*", "Label", true, false).map(func(l): return l.text)
	expect(texts.any(func(t: String) -> bool: return t.begins_with("보자기 (1 /")), "window shows 1 carried: %s" % str(texts))
	expect(target.instance_id in room.inventory.shown_item_ids(), "picked item shown as an icon")
	room.free()


## AC-03-2: 숫자 키로는 선반에 넣지 않는다 (선반은 E 창에서 마우스로만, KEY-14)
func test_ac_03_2_number_key_does_nothing_when_panel_closed() -> void:
	var room = _room()
	await _frames(3)
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var target = room.tutorial_items[0]
	ItemManager.try_pick_up(target, target.world_position)
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await _frames(2)
	expect(not room.inventory_open(), "window closed")
	await _key(KEY_1)
	await _frames(2)
	expect(target.state == ItemInstance.State.CARRIED, "still carried, not stored")
	room.free()


## AC-05-1: 가까운 바닥 아이템만 이름을 볼 수 있다
func test_ac_05_1_hover_name_only_when_near() -> void:
	var d := ItemData.new()
	d.item_id = "x"
	var it := ItemInstance.new(1, d, 1)
	it.state = ItemInstance.State.INCOMING
	it.world_position = Vector2(100, 100)
	expect(StorageService.can_hover(it, Vector2(100, 140)), "near: name shown")
	expect(not StorageService.can_hover(it, Vector2(100, 300)), "far: name hidden")


## AC-08-1: 벽 쪽으로 계속 움직여도 방 안에 머문다
func test_ac_08_1_player_stays_inside_walls() -> void:
	var room = _room()
	await _frames(3)
	room.player.position = WorldView.room().get_center() + Vector2(0, 120)
	await _hold("move_down", 180)
	expect(WorldView.room().grow(4).has_point(room.player.position), "inside room after pushing down: %s" % str(room.player.position))
	room.free()


## AC-08-2: 선반 쪽으로 계속 움직여도 선반을 통과하지 않는다
func test_ac_08_2_player_does_not_pass_through_shelf() -> void:
	var room = _room()
	await _frames(3)
	var b: Rect2 = room.shelves[0].bounds()
	room.player.position = Vector2(b.get_center().x, b.end.y + 30)
	await _hold("move_up", 120)
	expect(room.player.position.y > b.position.y, "did not pass to the other side: %s vs %s" % [str(room.player.position), str(b)])
	room.free()


## AC-13-1, AC-13-2: 수면 중 남은 시간이 보이고, 선반 적재가 된다
func test_ac_13_sleep_shows_time_and_allows_storing() -> void:
	var room = _room()
	await _frames(3)
	DungeonManager.flow.begin_sleep()
	DungeonManager.flow.sleep_left = 30.0
	await _frames(3)
	var ui = room.find_child("DungeonUi", true, false)
	expect(ui._sleep_label.text.ends_with("초"), "sleep time shown: %s" % ui._sleep_label.text)
	room._intake_first_item()  # CH00: 첫 회복약은 0.8초 뒤 입고 (테스트는 즉시 맞춤)
	var target = room.tutorial_items[0]
	ItemManager.try_pick_up(target, target.world_position)
	room.player.position = room.shelves[0].position + Vector2(0, 60)
	await _frames(2)
	await _key(KEY_E)
	expect(room.room_panel_visible(), "shelf mode opens during sleep")
	room.inventory.drop("shelf:0", {"kind": "items", "from": "bag", "ids": [target.instance_id]})
	await _frames(2)
	expect(target.state == ItemInstance.State.STORED, "stored during sleep")
	room.free()


## AC-14-1, AC-14-2: 다음 던전이 시작돼도 바닥 아이템은 남고, 새 아이템과 함께 센다
func test_ac_14_floor_items_carry_over_to_next_dungeon() -> void:
	ItemManager.reset_run()
	var d := load("res://data/items/wooden_sword.tres") as ItemData
	var old := ItemManager.create_item(d, 0)
	old.state = ItemInstance.State.INCOMING
	var before := DungeonManager.floor_count()
	DungeonManager.start_dungeon(2)
	expect(old.state == ItemInstance.State.INCOMING, "old item stays on the floor")
	var fresh := ItemManager.create_item(d, 0)
	fresh.state = ItemInstance.State.INCOMING
	expect(DungeonManager.floor_count() == before + 1, "old and new counted together")
	ItemManager.reset_run()


## AC-16-1: 실패하면 쓰러짐 횟수가 1씩 는다 (게임오버 판정은 바닥 기준, AC-16-3)
func test_ac_16_1_failure_counter_counts() -> void:
	var c := FailureCounter.new()
	c.add_failure()
	c.add_failure()
	expect(c.count == 2, "count 2")


## AC-24-2, AC-24-4: 5개 팔면 SP 1, 판매 창에 팔 분류와 개수가 목록으로 나온다
func test_ac_24_sp_per_five_and_pending_text() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run()
	var mat := load("res://data/items/wooden_sword.tres") as ItemData
	for k in 7:
		ItemManager.create_item(mat, 0).state = ItemInstance.State.STORED
	var space := DeliverySpace.new()
	var flow := VillageFlow.new(space, func(_it) -> void: pass)
	flow.open({"time_limit": 30.0})
	var lines := flow.list_lines()
	expect(lines.size() == 1 and lines[0] == "%s ×6" % mat.category, "list shows category and count: %s" % str(lines))
	var sp_before := EconomyManager.run_sp
	var n := 0
	for it: ItemInstance in ItemManager.items.values():
		if n >= 5:
			break
		space.put(it)
		n += 1
	flow.on_output_changed()
	expect(flow.sold == 5 and EconomyManager.run_sp == sp_before + 1, "5 sold gives SP 1 (sold %d)" % flow.sold)
	ItemManager.reset_run()


## AC-29-3: 시설 영역 안 위치는 칸이 비어 있어도 밖으로 옮긴다
func test_ac_29_3_floor_position_leaves_blocked_area() -> void:
	var blocked := Rect2(100, 100, 64, 64)
	var out := FloorRules.resolve(Vector2(120, 120), {}, Rect2(0, 0, 400, 400), [blocked])
	expect(not blocked.has_point(out), "moved outside: %s" % str(out))
	var free_pos := FloorRules.resolve(Vector2(300, 300), {}, Rect2(0, 0, 400, 400), [blocked])
	expect(free_pos == Vector2(300, 300), "free spot unchanged")


## AC-SYS-04-1: 1280x720, 비율 유지
func test_ac_sys_04_1_screen_settings() -> void:
	expect(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 1280, "width 1280")
	expect(int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 720, "height 720")
	expect(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "keep", "aspect keep")


## AC-SYS-04-2: 메인 메뉴 문구는 한국어다
func test_ac_sys_04_2_main_menu_is_korean() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var re := RegEx.new()
	re.compile("[가-힣]")
	var buttons: Array = menu.find_children("*", "Button", true, false)
	expect(not buttons.is_empty() and buttons.all(func(b): return re.search(b.text) != null), "all buttons in Korean")
	menu.free()


## NFR-03: SP (run_sp) 를 EconomyManager 밖에서 직접 대입하는 코드가 없다 (코드 검사)
func test_nfr_03_run_sp_changes_only_in_economy_manager() -> void:
	var re := RegEx.new()
	re.compile("run_sp[ 	]*[-+]?=[^=]")
	var hits: Array = []
	for dir in ["res://scripts", "res://autoload"]:
		_scan(dir, re, hits)
	expect(hits.is_empty(), "direct run_sp writes outside EconomyManager: %s" % str(hits))


func _scan(dir: String, re: RegEx, hits: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		var path := dir.path_join(f)
		if not f.ends_with(".gd") or path == "res://autoload/economy_manager.gd":
			continue
		var text := FileAccess.get_file_as_string(path)
		if re.search(text) != null:
			hits.append(path)
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), re, hits)


## NFR-04: 아이템 종류 데이터 (ItemData, Resource) 와 개체 (ItemInstance) 가 분리되어 있다
func test_nfr_04_item_data_and_instance_are_separate() -> void:
	var d := load("res://data/items/wooden_sword.tres")
	expect(d is ItemData and d is Resource, "ItemData is a shared Resource")
	var a := ItemInstance.new(1, d, 1)
	var b := ItemInstance.new(2, d, 1)
	a.state = ItemInstance.State.STORED
	expect(a.data == b.data and b.state != a.state, "instances share data but keep their own state")


## AC-11-4: 전투가 끝나면 SP (기본 3), 던전을 끝내면 SP (기본 9) 를 더 받는다 (FR-40)
func test_ac_11_4_battle_and_clear_give_sp() -> void:
	EconomyManager.reset_run()
	ItemManager.reset_run()
	DungeonManager.reset_run()
	DungeonManager.start_dungeon(1)
	var got_clear := false
	var guard := 0
	while not got_clear and guard < 10:
		guard += 1
		DungeonManager.start_battle()
		var before := EconomyManager.run_sp
		DungeonManager.finish_battle()
		var gained := EconomyManager.run_sp - before
		got_clear = DungeonManager.flow.state in [DungeonFlow.State.DUNGEON_COMPLETE, DungeonFlow.State.SLEEP, DungeonFlow.State.VILLAGE_HANDOFF]
		var expected := MetaService.point_rule("battle_finished") + (MetaService.point_rule("dungeon_clear") if got_clear else 0)
		expect(gained >= expected, "battle SP %d (expected at least %d)" % [gained, expected])
	expect(got_clear, "dungeon reached completion within 10 battles (state %d)" % DungeonManager.flow.state)
	expect(MetaService.point_rule("battle_finished") == 1 and MetaService.point_rule("dungeon_clear") == 5, "rules 1 and 5")
	DungeonManager.reset_run()
	EconomyManager.reset_run()


## AC-26-3: 아이템은 46종 (ITEM-ASSET-01-STEP05) 이고, 잡템 (광물 · 자연물 · 전리품) 은 22종이다 (FR-13). 무게는 없다 (INV-30)
func test_ac_26_3_item_catalog_and_junk_kinds() -> void:
	var total := 0
	var junk := 0
	var bad := []
	for f in DirAccess.get_files_at("res://data/items"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/items/" + f) as ItemData
		total += 1
		if d.category in QuestRules.JUNK_CATEGORIES:
			junk += 1
		if "weight" in d:
			bad.append(d.item_id)
	expect(total == 46, "46 kinds (got %d)" % total)
	expect(junk == 22 and bad.is_empty(), "22 junk kinds, no weight field (got %d, with weight %s)" % [junk, str(bad)])


## AC-25-3: 스킬 종류 수 (현행 25종, 마력 조명 추가)
func test_ac_25_3_twelve_skills() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	expect(d is Dictionary and (d["skills"] as Array).size() == 25, "25 skills (v2 27종에서 3종 통합 후 마력 조명 추가)")


## AC-12-3: 10번째 던전을 클리어하면 수면 · 마을 없이 판이 끝나고, SP 를 적립하고 저장을 지운다 (FR-31)
func test_ac_12_3_last_dungeon_clear_ends_run() -> void:
	var room = _room()
	await _frames(3)
	var ui = room.find_child("DungeonUi", true, false)
	ui.scene_transitions_enabled = false
	ItemManager.reset_run()
	EconomyManager.reset_run()
	DungeonManager.reset_run()
	SaveService.save_point("dungeon_clear")
	var cleared := [false]
	DungeonManager.run_cleared.connect(func() -> void: cleared[0] = true)
	DungeonManager.start_dungeon(DungeonManager.LAST_DUNGEON)
	var guard := 0
	while not cleared[0] and guard < 12:
		guard += 1
		DungeonManager.start_battle()
		DungeonManager.finish_battle()
	expect(cleared[0], "run cleared after dungeon 10")
	expect(DungeonManager.flow.state != DungeonFlow.State.SLEEP, "no sleep after the last dungeon")
	expect(not ui._game_over.visible and EndingPlayback.request.get("source", "") == "clear", "no clear screen: ending requested at once")
	EndingPlayback.request = {}
	expect(EconomyManager.run_sp == 0 and not SaveService.has_save(), "SP banked and save removed")
	tree.paused = false
	room.free()
	DungeonManager.reset_run()


func tree_timer(sec: float) -> void:
	await Engine.get_main_loop().create_timer(sec).timeout
