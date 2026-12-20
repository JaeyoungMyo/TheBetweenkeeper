# BAL-01-03-R01 화면 쪽 적용 확인: 선반 · 칸 · 바닥 한도 · 무료 리롤이 게임 경로에서 레벨대로 적용되는지.
# MetaService.levels 와 증강 상태는 테스트 뒤 되돌린다. 저장 파일은 쓰지 않는다.
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func _e():
	return Engine.get_main_loop().root.get_node("EconomyManager")


func _d():
	return Engine.get_main_loop().root.get_node("DungeonManager")


func _with_levels(pairs: Dictionary, fn: Callable) -> void:
	var m = _meta()
	var saved: Dictionary = m.levels.duplicate()
	for k in pairs:
		m.levels[k] = pairs[k]
	fn.call()
	m.levels = saved


## shelf_skill: 시작 선반 = 기본 3 + 레벨 (표 값 1 / 2). storage_room.gd 의 _initial_shelf_count 경로
func test_shelf_skill_applies_to_initial_shelf_count() -> void:
	var room_script = load("res://scripts/storage/storage_room.gd")
	for lv in [0, 1, 2, 3]:
		_with_levels({"shelf_skill": lv}, func() -> void:
			var room = room_script.new()
			expect(room._initial_shelf_count() == 3 + lv, "shelf_skill lv%d -> %d shelves" % [lv, 3 + lv])
			room.free()
		)


## slot_skill: 시작 선반 칸 추가 = 레벨 (표 값 1 / 2 / 3). 적용은 storage_room 의 skill_slots()
func test_slot_skill_applies_to_slot_bonus() -> void:
	var room_script = load("res://scripts/storage/storage_room.gd")
	for lv in [1, 2, 3]:
		_with_levels({"slot_skill": lv}, func() -> void:
			var room = room_script.new()
			expect(room.skill_slots() == lv, "slot_skill lv%d -> +%d slot" % [lv, lv])
			room.free()
		)


## floor_skill: 바닥 한도 = 기본 35 + 표 값 (5 / 10 / 15). 증강 기여 0 상태에서 확인
func test_floor_skill_applies_to_floor_limit() -> void:
	var saved_aug: Dictionary = _e().augments.duplicate()
	_e().augments = {}
	for pair in [[0, 35], [1, 40], [2, 45], [3, 50]]:
		_with_levels({"floor_skill": pair[0]}, func() -> void:
			expect(_d().floor_limit() == pair[1], "floor_skill lv%d -> floor limit %d" % [pair[0], pair[1]])
		)
	_e().augments = saved_aug


## reroll_free: 판 시작 (reset_run) 때 무료 리롤 = 표 값 (1 / 2 / 3)
func test_reroll_free_applies_at_run_start() -> void:
	for pair in [[0, 0], [1, 1], [2, 2], [3, 3]]:
		_with_levels({"reroll_free": pair[0]}, func() -> void:
			_e().reset_run()
			expect(_e().free_rerolls == pair[1], "reroll_free lv%d -> %d free at run start" % [pair[0], pair[1]])
		)
