# 용사 패널 (HERO-DUNGEON-01 D01): 상태 → 연출 전환, 정지 · 회색, 승리 시점, 클리핑
extends TestBase

var tree: SceneTree


func _snap(over: Dictionary = {}) -> Dictionary:
	var s := {"dungeon": 1, "state": DungeonFlow.State.IN_BATTLE, "running": true, "village": false, "tutorial": false,
		"battle_index": 1, "battle_total": 3, "quest": false, "frozen": false}
	s.merge(over, true)
	return s


func _run(stage: HeroStage, snap: Dictionary, sec: float) -> void:
	for i in int(round(sec / 0.05)):
		stage.advance(snap, 0.05)


func test_layout_and_clipping() -> void:
	var stage := HeroStage.new()
	expect(stage.position == Vector2(0, 536) and stage.size == Vector2(1280, 184), "stage rect")
	expect(stage.clip_contents, "sprites are clipped to the stage")
	expect(stage.mouse_filter == Control.MOUSE_FILTER_IGNORE, "stage does not take input")
	for child in stage.get_children():
		expect(child.use_parent_material, "gray shader reaches %s" % child.get_class())
		expect(not child is Label, "no progress text on the stage")
	stage.free()


func test_enemies_by_battle_and_scroll_stops_in_combat() -> void:
	var stage := HeroStage.new()
	for pair in [[1, "slime"], [2, "rat"], [3, "king_slime"]]:
		stage.advance(_snap({"battle_index": pair[0]}), 0.0)
		expect(stage.enemy_id == pair[1], "battle %d enemy %s" % [pair[0], stage.enemy_id])
	_run(stage, _snap({"battle_index": 3}), HeroStage.APPROACH_SEC + 0.1)
	var at := stage.scroll
	var poses := {}
	var boss_attacked := false
	for i in 80:
		stage.advance(_snap({"battle_index": 3}), 0.05)
		poses[stage.hero_pose] = true
		boss_attacked = boss_attacked or stage.enemy_attacking
	expect(stage.scroll == at, "background stops while fighting")
	expect(poses.has("attack") and poses.has("hit") and poses.has("idle") and boss_attacked, "exchange uses the poses %s" % str(poses.keys()))
	stage.free()


func test_victory_only_after_battle_ends() -> void:
	var stage := HeroStage.new()
	_run(stage, _snap(), 20.0)
	expect(stage.enemy_id == "slime", "enemy stays while the battle is not over")
	var walk := _snap({"state": DungeonFlow.State.READY})
	var at := stage.scroll
	stage.advance(walk, 0.05)
	expect(stage.enemy_id == "slime" and stage.scroll == at, "defeated enemy blinks before it disappears")
	_run(stage, walk, HeroStage.VICTORY_SEC + 0.5)
	expect(stage.enemy_id == "" and stage.scroll > at and stage.active, "enemy gone and the hero walks on")
	stage.free()


func test_quest_grays_and_freezes_and_defeat_plays_once() -> void:
	var stage := HeroStage.new()
	var walk := _snap({"state": DungeonFlow.State.READY, "quest": true})
	_run(stage, walk, 1.0)
	expect(stage.grayed and stage.scroll == 0.0, "urgent request: gray, no movement")
	stage.defeat()  # 연속 요청: 다음 요청이 이미 진행 중이어도 회색을 풀지 않고 쓰러짐을 보여 준다
	var seen := []
	for i in 40:
		stage.advance(walk, 0.05)
		expect(stage.grayed, "no color flicker between chained requests")
		if seen.is_empty() or seen.back() != stage.hero_pose:
			seen.append(stage.hero_pose)
	expect(seen == ["hit", "down", "idle"], "hit, down, idle once %s" % str(seen))
	walk["quest"] = false
	_run(stage, walk, 0.5)
	expect(not stage.grayed and stage.scroll > 0.0, "color and movement come back")
	var at := stage.scroll
	_run(stage, _snap({"state": DungeonFlow.State.READY, "frozen": true}), 1.0)
	expect(stage.scroll == at and not stage.grayed, "time stop freezes without gray")
	stage.free()


func test_fallback_states() -> void:
	var stage := HeroStage.new()
	for over in [{"dungeon": 2}, {"tutorial": true}, {"village": true}, {"state": DungeonFlow.State.GAME_OVER},
			{"state": DungeonFlow.State.SLEEP}, {"dungeon": 0, "state": DungeonFlow.State.READY, "running": false}]:
		stage.advance(_snap(over), 0.05)
		expect(not stage.active, "old bar stays for %s" % str(over))
	# 보스전이 끝나 바로 휴식으로 가면 승리 점멸만 마저 보여 주고 물러난다
	_run(stage, _snap({"battle_index": 3}), 2.0)
	var rest := _snap({"battle_index": 3, "state": DungeonFlow.State.SLEEP})
	stage.advance(rest, 0.05)
	expect(stage.active and stage.enemy_id == "king_slime", "boss victory is shown")
	_run(stage, rest, HeroStage.VICTORY_SEC + 0.1)
	expect(not stage.active, "then the rest screen falls back")
	stage.free()


func test_dungeon_ui_swaps_bar_and_stage() -> void:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	var ui: DungeonUi = room.find_child("DungeonUi", true, false)
	ui.start_run()
	ui._process(0.05)
	expect(ui._stage.visible and not ui._progress.visible, "dungeon 1 battle: stage instead of the bar")
	ui.set_progress_visible(false)
	expect(not ui._stage.visible and not ui._progress.visible, "augment screen hides both")
	ui.set_progress_visible(true)
	expect(ui._stage.visible and not ui._progress.visible, "and restores the stage")
	DungeonManager.hero_collapsed.emit(1)
	ui._process(0.05)
	expect(ui._stage.hero_pose == "hit", "failure event plays the defeat")
	DungeonManager.flow.state = DungeonFlow.State.SLEEP
	for i in 40:
		ui._process(0.05)
	expect(not ui._stage.visible and ui._progress.visible, "rest falls back to the bar")
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	tree.root.remove_child(room)
	room.free()
