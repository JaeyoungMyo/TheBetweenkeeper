# PLAY-FIX-01-P01: 실제 창고 화면의 주문서 지속 효과 아이콘 (좌측 상단) 툴팁 연결 검증
extends TestBase

var tree: SceneTree


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	return room


func _icons(room) -> Array:
	var out: Array = []
	for line in room.magic_box.get_children():
		out.append(line.get_node("Icon"))
	return out


func test_each_active_effect_icon_has_its_own_tooltip() -> void:
	var room = _room()
	MagicService.clear()
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	MagicService._apply_timed(ScrollEffects.find("bag_light"))
	room._update_magic_label()
	var icons := _icons(room)
	expect(icons.size() == 2, "two active effects -> two icons (got %d)" % icons.size())
	var tips: Array = icons.map(func(i: Control) -> String: return i.tooltip_text)
	expect(tips.has("질풍\n30초 동안 이동 속도 2배"), "speed tooltip present (got %s)" % str(tips))
	expect(tips.has("가벼운 짐\n30초 동안 보자기 칸 +3"), "bag tooltip present (got %s)" % str(tips))
	for i: Control in icons:
		expect(i.mouse_filter == Control.MOUSE_FILTER_PASS, "icon passes clicks through")
	MagicService.clear()
	room._update_magic_label()
	await tree.process_frame  # queue_free 된 아이콘은 프레임 끝에 사라진다
	expect(_icons(room).is_empty(), "icons removed when effects end (tooltip owner gone)")
	room.queue_free()
