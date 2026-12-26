# U3 Step 15~16 화면 연결 (헤드리스): 던전 1 을 화면 흐름으로 끝까지 진행하면 상점 호출은 정확히 한 번
extends TestBase

var tree: SceneTree


func test_dungeon_ui_runs_to_village_handoff() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	var ui = room.find_child("DungeonUi", true, false)
	expect(ui != null, "DungeonUi attached to storage room")
	if ui == null:
		room.free()
		return
	# 던전 1 의 입고는 무작위다 (보관하지 않으면 바닥 기준 40 근처까지 찬다). 흐름만 검사하므로 시드를 고정한다
	DungeonManager.rng.seed = 1
	var before := ItemManager.items.keys()
	ui.start_run()
	expect(DungeonManager.flow.state == DungeonFlow.State.IN_BATTLE, "first battle started")
	var floor_ids := ItemManager.items.values().filter(func(it: ItemInstance) -> bool: return not before.has(it.instance_id)).map(func(it: ItemInstance) -> String: return String(it.data.item_id))
	expect(floor_ids.size() == 5, "dungeon 1 throws 5 items at start (%s)" % str(floor_ids))
	expect(floor_ids.has("potion_hp") and floor_ids.has("wooden_sword") and floor_ids.has("leather_armor"), "the kit (potion, sword, armor) is among them (%s)" % str(floor_ids))
	expect(not DungeonManager.quests.is_active(), "no urgent request in battle 1 (0.12.0)")
	var guard0 := 0
	while not DungeonManager.quests.is_active() and guard0 < 400:
		ui._process(0.1)
		DungeonManager._process(0.1)
		guard0 += 1
	expect(DungeonManager.quests.is_active() and DungeonManager.flow.battle_index == 2, "urgent request starts in battle 2")
	expect(ui._battle_len - ui._battle_timer >= DungeonFlow.ENCOUNTER_SECONDS, "not before the encounter (ADD01)")
	# 0.9.0: 요청 중에는 전투 시간이 멈춘다
	var t0: float = ui._battle_timer
	ui._process(1.0)
	expect(is_equal_approx(ui._battle_timer, t0), "battle clock stops while the request is active")
	var guard := 0
	while DungeonManager.flow.state != DungeonFlow.State.VILLAGE_HANDOFF and guard < 5000:
		ui._process(0.1)
		DungeonManager._process(0.1)
		guard += 1
	expect(DungeonManager.flow.state == DungeonFlow.State.VILLAGE_HANDOFF, "reaches village handoff")
	ui._process(3.0)
	expect(ui._village_active, "village opens after the visit message")
	expect(DungeonManager.flow.village_handoffs == 1, "village handoff exactly once")
	tree.root.remove_child(room)
	room.free()


