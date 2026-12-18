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


## PLAY-FIX-01-P01-R01: 증강 제안 화면이 열리면 주문서 툴팁을 끄고, 닫히면 다시 켠다
func test_tooltips_off_while_augment_screen_open_and_back_on_after() -> void:
	var room = _room()
	MagicService.clear()
	MagicService._apply_timed(ScrollEffects.find("speed_x2"))
	room._update_magic_label()
	var icon: MagicIcon = _icons(room)[0]
	expect(icon.tooltip_text != "" and icon.tip_enabled, "tooltip on before the augment screen")
	room.growth.open()
	expect(icon.tooltip_text == "" and not icon.tip_enabled, "tooltip off while the augment screen is open")
	expect(icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "icon ignores mouse while augment screen is open")
	expect(icon.visible, "icon stays visible (only its tooltip is off)")
	room.growth.close()
	expect(icon.tooltip_text != "" and icon.tip_enabled, "tooltip back on after the augment screen closes")
	expect(icon.mouse_filter == Control.MOUSE_FILTER_PASS, "icon takes hover again after close")
	MagicService.clear()
	room.queue_free()
