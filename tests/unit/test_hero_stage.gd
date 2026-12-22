# 용사 패널 (HERO-DUNGEON-01 D01): 상태 → 연출 전환, 정지 · 회색, 승리 시점, 클리핑
extends TestBase

var tree: SceneTree


func _snap(over: Dictionary = {}) -> Dictionary:
	var s := {"dungeon": 1, "state": DungeonFlow.State.IN_BATTLE, "running": true, "village": false, "tutorial": false,
		"battle_index": 1, "battle_total": 3, "quest": false, "frozen": false, "selling": false, "sleep_left": 60.0, "sleep_total": 60.0}
	s.merge(over, true)
	return s


func _run(stage: HeroStage, snap: Dictionary, sec: float) -> void:
	for i in int(round(sec / 0.05)):
		stage.advance(snap, 0.05)


func test_boss_attacks_close_the_gap() -> void:
	var stage := HeroStage.new()
	var boss := _snap({"dungeon": 6, "battle_index": 5, "battle_total": 5})
	_run(stage, boss, HeroStage.APPROACH_SEC + 0.25)
	expect(stage._hero.position.x > HeroStage.HERO_X + 80.0, "hero reaches the boss")
	_run(stage, boss, 1.5)
	expect(stage.enemy_attacking and stage._enemy.position.x < HeroStage.BOSS_X - 80.0, "boss lunges at the hero")
	_run(stage, boss, 0.5)
	expect(not stage.enemy_attacking and stage._enemy.position.x == HeroStage.BOSS_X, "boss returns")
	stage.free()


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


