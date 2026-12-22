# 자동 아이템 낙하 전용 영역 (ITEM-DROP-AREA-01). 바닥 페이드 안쪽에만 자동 낙하하고, 수동 배치 영역은 그대로인지 확인
extends TestBase


func _im():
	return Engine.get_main_loop().root.get_node("ItemManager")


const STACK_TEST_ITEM := "potion_hp"


func _half() -> float:
	var im = _im()
	return im.ITEM_HALF + im.ITEM_OUTLINE_PAD


func _zone() -> Rect2:
	return WorldView.auto_drop_zone(_half())


## 경계 포함 판정 (Rect2.has_point 는 오른쪽 · 아래 끝을 제외한다. 벽에 붙은 클램프 값은 끝과 같을 수 있다)
func _inside(r: Rect2, p: Vector2) -> bool:
	return p.x >= r.position.x - 0.001 and p.x <= r.end.x + 0.001 and p.y >= r.position.y - 0.001 and p.y <= r.end.y + 0.001


func _fade_w() -> float:
	return StorageFloor.FADE_SCREEN_PX / WorldView.zoom()


func test_zone_is_inside_play_floor() -> void:
	var z := _zone()
	var p := WorldView.play_floor()
	expect(z.has_area(), "auto drop zone has area")
	expect(z.position.x >= p.position.x and z.end.x <= p.end.x, "zone stays inside play floor horizontally")
	expect(z.position.y >= p.position.y and z.end.y <= p.end.y, "zone stays inside play floor vertically")


func test_left_right_bottom_keep_body_out_of_fade() -> void:
	# 아이템 본체 (중심 ± 반지름 + 외곽선) 가 페이드 폭 바깥에 있어야 한다
	var z := _zone()
	var f := WorldView.floor_area()
	var fw := _fade_w()
	var h := _half()
	expect(z.position.x - h >= f.position.x + fw - 0.001, "left: body clear of fade band")
	expect(z.end.x + h <= f.end.x - fw + 0.001, "right: body clear of fade band")
	expect(z.end.y + h <= f.end.y - fw + 0.001, "bottom: body clear of fade band")


func test_top_is_not_shrunk_beyond_play_floor() -> void:
	# 상단은 페이드가 걸치지 않으므로 기존 바닥 한계 (아이템 반지름 안쪽) 를 그대로 쓴다
	var z := _zone()
	var p := WorldView.play_floor()
	expect(absf(z.position.y - (p.position.y + _half())) < 0.001, "top edge equals play floor top plus half")


func test_zone_shrinks_only_on_fading_sides() -> void:
	# 축소 폭이 실제 페이드 경계 근거와 맞는지: 좌 · 우 · 하만 줄어든다
	var z := _zone()
	var p := WorldView.play_floor()
	expect(z.position.x > p.position.x + _half() + 1.0, "left shrinks (fade present)")
	expect(z.end.x < p.end.x - _half() - 1.0, "right shrinks (fade present)")
	expect(z.end.y < p.end.y - _half() - 1.0, "bottom shrinks (fade present)")


func test_auto_drop_position_stays_in_zone_over_1000_samples() -> void:
	# 고정 시드로 1,000회: 입고 자리 (intake_areas) 와 바닥 전체의 임의 좌표 모두 자동 낙하 영역 안에 떨어져야 한다
	var im = _im()
	var saved_bounds: Rect2 = im.auto_drop_bounds
	var saved_floor: Rect2 = im.floor_bounds
	var saved_items: Dictionary = im.items
	im.items = {}
	im.floor_bounds = WorldView.play_floor()
	im.auto_drop_bounds = _zone()
	var z := _zone()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var outside := 0
	var failed := 0
	var p := WorldView.play_floor()
	for i in 1000:
		var raw: Vector2
		if i % 2 == 0:
			raw = Vector2(rng.randf_range(p.position.x, p.end.x), rng.randf_range(p.position.y, p.end.y))
		else:
			var areas: Array = WorldView.intake_areas()
			var r: Rect2 = areas[i % areas.size()]
			raw = Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		var out: Vector2 = im.auto_drop_position(raw)
		if not _inside(z, out):
			outside += 1
		if out == Vector2.INF:
			failed += 1
	expect(outside == 0, "auto drop positions outside zone = %d (expected 0)" % outside)
	expect(failed == 0, "invalid positions = %d" % failed)
	im.auto_drop_bounds = saved_bounds
	im.floor_bounds = saved_floor
	im.items = saved_items


func test_auto_drop_stack_fallback_respects_zone() -> void:
	# 한 칸에 10개가 쌓였을 때의 탐색 (FloorRules.resolve) 도 자동 낙하 영역 안쪽 중심으로 간다
	var im = _im()
	var saved_bounds: Rect2 = im.auto_drop_bounds
	var saved_items: Dictionary = im.items
	im.items = {}
	im.auto_drop_bounds = _zone()
	var z := _zone()
	var center := Vector2(z.end.x - 2.0, z.end.y - 2.0)
	var cell := FloorRules.cell_of(center)
	for i in FloorRules.MAX_STACK:
		var data: ItemData = load("res://data/items/%s.tres" % STACK_TEST_ITEM)
		var item: ItemInstance = im.create_item(data, 0)
		item.state = ItemInstance.State.INCOMING
		item.world_position = Vector2(cell) * FloorRules.CELL + Vector2(1, 1)
	var out: Vector2 = im.auto_drop_position(center)
	expect(_inside(z, out), "stack-full fallback lands inside auto zone: %s" % str(out))
	im.items = saved_items
	im.auto_drop_bounds = saved_bounds


func test_manual_floor_position_keeps_play_floor_bounds() -> void:
	# 수동 배치는 새 영역을 쓰지 않는다: 기존 바닥 한계 (play_floor) 까지 간다
	var im = _im()
	var saved_bounds: Rect2 = im.auto_drop_bounds
	var saved_floor: Rect2 = im.floor_bounds
	var saved_items: Dictionary = im.items
	im.items = {}
	im.floor_bounds = WorldView.play_floor()
	im.auto_drop_bounds = _zone()
	var p := WorldView.play_floor()
	var h: float = im.ITEM_HALF
	var manual: Vector2 = im.floor_position(Vector2(p.end.x + 50.0, p.end.y + 50.0))
	expect(absf(manual.x - (p.end.x - h)) < 0.01, "manual drop keeps play floor right limit")
	expect(absf(manual.y - (p.end.y - h)) < 0.01, "manual drop keeps play floor bottom limit")
	im.items = saved_items
	im.floor_bounds = saved_floor
	im.auto_drop_bounds = saved_bounds


func test_empty_auto_bounds_falls_back_to_floor_position() -> void:
	var im = _im()
	var saved_bounds: Rect2 = im.auto_drop_bounds
	var saved_floor: Rect2 = im.floor_bounds
	var saved_items: Dictionary = im.items
	im.items = {}
	im.floor_bounds = WorldView.play_floor()
	im.auto_drop_bounds = Rect2()
	var pos := Vector2(900, 350)
	expect(im.auto_drop_position(pos) == im.floor_position(pos), "no auto bounds -> same as floor_position")
	im.items = saved_items
	im.floor_bounds = saved_floor
	im.auto_drop_bounds = saved_bounds