func test_progress_bar_uses_dungeon_theme_frame() -> void:
	# 던전 진행 바는 던전 번호에 맞는 테마 틀 (art/ui/dungeon_bar/bar_NN.png) 을 쓰고, 글자 · 칸 막대는 틀 가운데 판 안에 들어간다
	var bar := DungeonProgressBar.new()
	tree.root.add_child(bar)
	bar.size = Vector2(880, 110)
	var f: Font = ThemeDB.fallback_font
	var first := Rect2()
	var first_inner := Rect2()
	for n in range(1, 11):
		bar.set_dungeon(n)
		var title := "%d. %s" % [n, DungeonTable.name_for(n)]  # 화면과 같은 제목 (던전 이름)
		bar.set_view(title, "정비 · 다음 전투까지 4초", "쓰러짐 12회 · 바닥 32/35", 8, 3, 3, 0.5, Color.WHITE)
		expect(bar.theme_no() == n, "dungeon %d uses its own frame" % n)
		var outer := bar.theme_rect()
		var inner := bar.inner_rect()
		expect(Rect2(Vector2.ZERO, bar.size).grow(0.5).encloses(outer), "frame fits the bar %d" % n)
		expect(outer.encloses(inner) and inner.size.x > 300 and inner.size.y > 30, "text area inside the frame %d: %s" % [n, inner])
		# 10개 모두 가로 · 세로 · 위치가 같다 (그림 크기가 같고 상자 비율에 맞다)
		var tex: Texture2D = load(DungeonProgressBar.THEME_PATH % n)
		expect(tex.get_size() == DungeonProgressBar.THEME_SIZE, "frame %d image size %s" % [n, tex.get_size()])
		if n == 1:
			first = outer
			expect(outer.size.x >= bar.size.x - 1.0 and outer.size.y >= bar.size.y - 1.0, "frame fills the bar box: %s" % outer)
		expect(outer.position.is_equal_approx(first.position) and outer.size.is_equal_approx(first.size), "frame %d same size as frame 1: %s vs %s" % [n, outer, first])
		# 글자 · 칸 막대 자리도 10개 모두 같다
		if n == 1:
			first_inner = inner
		expect(inner.position.is_equal_approx(first_inner.position) and inner.size.is_equal_approx(first_inner.size), "bar area %d same as 1: %s vs %s" % [n, inner, first_inner])
		# 가장 긴 문구 (던전 이름 제목 + 단계) 가 판 안쪽 가로에, 글자 + 칸 막대가 판 안쪽 세로에 들어간다
		var text_w := f.get_string_size(title + "   정비 · 다음 전투까지 4초", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		expect(text_w < inner.size.x, "text fits frame %d: %s / %s" % [n, text_w, inner.size.x])
		expect(f.get_height(15) + DungeonProgressBar.THEME_BAR_H + 2.0 <= inner.size.y, "text + bar fit height %d: %s" % [n, inner.size.y])
	bar.set_dungeon(0)
	expect(bar.theme_no() == 1, "before dungeon 1 uses the first frame")
	tree.root.remove_child(bar)
	bar.free()


func test_urgent_and_boss_events_use_real_signal_paths() -> void:
	# UI-FEEDBACK-02 STEP01 · STEP03: 실제 신호 경로로 발생시켜 상단 문구 제거와 대체 연출을 확인한다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	var ui = room.find_child("DungeonUi", true, false)
	expect(ui != null, "DungeonUi exists (검증 대상 없으면 실패)")
	if ui == null:
		tree.root.remove_child(room)
		room.free()
		return
	expect(ui._banner == null, "no top banner before the event (관측 전 상태)")
	DungeonManager.quest_started.emit()
	expect(ui._banner == null, "urgent start (quest_started) leaves no top banner")
	expect(ui._quest_box.modulate.a == 0.0, "urgent intro starts faded out (signal path ran)")
	DungeonManager.boss_started.emit()
	expect(ui._banner == null, "boss start leaves no top banner")
	expect(ui._stage._say_anchor == HeroStage.Anchor.ENEMY and ui._stage._say.text == "보스 등장!", "boss text goes to the enemy anchor (%s)" % ui._stage._say.text)
	# STEP04: 색 · 크기. 같은 라벨을 다시 쓰므로 뒤 메시지에 앞 크기가 남지 않는지도 본다
	expect(ui._stage._say.get_theme_color("font_color") == Color("#FF5555"), "boss text is red")
	expect(ui._stage._say.get_theme_font_size("font_size") == 26, "boss text is 26px")
	DungeonManager.midboss_started.emit()
	expect(ui._stage._say.text == "중간 보스 등장!", "midboss text")
	expect(ui._stage._say.get_theme_color("font_color") == Color("#FFB057"), "midboss text is orange")
	expect(ui._stage._say.get_theme_font_size("font_size") == 22, "midboss text back to 22px")
	ui._play_panel_intro(false)
	expect(ui._quest_box.modulate.a == 0.0, "sale intro starts faded out")
	ui._intro_move.custom_step(1.0)
	ui._intro_flash.custom_step(1.0)
	expect(ui._quest_box.modulate == Color.WHITE, "panel returns to normal modulate after the intro")
	expect(ui._quest_box.position == Vector2(DungeonUi.QUEST_OVERLAY_X, DungeonUi.OVERLAY_TOP), "panel returns to its base position")
	expect(ui._head_box.modulate == Color.WHITE, "title returns to normal brightness after the flash")
	tree.root.remove_child(room)
	room.free()


func test_stage_message_stays_inside_hero_area() -> void:
	# UI-FEEDBACK-02 STEP03: 용사 영역 문구는 영역 안에 놓이고 약 2초 뒤 사라진다
	var stage := HeroStage.new()
	tree.root.add_child(stage)
	stage.visible = true
	stage.say(HeroStage.Anchor.CENTER, "마왕성 입구 시작", Color.WHITE, HeroStage.SAY_DUNGEON_FONT_SIZE)
	stage._tick_say(0.1)  # 신호 직후 한 번은 건너뛴다
	stage._tick_say(0.5)
	expect(stage._say.visible, "center message visible")
	expect(stage._say.get_theme_font_size("font_size") == 28, "dungeon start is 28px")
	var rect := Rect2(stage._say.position, stage._say.size)
	expect(Rect2(Vector2.ZERO, HeroStage.RECT.size).encloses(rect), "message inside hero area %s" % str(rect))
	expect(absf(rect.get_center().x - HeroStage.RECT.size.x * 0.5) < 2.0, "centered horizontally %s" % str(rect))
	stage._tick_say(2.0)
	expect(not stage._say.visible and stage._say_anchor == HeroStage.Anchor.NONE, "message gone after about 2 seconds")
	tree.root.remove_child(stage)
	stage.free()


func test_message_moves_below_announce_banner() -> void:
	# 큰 알림 (용사가 쓰러졌다! 등) 이 떠 있는 동안 알림 줄은 그 아래로 내려가 겹치지 않는다
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	var ui = room.find_child("DungeonUi", true, false)
	room.show_message("먼저 뜬 알림")
	expect(room.message.position.y == StorageRoom.MESSAGE_Y, "normal message row %s" % room.message.position.y)
	ui._announce("용사가 쓰러졌다! (1번째)", Color.WHITE)
	expect(room.message.position.y >= StorageRoom.MESSAGE_Y_UNDER_BANNER, "message already shown moves below the banner")
	room.show_message("선반 아이템 3개가 바닥에 떨어졌어요")
	var banner: Label = ui._banner
	var banner_bottom: float = banner.position.y + banner.get_minimum_size().y
	expect(room.message.position.y >= banner_bottom - 2.0, "message (%s) below banner bottom (%s)" % [room.message.position.y, banner_bottom])
	room._banner_until = 0
	room.show_message("나중 알림")
	expect(room.message.position.y == StorageRoom.MESSAGE_Y, "back to normal row after the banner")
	tree.root.remove_child(room)
	room.free()
