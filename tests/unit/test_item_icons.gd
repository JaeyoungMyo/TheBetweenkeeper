# 아이템 46종 (ITEM-ASSET-01-STEP05): 원본 규격 · 분류 수 · 모든 아이템이 같은 표시 영역과 고정 판정을 쓰는지
extends TestBase

const COUNTS := {"무기": 7, "방어구": 6, "장신구": 3, "음식": 4, "물약": 3, "광물": 6, "자연물": 3, "전리품": 13, "주문서": 1}


func _all() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://data/items"):
		if f.ends_with(".tres"):
			out.append([f.trim_suffix(".tres"), load("res://data/items/" + f)])
	return out


func test_catalog_has_46_unique_items_with_full_canvas_art() -> void:
	var counts := {}
	var paths := {}
	for row in _all():
		var data: ItemData = row[1]
		expect(data.item_id == row[0], "%s id equals its file name" % row[0])
		counts[data.category] = int(counts.get(data.category, 0)) + 1
		var tex := data.icon()
		expect(tex != null and tex.get_size() == Vector2(256, 256), "%s art is the 256x256 canvas" % row[0])
		if tex == null:
			continue
		expect(not paths.has(tex.resource_path), "%s has its own art" % row[0])
		paths[tex.resource_path] = true
		var img := tex.get_image()
		expect(img.has_mipmaps(), "%s art has mipmaps for small display" % row[0])
		expect(img.detect_alpha() != Image.ALPHA_NONE and img.get_pixel(0, 0).a == 0.0, "%s keeps transparency" % row[0])
	expect(counts == COUNTS, "category counts: %s" % str(counts))


func test_every_item_uses_the_same_display_and_hit_area() -> void:
	# 판정 경계: 표시 20px + 여유 2px. 투명 여백이 큰 회복약 (소) 도 큰 회복약 (대) 와 같다
	var half := ItemView.SIZE / 2 + Vector2(2, 2)
	var tree: SceneTree = Engine.get_main_loop()
	for row in _all():
		var item := ItemInstance.new(1, row[1], 0)
		item.world_position = Vector2(100, 100)
		var v := ItemView.new()
		v.setup(item)
		tree.root.add_child(v)
		v.position = item.world_position
		var sprite: Sprite2D = null
		for c in v.get_children():
			if c is Sprite2D:
				sprite = c
		expect(sprite != null and (sprite.texture.get_size() * sprite.scale).is_equal_approx(ItemView.SIZE) and sprite.offset == Vector2.ZERO and sprite.centered, "%s drawn as the whole canvas, 20x20, centred" % row[0])
		expect(v.hit(Vector2(100, 100) + Vector2(half.x - 0.1, 0)) and v.hit(Vector2(100, 100) - Vector2(0, half.y - 0.1)), "%s hit just inside the edge" % row[0])
		expect(not v.hit(Vector2(100, 100) + Vector2(half.x + 0.1, 0)) and not v.hit(Vector2(100, 100) - Vector2(0, half.y + 0.1)), "%s missed just outside the edge" % row[0])
		item.state = ItemInstance.State.INCOMING
		var r := StorageService.pickup_range()
		expect(StorageService.can_pick_up(item, Vector2(100 + r - 0.1, 100), true) and not StorageService.can_pick_up(item, Vector2(100 + r + 0.1, 100), true), "%s same pickup distance" % row[0])
		v.free()


func test_shelf_and_bag_layout_ignores_the_art() -> void:
	var small: Texture2D = load("res://data/items/potion_hp.tres").icon()
	var large: Texture2D = load("res://data/items/potion_hp_l.tres").icon()
	for slot in 6:
		for n in range(1, 7):
			var a: Array = []
			var b: Array = []
			for i in n:
				a.append(small)
				b.append(large)
			expect(StorageFacility.floor_layout(slot, a) == StorageFacility.floor_layout(slot, b), "map shelf slot %d x%d same area" % [slot, n])
			expect(StorageFacility.grid_layout(slot, a) == StorageFacility.grid_layout(slot, b), "shelf window slot %d x%d same area" % [slot, n])
