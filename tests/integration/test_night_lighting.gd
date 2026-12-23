# 야간 조명 회귀 (CAMP-ATMOSPHERE-01 STEP05 DEF-01 · 02 · 04): 포탈 층 순서 · 포탈 밝기 유지 · 이어하기 뒤 선반 조명 · 외곽선 밝기 유지
extends TestBase

var tree: SceneTree


func _room() -> Node:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


## 누적 z (z_as_relative)
func _z(n: Node) -> int:
	var z := 0
	while n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z


## a 가 b 위에 그려지는가 (같은 캔버스: z 가 크거나, 같으면 트리 순서가 뒤)
func _above(a: Node, b: Node) -> bool:
	if _z(a) != _z(b):
		return _z(a) > _z(b)
	return a.is_greater_than(b)


func test_def02_keeper_is_drawn_above_the_delivery_zone() -> void:
	var room = _room()
	await tree.process_frame
	var ui: DungeonUi = room.find_child("DungeonUi", true, false)
	expect(_above(room.player, ui._zone_floor), "keeper is drawn above the delivery zone floor")
	expect(_above(room.night, room.player), "night cover is still drawn above the keeper")
	room.free()


func test_def01_last_request_gold_portal_is_drawn_above_the_delivery_zone() -> void:
	var room = _room()
	await tree.process_frame
	var ui: DungeonUi = room.find_child("DungeonUi", true, false)
	room.enter_last_request()
	await tree.process_frame
	expect(room.last_request._pod != null and room.last_request._pod.visible, "gold portal exists")
	expect(_above(room.last_request._pod, ui._zone_floor), "gold portal is not hidden by the delivery zone floor")
	# P07 (PLAY-FIX-04): 일반 전달 영역 그림은 마지막 요청 동안 숨고, 끄면 돌아온다
	expect(not ui._zone_floor.visible and not ui._zone_glow.visible, "normal delivery art is hidden around the gold portal")
	# P07-R01: 황금 포탈은 일반 열림 포탈과 같은 사각형에 그리고, 판정 영역은 전달 영역 그대로다
	var pod := room.last_request._pod as Sprite2D
	var open_rect := WorldView.zone_floor_rect(ui.ZONE_OPEN_TEX.get_size())
	expect(pod.position.is_equal_approx(open_rect.position) and (pod.texture.get_size() * pod.scale).is_equal_approx(open_rect.size), "gold portal is drawn at the normal open portal size and center")
	expect(room.last_request.pod_rect() == WorldView.delivery_zone(), "judgement rect is unchanged")
	# P07-R02: 금빛 번짐은 바닥 위, 관리인 아래에 그려진다
	var floor_art: Node = room.world.get_child(1)
	expect(_above(room.last_request._glow, floor_art) and _above(room.player, room.last_request._glow), "gold glow is above the floor and below the keeper")
	room.exit_last_request()
	expect(ui._zone_floor.visible, "normal delivery art returns")
	room.free()


func test_delivery_zone_is_cut_out_of_the_night_cover_in_both_states() -> void:
	var room = _room()
	await tree.process_frame
	var ui: DungeonUi = room.find_child("DungeonUi", true, false)
	for open in [true, false]:
		ui._set_zone_floor(open)
		expect(ui._zone_cutout.texture == ui._zone_floor.texture, "cutout uses the shown picture (open=%s)" % open)
		expect(ui._zone_cutout.position.is_equal_approx(ui._zone_floor.position) and ui._zone_cutout.size.is_equal_approx(ui._zone_floor.size), "cutout covers the same rect (open=%s)" % open)
	room.free()


func test_def04_restored_layout_keeps_one_light_per_shelf_at_its_place() -> void:
	var room = _room()
	await tree.process_frame
	while room.shelves.size() < 6:
		room.add_shelf()
	var before: int = room.night._mask_root.get_child_count()
	var rows: Array = room._capture_shelves()
	rows[5]["pos"] = [400.0, 250.0]  # 저장된 위치가 기본 위치와 다른 선반
	for i in 2:
		room.restore_layout(rows)
		await tree.process_frame
	expect(room.night._mask_root.get_child_count() == before, "no leftover light after two restores (%d -> %d)" % [before, room.night._mask_root.get_child_count()])
	expect(room._shelf_lights.size() == 6, "one light per shelf")
	for i in 6:
		expect(is_equal_approx(room._shelf_lights[i].position.x, room.shelves[i].bounds().get_center().x), "light %d sits on its shelf" % i)
	room.free()


func test_outlined_item_keeps_its_brightness_at_night() -> void:
	var room = _room()
	await tree.process_frame
	var item: ItemInstance = room.add_item(load("res://data/items/potion_hp.tres"), Vector2(200, 200), false, true)
	var view: ItemView = room.views[item.instance_id]
	expect(room.outline_layer.rects().is_empty(), "nothing is kept bright without an outline")
	view.set_find_outline(true)
	var got: Array = room.outline_layer.rects()
	expect(got.size() == 1 and (got[0] as Rect2).get_center().is_equal_approx(view.position), "outlined item border is kept bright")
	expect(OutlineLayer.WIDTH >= ItemView.FIND_OUTLINE_WIDTH, "kept border is at least as wide as the outline")
	room.free()
