# P05-02 검증: 반복 입고 · 수동 내려놓기 시 액티브 HUD 판 (낙하 금지 영역) 위에 아이템이 떨어지지 않는다.
# 실제 StorageRoom 인스턴스를 만들어 입고 (add_item) 와 수동 내려놓기 (drop_to_floor) 경로를 그대로 쓴다.
extends TestBase

const STORAGE_HELPERS := preload("res://tests/support/storage_test_helpers.gd")
const EGG := "res://data/items/herb.tres"


func _im():
	return Engine.get_main_loop().root.get_node("ItemManager")


## HUD 판 위와 가장자리 (아이템 외곽까지 포함) 에서 떨어뜨릴 기준점들
func _hud_points(guard: Rect2) -> Array:
	var pts: Array = [guard.get_center()]
	for f in [0.1, 0.5, 0.9]:
		pts.append(guard.position + guard.size * Vector2(f, 0.0))
		pts.append(guard.position + guard.size * Vector2(f, 1.0))
		pts.append(guard.position + guard.size * Vector2(0.0, f))
		pts.append(guard.position + guard.size * Vector2(1.0, f))
	return pts


func test_repeated_intake_never_lands_on_hud() -> void:
	var im = _im()
	var snap: Dictionary = STORAGE_HELPERS.snapshot_globals()
	var room = STORAGE_HELPERS.new_room()
	var guard: Rect2 = ActiveSkillBar.drop_guard_rect()
	expect(im.floor_blocked.has(guard), "room registers the HUD guard in floor_blocked")
	var before: int = im.items.size()
	var data = load(EGG)
	var placed: Array = []
	for round_no in 6:
		for p in _hud_points(guard):
			var it: ItemInstance = room.add_item(data, p)
			placed.append(it)
	var bad := 0
	for it in placed:
		if guard.has_point(it.world_position):
			bad += 1
	expect(bad == 0, "repeated intake on HUD points: %d of %d landed inside the guard" % [bad, placed.size()])
	expect(im.items.size() == before + placed.size(), "no item lost or duplicated on intake")
	var ids := {}
	for it in placed:
		ids[it.instance_id] = true
	expect(ids.size() == placed.size(), "each intake creates a distinct item")
	STORAGE_HELPERS.free_room(room)
	STORAGE_HELPERS.restore_globals(snap)


func test_manual_drop_on_hud_goes_off_hud() -> void:
	var im = _im()
	var snap: Dictionary = STORAGE_HELPERS.snapshot_globals()
	var room = STORAGE_HELPERS.new_room()
	var guard: Rect2 = ActiveSkillBar.drop_guard_rect()
	var data = load(EGG)
	var bad := 0
	var dropped: Array = []
	for p in _hud_points(guard):
		for k in 3:
			room.player.position = p  # 발 위치 = 플레이어 기준점 (feet_position 은 발 기준)
			var it: ItemInstance = im.create_item(data, 1)
			im.try_pick_up(it, room.player.feet_position())
			room.drop_to_floor(it.instance_id)
			dropped.append(it)
			if guard.has_point(it.world_position):
				bad += 1
	expect(bad == 0, "manual drop on HUD points: %d landed inside the guard" % bad)
	var lost := 0
	for it in dropped:
		if it.state != ItemInstance.State.INCOMING or im.carried_ids.has(it.instance_id):
			lost += 1
	expect(lost == 0, "manual drop keeps every item on the floor (lost or still carried: %d)" % lost)
	STORAGE_HELPERS.free_room(room)
	STORAGE_HELPERS.restore_globals(snap)


## PLAY-FIX-14: 낙하 금지 영역은 월드 좌표다. 실제로 그려진 스킬 칸 (화면 좌표) 과 아이템 그림이 겹치지 않아야 한다 (보유 스킬 0 · 1 · 5)
func test_items_never_cover_the_drawn_skill_slots() -> void:
	var im = _im()
	var tree: SceneTree = Engine.get_main_loop()
	var meta: Node = tree.root.get_node("MetaService")
	var saved_levels: Dictionary = meta.levels.duplicate()
	var snap: Dictionary = STORAGE_HELPERS.snapshot_globals()
	for owned in [[], ["dash"], ["dash", "find_same", "auto_pick", "auto_sort", "time_stop"]]:
		meta.levels.clear()
		for id in owned:
			meta.levels[id] = 1
		var room = STORAGE_HELPERS.new_room()
		await tree.process_frame
		await tree.process_frame
		var to_screen: Transform2D = room.world.get_global_transform_with_canvas()
		var slots: Array = []
		for entry in ActiveSkillBar.SKILLS:
			var slot: Control = room.skill_bar.slot_of(entry["id"])
			if slot.visible:
				slots.append(slot.get_global_rect())
		expect(slots.size() == owned.size(), "%d owned skills draw %d slots" % [owned.size(), slots.size()])
		var covered: Array = []
		var half := Vector2(im.ITEM_HALF, im.ITEM_HALF)
		var data = load(EGG)
		for r: Rect2 in slots:
			for f in [Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var aim: Vector2 = to_screen.affine_inverse() * (r.position + r.size * f)
				for auto in [false, true]:
					var item: ItemInstance = room.add_item(data, aim, false, auto)
					var drawn: Rect2 = to_screen * Rect2(item.world_position - half, half * 2.0)
					for other: Rect2 in slots:
						if drawn.intersects(other):
							covered.append(item.world_position)
		expect(covered.is_empty(), "%d skills: %d drops cover a slot, e.g. %s" % [owned.size(), covered.size(), str(covered.slice(0, 3))])
		# 영역 밖 바닥은 옮기지 않는다
		var free_spot := Vector2(600, 300)
		expect(room.add_item(data, free_spot).world_position == free_spot, "a drop outside the guard stays where it was")
		STORAGE_HELPERS.free_room(room)
		STORAGE_HELPERS.restore_globals(snap)
	meta.levels = saved_levels
