# SKILL-BALANCE-01-FINAL-QA: 상한 제거 뒤 중첩 · 고속 이동, 24종 신규 저장
extends TestBase

var tree: SceneTree


func _room():
	MetaService.path = "user://meta_test.cfg"
	MetaService.reset_all()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


## 일반 요청: 기본 + 스킬 15 + 증강 5 가 모든 던전에서 전부 적용된다. 보스 요청은 35초 상한 유지
func test_quest_time_stacks_without_cap() -> void:
	var saved := MetaService.levels.duplicate()
	var saved_aug := EconomyManager.augments.duplicate()
	MetaService.levels = {"time_bonus": 3, "boss_time": 3}
	EconomyManager.augments = {"quest_time_add": 1, "boss_time_add": 1}
	expect(is_equal_approx(EconomyManager.augment_bonus("quest_time_add"), 5.0), "augment gives +5 s")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for no in range(1, 11):
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		var base := float(flow.config["quest_time_limit_sec"])
		expect(is_equal_approx(float(flow.quest_spec()["time_limit"]), base + 20.0), "dungeon %d: %.0f + 20 (got %.1f)" % [no, base, float(flow.quest_spec()["time_limit"])])
		while flow.battle_index < flow.battle_total:
			flow.begin_battle()
			expect(flow.boss_quest_time_limit() <= DungeonFlow.BOSS_TIME_CAP + 0.001, "dungeon %d boss limit stays within 35 s" % no)
			flow.finish_battle()
	MetaService.levels = saved
	EconomyManager.augments = saved_aug


func _hold(action: String, frames: int, room, dash: bool) -> void:
	Input.action_press(action)
	for i in frames:
		if dash and i % 12 == 2:
			room.player._dash_cd = 0.0
			room.player.try_dash()
		await tree.physics_frame
		for s in room.shelves:
			if s.bounds().has_point(room.player.feet_position()) and room.player.test_move(room.player.global_transform, Vector2.ZERO):
				expect(false, "player is stuck inside a shelf")
	Input.action_release(action)
	await tree.physics_frame


## 최대 이동 속도 (스킬 +125% · 증강 +70% · 질풍 2배, 대시 3배) 에서도 벽을 뚫거나 끼지 않는다
func test_max_speed_does_not_pass_walls_or_shelves() -> void:
	var room = _room()
	for i in 3:
		await tree.physics_frame
	MetaService.levels = {"sp_gain": 1, "speed": 3, "dash": 2, "light_step": 2, "swift_delivery": 3, "sort_master": 3}
	expect(is_equal_approx(MetaService.move_bonus({"dash_recent": true, "quest": true, "sort_fast": true}), 1.25), "all move skills add up to +125%")
	room.player.locked = false
	room.player.set_dash_disabled(false)
	room.player.move_speed = 180.0 * 2.0 * (2.95 / 1.45)  # 이동 속도 스킬만 켜진 상태에서 전체 중첩과 같은 속도가 되게 맞춘다
	expect(room.player.current_speed() > 1050.0, "about 1062 px/s (got %.0f)" % room.player.current_speed())
	var start: Vector2 = room.player.global_position
	var area := WorldView.play_floor().grow(WorldView.wall_t())
	var moved := 0.0
	for dash in [false, true]:
		for a in ["move_right", "move_down", "move_left", "move_up", "move_right", "move_up", "move_left", "move_down"]:
			var from: Vector2 = room.player.global_position
			await _hold(a, 40, room, dash)
			moved = maxf(moved, from.distance_to(room.player.global_position))
			expect(area.has_point(room.player.feet_position()), "%s dash=%s stays inside (%s in %s)" % [a, dash, room.player.feet_position(), area])
			# 끼지 않음: 반대쪽 네 방향 중 하나로는 움직일 수 있다
			var free := false
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				free = free or not room.player.test_move(room.player.global_transform, d * 4.0)
			expect(free, "%s dash=%s: not stuck" % [a, dash])
	expect(moved > 200.0, "the player really moved (%.0f px)" % moved)
	# 고속 이동 중 줍기: 진행 방향 앞의 물건을 지나가며 줍는다 (기본 범위 24px, 한 프레임 약 18px 이동)
	var im = tree.root.get_node("ItemManager")
	var item = room.add_item(load("res://data/items/potion_hp.tres"), start)
	room.player._dash_left = 0.0
	room.player.global_position = item.world_position - Vector2(90, 0)
	await tree.physics_frame
	expect(not StorageService.can_pick_up(item, room.player.position, true), "the item starts out of reach")
	var action := "move_right"
	var frames_in_reach := 0
	Input.action_press(action)
	for i in 20:
		await tree.physics_frame
		if StorageService.can_pick_up(item, room.player.position, true):
			frames_in_reach += 1
			room._pick_nearest()
	Input.action_release(action)
	expect(frames_in_reach >= 1 and im.carried_ids.has(item.instance_id), "picks up while passing at top speed (%s, in reach %d frames)" % [action, frames_in_reach])
	room.free()
	MetaService.reset_all()


