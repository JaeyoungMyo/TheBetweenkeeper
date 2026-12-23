# 같은 아이템 찾기 외곽선 세분화 케이스 (QA 접수용): 바닥 1개 · 겹침 · 다른 아이템 섞임 · 선반 같은 칸 · 여러 칸 · 혼합
extends TestBase

var tree: SceneTree
const SAME := "res://data/items/%s.tres"
const OTHER := "res://data/items/traveler_bread.tres"


func _room():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_outline_cases.cfg"
	m.reset_all()
	m.bank(20, randi() + 1)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _floor(room, path: String, pos: Vector2):
	return room.add_item(load(path), pos)


func _shelf(room, sh, slot: int, path: String):
	var it = room.add_item(load(path), Vector2(560, 420))
	sh.state.store(slot, it)
	it.state = ItemInstance.State.STORED
	it.facility_id = sh.facility_id
	it.slot_index = slot
	return it


func _start(room, path: String):
	MetaService.upgrade("dash")
	MetaService.upgrade("find_same")
	var im = tree.root.get_node("ItemManager")
	room._intake_first_item()
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	return held


func _floor_count(room) -> int:
	return room._find_views.size()


func _shelf_count(room) -> int:
	var n := 0
	for sh in room.shelves:
		n += sh._find_ids.size()
	return n


# 바닥 케이스
func test_case_F1_floor_one_same_item() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, SAME % "potion_hp", Vector2(560, 420))
	room.find_same()
	expect(_floor_count(room) == 1 and _shelf_count(room) == 0, "F1: 1 floor item outlined (floor %d)" % _floor_count(room))
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_F2_floor_two_separate_same_items() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, SAME % "potion_hp", Vector2(480, 380))
	_floor(room, SAME % "potion_hp", Vector2(640, 460))
	room.find_same()
	expect(_floor_count(room) == 2, "F2: 2 separate floor items outlined (got %d)" % _floor_count(room))
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_F3_floor_two_overlapping_same_items() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, SAME % "potion_hp", Vector2(560, 420))
	_floor(room, SAME % "potion_hp", Vector2(560, 420))
	room.find_same()
	expect(_floor_count(room) == 2, "F3: both overlapping same items outlined (got %d)" % _floor_count(room))
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_F4_floor_same_overlapping_other_kind() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, SAME % "potion_hp", Vector2(560, 420))
	_floor(room, OTHER, Vector2(560, 420))
	room.find_same()
	expect(_floor_count(room) == 1, "F4: only the same kind outlined when overlapping other kind (got %d)" % _floor_count(room))
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


# 선반 케이스
func test_case_S1_shelf_same_slot_two_same_items() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	var sh = room.shelves[0]
	_shelf(room, sh, 0, SAME % "potion_hp")
	_shelf(room, sh, 0, SAME % "potion_hp")
	sh.refresh_look()
	room.find_same()
	expect(sh._find_ids.size() == 2, "S1: 2 same items in one slot outlined (got %d)" % sh._find_ids.size())
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_S2_shelf_same_slot_mixed_with_other() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	var sh = room.shelves[0]
	_shelf(room, sh, 0, SAME % "potion_hp")
	_shelf(room, sh, 0, OTHER)
	sh.refresh_look()
	room.find_same()
	expect(sh._find_ids.size() == 1, "S2: only same kind outlined in a mixed slot (got %d)" % sh._find_ids.size())
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_S3_shelf_same_items_in_several_slots() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	var sh = room.shelves[0]
	_shelf(room, sh, 0, SAME % "potion_hp")
	_shelf(room, sh, 1, SAME % "potion_hp")
	_shelf(room, sh, 2, SAME % "potion_hp")
	sh.refresh_look()
	room.find_same()
	expect(sh._find_ids.size() == 3, "S3: one per slot in three slots outlined (got %d)" % sh._find_ids.size())
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_S4_shelf_same_items_on_two_shelves() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	if room.shelves.size() < 2:
		room.add_shelf()
	_shelf(room, room.shelves[0], 0, SAME % "potion_hp")
	_shelf(room, room.shelves[1], 0, SAME % "potion_hp")
	room.shelves[0].refresh_look()
	room.shelves[1].refresh_look()
	room.find_same()
	expect(_shelf_count(room) == 2, "S4: same items on two shelves outlined (got %d)" % _shelf_count(room))
	room._clear_find_highlight()
	expect(_shelf_count(room) == 0, "S4: all shelf outlines clear")
	room.free()
	MetaService.reset_all()


# 혼합 케이스
func test_case_M1_floor_and_shelf_together() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, SAME % "potion_hp", Vector2(560, 420))
	_shelf(room, room.shelves[0], 0, SAME % "potion_hp")
	room.shelves[0].refresh_look()
	room.find_same()
	expect(_floor_count(room) == 1 and _shelf_count(room) == 1, "M1: floor 1 + shelf 1 both outlined")
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_M2_carried_same_item_not_outlined() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, SAME % "potion_hp", Vector2(560, 420))
	room.find_same()
	expect(not room.shelves[0]._find_ids.has(held.instance_id) and _floor_count(room) == 1, "M2: carried item itself is never outlined")
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()


func test_case_M3_no_match_no_outline() -> void:
	var room = _room()
	await tree.process_frame
	var held = _start(room, SAME % "potion_hp")
	_floor(room, OTHER, Vector2(560, 420))
	_shelf(room, room.shelves[0], 0, OTHER)
	room.shelves[0].refresh_look()
	room.find_same()
	expect(_floor_count(room) == 0 and _shelf_count(room) == 0, "M3: no same kind anywhere -> no outline")
	room._clear_find_highlight()
	room.free()
	MetaService.reset_all()
