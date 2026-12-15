# BAL-01-03-R01 칸 스킬 적용 확인 (storage_room.gd add_shelf 루프 `mini(skill_slots(), 6 - slot_count)`).
# 헬퍼 tests/support/storage_test_helpers.gd 로 실제 add_shelf 경로를 호출한다. 기본 선반 칸 3 + 레벨, 최대 6칸.
extends TestBase

const H := preload("res://tests/support/storage_test_helpers.gd")


func _with_slot_level(lv: int, fn: Callable) -> void:
	var m = Engine.get_main_loop().root.get_node("MetaService")
	var saved: Dictionary = m.levels.duplicate()
	m.levels["slot_skill"] = lv
	var snap: Dictionary = H.snapshot_globals()
	var room = H.new_room()
	fn.call(room)
	H.free_room(room)
	H.restore_globals(snap)
	m.levels = saved


## 칸 스킬 레벨별 선반 칸: 기본 3 + 레벨 (1 → 4, 2 → 5, 3 → 6)
func test_slot_skill_adds_slots_per_level() -> void:
	for pair in [[0, 3], [1, 4], [2, 5], [3, 6]]:
		_with_slot_level(pair[0], func(room) -> void:
			var shelf = H.add_one_shelf(room)
			expect(shelf.state.slot_count == pair[1], "slot_skill lv%d -> %d slots" % [pair[0], pair[1]]))


## 최대 레벨 (3) 에서도 선반당 6칸을 넘지 않는다. 여러 선반을 추가해도 같다
func test_slot_skill_never_exceeds_six_per_shelf() -> void:
	_with_slot_level(3, func(room) -> void:
		for i in 3:
			var shelf = H.add_one_shelf(room)
			expect(shelf.state.slot_count <= 6, "shelf %d has %d slots (<= 6)" % [i + 1, shelf.state.slot_count]))
