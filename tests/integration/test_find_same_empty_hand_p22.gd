# PLAY-FIX-01-P22: 마법 1번 (같은 아이템 찾기) 을 빈손으로 누르면 발동하지 않고 쿨타임이 시작되지 않는다.
# 정상 발동 · 진행 중 쿨타임은 그대로 유지한다.
extends TestBase

var tree: SceneTree


func _room():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_test_p22.cfg"
	m.reset_all()
	m.bank(20, randi() + 1)
	MetaService.levels["find_same"] = 1  # 마법 1번 해금 (선행 조건 없이 직접 설정, test_active_skills 와 같은 방식)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _empty_hand() -> void:
	tree.root.get_node("ItemManager").carried_ids.clear()


func test_t01_empty_hand_press_does_not_cast_or_start_cooldown() -> void:
	var room = _room()
	await tree.process_frame
	_empty_hand()
	expect(room._find_cd == 0.0, "no cooldown before the press")
	var ok: bool = room._cast_active_skill("find_same")
	expect(not ok, "empty-hand press is not a successful cast")
	expect(room._find_cd == 0.0, "empty-hand press starts no cooldown (got %.2f)" % room._find_cd)
	room.use_active_skill("find_same")
	expect(room._find_cd == 0.0, "use_active_skill also starts no cooldown")
	room.free()
	MetaService.reset_all()


func test_t02_repeated_empty_hand_presses_are_harmless() -> void:
	var room = _room()
	await tree.process_frame
	_empty_hand()
	for i in 5:
		room.use_active_skill("find_same")
	expect(room._find_cd == 0.0, "5 empty-hand presses leave no cooldown")
	expect(room._find_views.is_empty(), "no highlight created by empty-hand presses")
	room.free()
	MetaService.reset_all()


func test_t03_item_in_hand_still_casts_with_cooldown() -> void:
	var room = _room()
	await tree.process_frame
	room._intake_first_item()
	var im = tree.root.get_node("ItemManager")
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	room.use_active_skill("find_same")
	expect(room._find_cd == MetaService.find_same_cooldown(), "cast with an item in hand starts the cooldown (%.2f)" % room._find_cd)
	room.free()
	MetaService.reset_all()


func test_t04_empty_hand_press_during_cooldown_does_not_reset_or_extend() -> void:
	var room = _room()
	await tree.process_frame
	room._intake_first_item()
	var im = tree.root.get_node("ItemManager")
	var held = room.tutorial_items[0]
	im.try_pick_up(held, held.world_position)
	room.use_active_skill("find_same")
	var before: float = room._find_cd
	expect(before > 0.0, "cooldown running after a real cast")
	_empty_hand()
	room.use_active_skill("find_same")
	expect(room._find_cd == before, "empty-hand press during cooldown keeps it unchanged (%.2f -> %.2f)" % [before, room._find_cd])
	room.free()
	MetaService.reset_all()


func test_t05_item_obtained_after_empty_press_can_be_used_right_away() -> void:
	var room = _room()
	await tree.process_frame
	room._intake_first_item()
	var im = tree.root.get_node("ItemManager")
	var held = room.tutorial_items[0]
	_empty_hand()
	room.use_active_skill("find_same")
	expect(room._find_cd == 0.0, "empty press left the skill ready")
	im.try_pick_up(held, held.world_position)
	room.use_active_skill("find_same")
	expect(room._find_cd > 0.0, "after picking up, the skill casts and starts cooldown")
	room.free()
	MetaService.reset_all()