func test_dungeon2_to_10_art_and_unknown_fallback() -> void:
	var stage := HeroStage.new()
	for pair in [[1, "slime_yellow"], [2, "boar"], [3, "king_slime_yellow"]]:
		stage.advance(_snap({"dungeon": 2, "battle_index": pair[0]}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D2 battle %d enemy %s" % [pair[0], stage.enemy_id])
	var road: Dictionary = HeroStage.STAGES[2]
	expect(stage._bg[0].texture == road["bg"] and stage._bg[1].texture == road["bg"], "D2 background")
	expect(stage._hero.position.y == road["ground"], "D2 foot line")
	stage.advance(_snap({"dungeon": 1}), 0.0)
	expect(stage._bg[0].texture == HeroStage.STAGES[1]["bg"] and stage.enemy_id == "slime", "back to D1 art")
	for pair in [[1, "slime_poison"], [2, "wolf"], [3, "slime_poison"], [4, "king_slime_poison"]]:
		stage.advance(_snap({"dungeon": 3, "battle_index": pair[0], "battle_total": 4}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D3 battle %d enemy %s" % [pair[0], stage.enemy_id])
	expect(stage._bg[0].texture == HeroStage.STAGES[3]["bg"] and stage._hero.position.y == HeroStage.STAGES[3]["ground"], "D3 art and foot line")
	for pair in [[1, "slime_ore"], [2, "bat"], [3, "slime_ore"], [4, "rock_golem"]]:
		stage.advance(_snap({"dungeon": 4, "battle_index": pair[0], "battle_total": 4}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D4 battle %d enemy %s" % [pair[0], stage.enemy_id])
	_run(stage, _snap({"dungeon": 4, "battle_index": 2, "battle_total": 4}), HeroStage.APPROACH_SEC + 0.1)
	var ground: float = HeroStage.STAGES[4]["ground"]
	expect(stage._hero.position.y == ground and stage._enemy.position.y == ground - HeroStage.BAT_LIFT, "bat floats above the floor")
	_run(stage, _snap({"dungeon": 4, "battle_index": 4, "battle_total": 4}), HeroStage.APPROACH_SEC + 0.1)
	expect(stage._enemy.position.y == ground and is_equal_approx(stage._enemy.scale.x, HeroStage.GOLEM_SCALE), "golem on the floor at boss height")
	for pair in [[1, "slime_cursed"], [2, "skeleton"], [3, "slime_cursed"], [4, "skeleton"], [5, "ancient_golem"]]:
		stage.advance(_snap({"dungeon": 5, "battle_index": pair[0], "battle_total": 5}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D5 battle %d enemy %s" % [pair[0], stage.enemy_id])
	expect(stage._bg[0].texture == HeroStage.STAGES[5]["bg"] and is_equal_approx(stage._enemy.scale.x, HeroStage.ANCIENT_GOLEM_SCALE), "D5 art and boss height")
	for pair in [[1, "slime_ice"], [2, "yeti"], [3, "slime_ice"], [4, "yeti"], [5, "ice_golem"]]:
		stage.advance(_snap({"dungeon": 6, "battle_index": pair[0], "battle_total": 5}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D6 battle %d enemy %s" % [pair[0], stage.enemy_id])
	expect(stage._bg[0].texture == HeroStage.STAGES[6]["bg"], "D6 art")
	for pair in [[1, "slime_sand"], [2, "scorpion"], [3, "slime_sand_big"], [4, "scorpion"], [5, "slime_sand"], [6, "sandworm"]]:
		stage.advance(_snap({"dungeon": 7, "battle_index": pair[0], "battle_total": 6, "midboss": pair[0] == 3}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D7 battle %d enemy %s" % [pair[0], stage.enemy_id])
	expect(stage._bg[0].texture == HeroStage.STAGES[7]["bg"], "D7 art")
	for pair in [[1, "slime_fire"], [2, "fire_lizard"], [3, "slime_fire"], [4, "slime_fire_big"], [5, "slime_fire"], [6, "fire_lizard"], [7, "fire_dragon"]]:
		stage.advance(_snap({"dungeon": 8, "battle_index": pair[0], "battle_total": 7, "midboss": pair[0] == 4}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D8 battle %d enemy %s" % [pair[0], stage.enemy_id])
	expect(stage._bg[0].texture == HeroStage.STAGES[8]["bg"], "D8 art")
	for pair in [[1, "slime_dark"], [2, "imp"], [3, "slime_dark"], [4, "slime_dark_big"], [5, "slime_dark"], [6, "imp"], [7, "slime_dark"], [8, "dark_demon"]]:
		stage.advance(_snap({"dungeon": 9, "battle_index": pair[0], "battle_total": 8, "midboss": pair[0] == 4}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D9 battle %d enemy %s" % [pair[0], stage.enemy_id])
	expect(stage._bg[0].texture == HeroStage.STAGES[9]["bg"], "D9 art")
	for pair in [[1, "slime_dark"], [2, "gargoyle"], [3, "fire_dragon"], [4, "gargoyle"], [5, "slime_dark"], [6, "dark_demon"], [7, "slime_dark"], [8, "gargoyle"], [9, "demon_king"]]:
		stage.advance(_snap({"dungeon": 10, "battle_index": pair[0], "battle_total": 9, "midboss": pair[0] == 3 or pair[0] == 6}), 0.0)
		expect(stage.active and stage.enemy_id == pair[1], "D10 battle %d enemy %s" % [pair[0], stage.enemy_id])
		expect(stage._throne.visible == (pair[0] == 9), "throne only at the final battle (%d)" % pair[0])
	expect(stage._bg[0].texture == HeroStage.STAGES[10]["bg"], "D10 art")
	stage.advance(_snap({"dungeon": 11}), 0.05)
	expect(not stage.active and not stage._throne.visible, "no art: old bar, throne removed")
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
	for over in [{"dungeon": 11}, {"tutorial": true}, {"tutorial": true, "state": DungeonFlow.State.SLEEP},
			{"state": DungeonFlow.State.GAME_OVER}, {"dungeon": 0, "state": DungeonFlow.State.READY, "running": false}]:
		stage.advance(_snap(over), 0.05)
		expect(not stage.active and stage.camp == "", "old bar stays for %s" % str(over))
	# 보스전이 끝나 바로 휴식으로 가면 승리 점멸을 보여 준 뒤 야영지
	_run(stage, _snap({"battle_index": 3}), 2.0)
	var rest := _snap({"battle_index": 3, "state": DungeonFlow.State.SLEEP})
	stage.advance(rest, 0.05)
	expect(stage.camp == "" and stage.enemy_id == "king_slime", "boss victory is shown")
	_run(stage, rest, HeroStage.VICTORY_SEC + 0.1)
	expect(stage.camp == "rest", "then the camp")
	stage.free()


func test_camp_rest_sits_then_sleeps_in_every_dungeon() -> void:
	for no in [1, 4, 9]:
		var stage := HeroStage.new()
		var rest := _snap({"dungeon": no, "state": DungeonFlow.State.SLEEP, "sleep_total": 60.0, "sleep_left": 60.0})
		stage.advance(rest, 0.05)
		expect(stage.active and stage.camp == "rest" and stage.hero_pose == "sit" and not stage.sleeping, "dungeon %d night: hero sits" % no)
		rest["sleep_left"] = 40.1
		stage.advance(rest, 0.05)
		expect(not stage.sleeping, "still sitting just before one third")
		rest["sleep_left"] = 40.0
		stage.advance(rest, 0.05)
		expect(stage.sleeping and not stage._hero.visible and stage._zzz.visible, "after one third: asleep in the tent")
		# 시간 보내기 · 자연 기상: 바로 낮
		stage.advance(_snap({"dungeon": no, "state": DungeonFlow.State.VILLAGE_HANDOFF, "village": true}), 0.05)
		expect(stage.camp == "sale" and not stage.sleeping and stage._hero.visible and stage.hero_pose == "sit", "day, hero back on the stump")
		expect(not stage.merchant_on, "merchant waits for the sale")
		stage.free()


func test_night_fades_into_day() -> void:
	var stage := HeroStage.new()
	stage.advance(_snap({"state": DungeonFlow.State.SLEEP}), 0.05)
	var day := _snap({"state": DungeonFlow.State.VILLAGE_HANDOFF, "village": true, "frozen": true})
	stage.advance(day, 0.05)
	expect(stage.camp == "sale" and stage._night.visible and stage._night.modulate.a == 1.0, "starts from the night picture")
	_run(stage, day, 0.1)
	expect(stage._night.modulate.a > 0.0 and stage._night.modulate.a < 1.0, "half faded, even with time stopped")
	_run(stage, day, HeroStage.FADE_SEC)
	expect(not stage._night.visible, "day after 0.25s")
	stage.reset()
	stage._end_camp()
	stage.advance(day, 0.05)
	expect(not stage._night.visible, "no fade when the sale did not follow a rest")
	stage.free()


func test_merchant_enters_trades_and_leaves() -> void:
	var stage := HeroStage.new()
	var sale := _snap({"state": DungeonFlow.State.VILLAGE_HANDOFF, "village": true, "selling": true})
	stage.advance(sale, 0.05)
	var from := stage._merchant.position.x
	expect(stage.merchant_on and from > HeroStage.MERCHANT_AT.x, "merchant comes in from the right")
	sale["frozen"] = true
	_run(stage, sale, 1.0)
	expect(stage._merchant.position.x == from, "time stop freezes the merchant")
	sale["frozen"] = false
	_run(stage, sale, 2.0)
	expect(stage._merchant.position.x == HeroStage.MERCHANT_AT.x and stage.hero_pose == "sit", "merchant faces the sitting hero")
	var next := _snap({"dungeon": 11})  # 판매가 끝나면 다음 던전 전투가 바로 시작한다
	stage.advance(next, 0.05)
	expect(stage.camp == "leave" and stage.hero_pose == "idle", "hero stands, merchant leaves")
	_run(stage, next, HeroStage.LEAVE_SEC + 0.1)
	expect(stage.camp == "" and not stage.active, "then a dungeon without art uses the old bar")
	stage.advance(sale, 2.0)
	stage.advance(_snap({"dungeon": 11, "quest": true}), 0.05)
	expect(stage.camp == "", "an urgent request cuts the leave")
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
	DungeonManager.flow.begin_sleep()
	for i in 40:
		ui._process(0.05)
	expect(ui._stage.visible and not ui._progress.visible and ui._stage.camp == "rest", "rest shows the camp")
	expect(ui._stage.get_index() > ui._sleep.get_index(), "camp is not dimmed by the sleep overlay")
	ui.resume_at_village(15.0)  # 저장한 휴식 시간 (15초 남음) 에서 이어하기
	ui._process(0.05)
	expect(ui._stage.camp == "rest" and ui._stage.sleeping, "restored rest: already asleep")
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	tree.root.remove_child(room)
	room.free()