## 새 저장: 24종을 모두 최대로 사고 다시 불러와도 레벨 · 남은 SP 가 같다. 삭제된 id 는 없다
func test_new_profile_buys_all_and_reloads() -> void:
	MetaService.path = "user://meta_test.cfg"
	MetaService.reset_all()
	MetaService.points = 2499
	var left := 1
	while left > 0:
		left = 0
		for s in MetaService.SKILLS:
			while MetaService.can_upgrade(s["id"]):
				expect(MetaService.upgrade(s["id"]), "%s upgrade saved" % s["id"])
				left += 1
	var sum := 0
	for s in MetaService.SKILLS:
		sum += MetaService.level(s["id"])
	expect(sum == 72 and MetaService.points == 0, "72 levels for exactly 2499 SP (got %d, %d left)" % [sum, MetaService.points])
	var want := MetaService.levels.duplicate()
	MetaService.levels = {}
	MetaService.points = 5
	MetaService.load_meta()
	expect(MetaService.levels == want and MetaService.points == 0, "reloaded profile matches")
	for id in ["auto_sort_cd", "auto_pick_count", "auto_pick_cd"]:
		expect(MetaService.skill(id).is_empty() and not want.has(id) and not MetaService.codex_skills.has(id), "%s is gone" % id)
	MetaService.points = 20
	expect(MetaService.reset_skills(20) and MetaService.points == 2499, "reset refunds the full 2499 SP minus the 20 SP fee (got %d)" % MetaService.points)
	MetaService.reset_all()


## 대표 승인표: 24종의 비용과, 게임이 실제로 읽는 효과 값 (문구가 아니라 함수 결과) 을 레벨마다 대조한다
func test_approved_costs_and_effects_by_level() -> void:
	var saved := MetaService.levels.duplicate()
	var saved_aug := EconomyManager.augments.duplicate()
	EconomyManager.augments = {}
	var all := {"dash_recent": true, "quest": true, "sort_fast": true}
	var flow := DungeonFlow.new()
	flow.start(1, RandomNumberGenerator.new())
	var sleep_base := 0.0
	MetaService.levels = {}
	sleep_base = flow.sleep_total()
	var table := {
		"sp_gain": [[1, 8, 32], func() -> float: return float(MetaService.sp_gain_bonus(1000)) / 10.0, [10, 20, 30]],
		"speed": [[4, 16, 48], func() -> float: return MetaService.move_bonus() * 100.0, [15, 30, 45]],
		"dash": [[8, 32], func() -> float: return MetaService.dash_cooldown(), [5, 3]],
		"pickup_skill": [[4, 16, 48, 80], func() -> float: return (StorageService.pickup_multiplier() - 1.0) * 100.0, [20, 40, 60, 80]],
		"find_same": [[8, 20, 56], func() -> float: return MetaService.find_same_cooldown(), [30, 20, 10]],
		"quest_mark": [[16], func() -> float: return float(MetaService.quest_mark_on()), [1]],
		"light_step": [[8, 24], func() -> float: return MetaService.move_bonus(all) * 1000.0 + MetaService.light_step_seconds(), [202, 203]],
		"swift_delivery": [[4, 16, 48], func() -> float: return MetaService.move_bonus(all) * 100.0, [10, 20, 30]],
		"fail_limit": [[8, 32, 96], func() -> float: return MetaService.collapse_drop_ratio() * 100.0, [40, 30, 20]],
		"time_bonus": [[6, 24, 72], func() -> float: return float(flow.quest_spec()["time_limit"]) - float(flow.config["quest_time_limit_sec"]), [5, 10, 15]],
		"floor_skill": [[6, 24, 72], func() -> float: return float(DungeonManager.floor_limit() - DungeonManager.FLOOR_OVERFLOW), [5, 10, 15]],
		"sleep_time": [[4, 16, 48], func() -> float: return flow.sleep_total() - sleep_base, [10, 20, 30]],
		"boss_time": [[6, 24, 72], func() -> float: return flow.boss_quest_time_limit() - float(flow.config["boss_quest_time_limit_sec"]), [5, 10, 15]],
		"guard": [[20], func() -> float: return float(MetaService.level("guard")), [1]],
		"time_stop": [[10, 40, 120], func() -> float: return MetaService.value("time_stop") * 100.0 + DungeonManager.time_stop_cooldown(), [560, 760, 1060]],
		"bag_skill": [[8, 32, 96], func() -> float: ItemManager.reset_run(); return float(ItemManager.bag_size - CarryRules.BASE_BAG), [2, 4, 6]],
		"shelf_skill": [[12, 48, 144], func() -> float: return MetaService.value("shelf_skill"), [1, 2, 3]],
		"slot_skill": [[8, 32, 96], func() -> float: return MetaService.value("slot_skill"), [1, 2, 3]],
		"sort_master": [[6, 24, 72], func() -> float: return MetaService.move_bonus(all) * 100.0, [10, 20, 30]],
		"auto_sort": [[8, 24, 64], func() -> float: return MetaService.auto_sort_cooldown(), [30, 20, 10]],
		"temp_store": [[8, 32, 96], func() -> float: return MetaService.value("temp_store") * 10000.0 + DungeonManager.TEMP_SECONDS * 100.0 + float(MetaService.skill("temp_store")["cooldown"]), [52090, 102090, 152090]],
		"auto_pick": [[8, 24, 64], func() -> float: return MetaService.auto_pick_count() * 100.0 + MetaService.auto_pick_cooldown(), [230, 320, 410]],
		"sell_auto": [[10, 40, 120], func() -> float: return float(MetaService.sell_auto_count()), [3, 6, 9]],
		"reroll_free": [[6, 24, 72], func() -> float: return float(MetaService.free_rerolls()), [1, 2, 3]],
		"magic_light": [[4, 8, 16, 32, 64], func() -> float: return MetaService.value("magic_light", 90.0), [130, 180, 230, 280, 330]],
	}
	expect(table.size() == 25 and MetaService.SKILLS.size() == 25, "25 skills")
	var total := 0
	for id in table:
		var costs: Array = (MetaService.skill(id)["costs"] as Array).map(func(v) -> int: return int(v))
		expect(costs == table[id][0], "%s costs %s (got %s)" % [id, table[id][0], costs])
		expect((MetaService.skill(id)["effects"] as Array).size() == costs.size(), "%s: one effect text per level" % id)
		for i in costs.size():
			total += costs[i]
			MetaService.levels = {id: i + 1}
			var got: float = (table[id][1] as Callable).call()
			expect(absf(got - float(table[id][2][i])) < 0.01, "%s lv%d = %s (got %.2f)" % [id, i + 1, table[id][2][i], got])
	expect(total == 2499, "total 2499 SP (got %d)" % total)
	MetaService.levels = saved
	EconomyManager.augments = saved_aug
	ItemManager.reset_run()


