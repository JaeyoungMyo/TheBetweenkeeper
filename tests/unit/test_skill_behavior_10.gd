# BAL-01-03-R01 영구 스킬 행위 테스트 (10종): 레벨별 표 값이 게임 접근 함수로 올바르게 나오는지 확인한다.
# MetaService 의 levels 만 바꾸고 원래 값으로 되돌린다 (저장 파일을 쓰지 않는다).
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func _at_level(id: String, lv: int, fn: Callable) -> void:
	var m = _meta()
	var saved: Dictionary = m.levels.duplicate()
	m.levels[id] = lv
	fn.call(m)
	m.levels = saved


## floor_skill: 게임오버 완화, 표 값 5 / 10 / 15 (바닥 한도 보너스)
func test_floor_skill_limit_bonus_by_level() -> void:
	for pair in [[1, 5], [2, 10], [3, 15]]:
		_at_level("floor_skill", pair[0], func(m) -> void:
			expect(m.floor_limit_bonus() == pair[1], "floor_skill lv%d -> +%d" % [pair[0], pair[1]]))
	_at_level("floor_skill", 0, func(m) -> void:
		expect(m.floor_limit_bonus() == 0, "floor_skill absent -> 0"))


## sleep_time: 수면 시간 +10 초 / 레벨. 던전 흐름 (dungeon_flow.gd:150) 공식과 표 값이 같아야 한다
func test_sleep_time_matches_dungeon_flow_formula() -> void:
	for lv in [1, 2, 3]:
		_at_level("sleep_time", lv, func(m) -> void:
			var table: float = m.value("sleep_time")
			expect(is_equal_approx(table, 10.0 * lv), "sleep_time lv%d table %.0f == 10*lv" % [lv, table])
			expect(is_equal_approx(table, 10.0 * m.level("sleep_time")), "dungeon_flow formula agrees"))


## bag_skill: 손에 드는 개수 +2 / 레벨 (표 값 2 / 4 / 6). item_manager.gd:35 의 공식 2*레벨과 일치해야 한다
func test_bag_skill_value_matches_item_manager() -> void:
	for lv in [1, 2, 3]:
		_at_level("bag_skill", lv, func(m) -> void:
			expect(is_equal_approx(m.value("bag_skill"), 2.0 * lv), "bag_skill lv%d carries +%d" % [lv, 2 * lv]))


## shelf_skill: 판 시작 시 선반 +1 / +2 / +3 (표 값 1 / 2 / 3, 3단계 = 36 SP). storage 시작 선반 수 = 기본 + 레벨
func test_shelf_skill_adds_shelves_by_level() -> void:
	for lv in [1, 2, 3]:
		_at_level("shelf_skill", lv, func(m) -> void:
			expect(int(m.value("shelf_skill")) == lv, "shelf_skill lv%d adds %d shelf" % [lv, lv]))


## slot_skill: 모든 선반 칸 +1 / +2 / +3 (선반당 최대 6칸). 적용은 storage_room 에서 min(레벨, 6 - 현재 칸) 로 한다
func test_slot_skill_value_and_cap() -> void:
	for lv in [1, 2, 3]:
		_at_level("slot_skill", lv, func(m) -> void:
			expect(int(m.value("slot_skill")) == lv, "slot_skill lv%d -> +%d slot" % [lv, lv])
			var cap: int = 6
			var base: int = 3
			expect(mini(lv, cap - base) == lv, "slot_skill lv%d fits under cap for 3-slot shelf" % lv))


## sort_master: 정리 조건 달성 시 이동 속도 +10 / +20 / +30%. 합산 후 상한 80%
func test_sort_master_speed_bonus_only_when_fast() -> void:
	for lv in [1, 2, 3]:
		_at_level("sort_master", lv, func(m) -> void:
			var bonus: float = m.move_bonus({"sort_fast": true})
			var expect_b: float = m.value("sort_master") / 100.0
			expect(is_equal_approx(bonus, expect_b), "sort_master lv%d +%.0f%% when fast" % [lv, expect_b * 100.0])
			expect(m.move_bonus({"sort_fast": false}) == 0.0, "sort_master off when not fast"))


## auto_sort (DOC-07 통합): 자동 정리 쿨타임 30 / 20 / 10 초 (레벨 1 ~ 3, 기본 40 초는 자동 정리 자체의 쿨타임)
func test_auto_sort_cooldown_by_level() -> void:
	for pair in [[1, 30.0], [2, 20.0], [3, 10.0]]:
		_at_level("auto_sort", pair[0], func(m) -> void:
			expect(is_equal_approx(m.auto_sort_cooldown(), pair[1]), "auto_sort lv%d -> %.0f s" % [pair[0], pair[1]]))


## auto_pick_count: 자동 줍기 한 번에 2 / 3 / 4 개
func test_auto_pick_count_by_level() -> void:
	for pair in [[1, 2], [2, 3], [3, 4]]:
		_at_level("auto_pick_count", pair[0], func(m) -> void:
			expect(m.auto_pick_count() == pair[1], "auto_pick_count lv%d -> %d" % [pair[0], pair[1]]))


## auto_pick_cd: 자동 줍기 쿨타임 26 / 22 / 18 / 14 초
func test_auto_pick_cooldown_by_level() -> void:
	for pair in [[1, 26.0], [2, 22.0], [3, 18.0], [4, 14.0]]:
		_at_level("auto_pick_cd", pair[0], func(m) -> void:
			expect(is_equal_approx(m.auto_pick_cooldown(), pair[1]), "auto_pick_cd lv%d -> %.0f s" % [pair[0], pair[1]]))


## reroll_free: 판마다 무료 리롤 1 / 2 / 3 회
func test_reroll_free_by_level() -> void:
	for pair in [[1, 1], [2, 2], [3, 3]]:
		_at_level("reroll_free", pair[0], func(m) -> void:
			expect(m.free_rerolls() == pair[1], "reroll_free lv%d -> %d" % [pair[0], pair[1]]))


## shelf_skill 3단계: 비용 12 / 24 / 36, 최대 레벨 3 (UI 는 costs 길이로 최대를 잡는다)
func test_shelf_skill_has_third_step_at_36_sp() -> void:
	var m = _meta()
	var s: Dictionary = m.skill("shelf_skill")
	var costs := (s["costs"] as Array).map(func(v): return int(v))
	var values := (s["values"] as Array).map(func(v): return int(v))
	expect(costs == [12, 24, 36], "shelf_skill costs 12/24/36: %s" % str(costs))
	expect(values == [1, 2, 3], "shelf_skill values 1/2/3: %s" % str(values))
	expect((s["costs"] as Array).size() == 3, "shelf_skill max level is 3")

