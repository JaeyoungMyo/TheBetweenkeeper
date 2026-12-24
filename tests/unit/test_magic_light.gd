# 마력 조명 영구 스킬 (CAMP-ATMOSPHERE-01 STEP04-P04): 데이터 · 선행 · SP 차감 · 최대 레벨 · 반경 연결 · 저장 호환
extends TestBase

const ID := "magic_light"


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_skill_data_matches_approved_table() -> void:
	var s: Dictionary = _meta().skill(ID)
	expect(not s.is_empty(), "magic_light is registered in skills.json")
	expect(str(s.get("name", "")) == "마력 조명", "name is 마력 조명")
	expect(str(s.get("requires", "")) == "auto_pick", "prerequisite is auto_pick (V4 tree)")
	var costs: Array = (s["costs"] as Array).map(func(v) -> int: return int(v))
	var values: Array = (s["values"] as Array).map(func(v) -> int: return int(v))
	expect(costs == [4, 8, 16, 32, 64], "costs 4 / 8 / 16 / 32 / 64 SP (total 124)")
	expect(values == [130, 180, 230, 280, 330], "radius per level 130..330 px")
	expect((s["effects"] as Array).size() == 5, "one effect text per level")


func test_radius_table_matches_skill_values() -> void:
	var s: Dictionary = _meta().skill(ID)
	var values: Array = s["values"]
	for lv in range(1, 6):
		expect(is_equal_approx(NightDim.radius_for_level(lv), float(values[lv - 1])), "level %d radius equals skill value" % lv)
	expect(is_equal_approx(NightDim.radius_for_level(0), 90.0), "level 0 is 90px")


func test_purchase_needs_sp_gain_first() -> void:
	var m = _meta()
	var saved_path: String = m.path
	var saved_levels: Dictionary = m.levels.duplicate(true)
	var saved_points: int = m.points
	m.path = "user://meta_magic_test.cfg"
	m.reset_all()
	m.points = 500
	expect(not m.can_upgrade(ID), "locked before sp_gain is bought")
	expect(not m.upgrade(ID), "upgrade refused while locked")
	expect(m.upgrade("sp_gain"), "sp_gain level 1 bought")
	expect(not m.can_upgrade(ID), "still locked: magic light hangs under auto_pick (V4)")
	m.levels["auto_pick"] = 1
	expect(m.can_upgrade(ID), "unlocked after auto_pick level 1")
	m.reset_all()
	m.path = saved_path
	m.levels = saved_levels
	m.points = saved_points


func test_each_level_charges_exact_sp_and_stops_at_max() -> void:
	var m = _meta()
	var saved_path: String = m.path
	var saved_levels: Dictionary = m.levels.duplicate(true)
	var saved_points: int = m.points
	m.path = "user://meta_magic_test.cfg"
	m.reset_all()
	m.points = 1000
	m.levels["sp_gain"] = 1
	m.levels["auto_pick"] = 1
	var costs := [4, 8, 16, 32, 64]
	for i in 5:
		var before: int = m.points
		expect(m.next_cost(ID) == costs[i], "level %d costs %d" % [i + 1, costs[i]])
		expect(m.upgrade(ID), "level %d bought" % (i + 1))
		expect(before - m.points == costs[i], "level %d deducts %d SP (got %d)" % [i + 1, costs[i], before - m.points])
	expect(m.level(ID) == 5, "max level 5")
	expect(m.next_cost(ID) == -1 and not m.can_upgrade(ID), "no purchase above level 5")
	expect(m.points == 1000 - 124, "total charged 124 SP")
	m.reset_all()
	m.path = saved_path
	m.levels = saved_levels
	m.points = saved_points


func test_not_enough_sp_blocks_purchase() -> void:
	var m = _meta()
	var saved_path: String = m.path
	var saved_levels: Dictionary = m.levels.duplicate(true)
	var saved_points: int = m.points
	m.path = "user://meta_magic_test.cfg"
	m.reset_all()
	m.levels["sp_gain"] = 1
	m.levels["auto_pick"] = 1
	m.points = 3
	expect(not m.can_upgrade(ID) and not m.upgrade(ID), "3 SP is not enough for level 1 (4 SP)")
	expect(m.level(ID) == 0 and m.points == 3, "failed purchase changes nothing")
	m.reset_all()
	m.path = saved_path
	m.levels = saved_levels
	m.points = saved_points


func test_radius_follows_bought_level_and_old_save_reads_zero() -> void:
	var m = _meta()
	var saved_path: String = m.path
	var saved_levels: Dictionary = m.levels.duplicate(true)
	var saved_points: int = m.points
	m.path = "user://meta_magic_test.cfg"
	m.reset_all()
	m.levels["sp_gain"] = 1
	m.levels["auto_pick"] = 1
	m.points = 500
	expect(is_equal_approx(NightDim.player_radius_px(), 90.0), "no purchase: 90px")
	m.upgrade(ID)
	m.upgrade(ID)
	expect(is_equal_approx(NightDim.player_radius_px(), 180.0), "level 2 gives 180px")
	# 신규 스킬이 없던 예전 저장: 키가 없으면 레벨 0
	m.levels = {"sp_gain": 1, "auto_pick": 1}
	expect(m.level(ID) == 0 and is_equal_approx(NightDim.player_radius_px(), 90.0), "old save without the key reads level 0")
	m.reset_all()
	m.path = saved_path
	m.levels = saved_levels
	m.points = saved_points


func test_purchase_survives_reload() -> void:
	var m = _meta()
	var saved_path: String = m.path
	var saved_levels: Dictionary = m.levels.duplicate(true)
	var saved_points: int = m.points
	m.path = "user://meta_magic_test.cfg"
	m.reset_all()
	m.levels["sp_gain"] = 1
	m.levels["auto_pick"] = 1
	m.points = 500
	m.upgrade(ID)
	m.upgrade(ID)
	m.upgrade(ID)
	m.levels = {}
	m.points = 0
	m.load_meta()
	expect(m.level(ID) == 3 and m.points == 500 - (4 + 8 + 16), "level 3 and remaining 472 SP survive reload (got level %d, points %d)" % [m.level(ID), m.points])
	m.reset_all()
	m.path = saved_path
	m.levels = saved_levels
	m.points = saved_points
