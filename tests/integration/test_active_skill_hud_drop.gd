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