## 시간 정지: 보스전에서는 절반 (10초 → 5초)
func test_time_stop_is_halved_in_a_boss_battle() -> void:
	MetaService.levels = {"time_stop": 3}
	DungeonManager.reset_run()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	DungeonManager.flow.start(1, rng)
	while not DungeonManager.flow.is_any_boss_battle():
		DungeonManager.flow.begin_battle()
		if DungeonManager.flow.is_any_boss_battle():
			break
		DungeonManager.flow.finish_battle()
	DungeonManager.stop_cd = 0.0
	DungeonManager.stop_left = 0.0
	expect(DungeonManager.use_time_stop() and is_equal_approx(DungeonManager.stop_left, 5.0) and is_equal_approx(DungeonManager.stop_cd, 60.0), "boss: 5 s stop, 60 s cooldown (%.1f / %.1f)" % [DungeonManager.stop_left, DungeonManager.stop_cd])
	DungeonManager.reset_run()
	MetaService.reset_all()


## SP 지급 정책 (ECONOMY-01 · FINAL-QA-02): 요청 2 / 3 SP (보스 · 중간 보스 같음), 전투 1, 던전 클리어 5, 판매 5개당 1
func test_sp_economy_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for no in range(1, 11):
		var flow := DungeonFlow.new()
		flow.start(no, rng)
		var want := 2 if no <= 6 else 3
		expect(int(flow.quest_spec()["sp"]) == want and int(flow.boss_quest_spec()["sp"]) == want, "dungeon %d: quests pay %d SP, boss the same" % [no, want])
		while flow.battle_index < flow.battle_total:
			flow.begin_battle()
			if flow.is_midboss_battle():
				expect(int(flow.boss_quest_spec()["sp"]) == want, "dungeon %d mid-boss pays %d SP" % [no, want])
			flow.finish_battle()
	expect(MetaService.point_rule("battle_finished") == 1 and MetaService.point_rule("dungeon_clear") == 5, "battle 1 SP, clear 5 SP")
	var village: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/village/village.json"))
	expect(int(village["sell_items_per_sp"]) == 5, "1 SP per 5 items sold")


## 획득 SP 증가 +10 / 20 / 30%: 나머지는 다음 판으로 이월되고, 환생 포인트는 0 이다
func test_sp_gain_settlement_with_carry_over() -> void:
	MetaService.path = "user://meta_test.cfg"
	for lv in [0, 1, 2, 3]:
		MetaService.reset_all()
		MetaService.levels = {"sp_gain": lv}
		MetaService.bank(27, 11, 0)
		MetaService.bank(27, 12, 0)
		var pct: int = lv * 10
		expect(MetaService.points == 54 + 54 * pct / 100, "lv%d: two banks of 27 give %d (got %d)" % [lv, 54 + 54 * pct / 100, MetaService.points])
	MetaService.reset_all()
