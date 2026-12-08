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
	ui.start_run()
	expect(DungeonManager.flow.state == DungeonFlow.State.IN_BATTLE, "first battle started")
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
	bar.size = Vector2(960, 94)
	for n in range(1, 11):
		bar.set_dungeon(n)
		bar.set_view("던전 %d" % n, "정비 · 다음 전투까지 4초", "쓰러짐 12회 · 바닥 32/35", 8, 3, 3, 0.5, Color.WHITE)
		expect(bar.theme_no() == n, "dungeon %d uses its own frame" % n)
		var outer := bar.theme_rect()
		var inner := bar.inner_rect()
		expect(Rect2(Vector2.ZERO, bar.size).grow(0.5).encloses(outer), "frame fits the bar %d" % n)
		expect(outer.encloses(inner) and inner.size.x > 300 and inner.size.y > 30, "text area inside the frame %d: %s" % [n, inner])
	bar.set_dungeon(0)
	expect(bar.theme_no() == 1, "before dungeon 1 uses the first frame")
	tree.root.remove_child(bar)
	bar.free()
