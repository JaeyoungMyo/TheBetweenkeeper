# INTEGRATED-QA-01 AUTO-01 (A-1): 던전 데이터 내부 일관성 (불변 조건만 검사)
# 기대 수치 (긴급 수량 · 제한 시간 · 보관 수량) 는 판단 보류 상태이므로 여기서 고정하지 않는다.
extends TestBase


func _dungeons() -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/dungeons/dungeons.json"))
	return parsed if parsed is Array else []


func test_ten_dungeons_numbered_in_order() -> void:
	var ds := _dungeons()
	expect(ds.size() == 10, "10 dungeons")
	for i in ds.size():
		expect(int(ds[i]["no"]) == i + 1, "dungeon %d numbered %d" % [i + 1, int(ds[i]["no"])])


func test_battle_and_intake_ranges_are_ordered() -> void:
	for d in _dungeons():
		var no := int(d["no"])
		expect(int(d["battle_min"]) <= int(d["battle_max"]), "dungeon %d battle min <= max" % no)
		expect(int(d["intake_min"]) <= int(d["intake_max"]), "dungeon %d intake min <= max" % no)
		expect(int(d["battle_min"]) >= 1, "dungeon %d has at least one battle" % no)


func test_quest_quantity_never_decreases_with_depth() -> void:
	var prev := -1
	for d in _dungeons():
		var q := int(d["quest_quantity"])
		expect(q >= prev, "dungeon %d quest quantity %d >= previous %d" % [int(d["no"]), q, prev])
		prev = q


func test_quest_time_limit_never_increases_with_depth() -> void:
	var prev := 1 << 30
	for d in _dungeons():
		var t := int(d["quest_time_limit_sec"])
		expect(t > 0, "dungeon %d time limit positive" % int(d["no"]))
		expect(t <= prev, "dungeon %d time limit %d <= previous %d" % [int(d["no"]), t, prev])
		prev = t


func test_dungeon_one_has_fixed_first_battle_intake() -> void:
	var d1: Dictionary = _dungeons()[0]
	expect(d1["fixed_intake_battle1"] is Array and d1["fixed_intake_battle1"].size() > 0, "dungeon 1 fixed first-battle intake is a non-empty list")
