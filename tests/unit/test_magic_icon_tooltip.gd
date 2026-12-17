# PLAY-FIX-01-P01: 좌측 상단 주문서 지속 효과 아이콘 마우스오버 툴팁 (이름 · 적용 효과, 아이콘별 개별)
extends TestBase


func test_every_effect_has_name_and_effect_text() -> void:
	for e in ScrollEffects.EFFECTS:
		var id := str(e["id"])
		expect(MagicIcon.tooltip_name(id) == str(e["name"]), "name matches data: %s" % id)
		expect(MagicIcon.tooltip_effect(id) != "", "effect text exists: %s" % id)


func test_set_state_sets_name_and_effect_as_tooltip() -> void:
	var icon := MagicIcon.new()
	icon.set_state(1.0, true, "speed_x2")
	expect(icon.tooltip_text == "질풍\n30초 동안 이동 속도 2배", "tooltip (got '%s')" % icon.tooltip_text)
	icon.free()


func test_bad_effect_tooltip_is_marked_and_text_is_correct() -> void:
	var icon := MagicIcon.new()
	icon.set_state(0.5, false, "slow_pickup")
	expect(icon.tooltip_text == "무거운 손\n20초 동안 줍기 범위 절반 (나쁜 효과)", "bad tooltip (got '%s')" % icon.tooltip_text)
	icon.free()


func test_unknown_or_empty_id_has_no_tooltip() -> void:
	var icon := MagicIcon.new()
	icon.set_state(1.0, true, "")
	expect(icon.tooltip_text == "", "empty id: no tooltip")
	icon.set_state(1.0, true, "no_such_effect")
	expect(icon.tooltip_text == "\n", "unknown id: no name/effect (got '%s')" % icon.tooltip_text)
	icon.free()


func test_tooltip_follows_the_icon_not_the_shared_data() -> void:
	# 복수 아이콘: 각자 자기 효과 툴팁만 가진다
	var a := MagicIcon.new()
	var b := MagicIcon.new()
	a.set_state(1.0, true, "speed_x2")
	b.set_state(0.3, true, "bag_light")
	expect(a.tooltip_text.begins_with("질풍"), "icon a keeps its own effect")
	expect(b.tooltip_text.begins_with("가벼운 짐"), "icon b keeps its own effect")
	# 효과가 바뀌면 툴팁도 따라 바뀐다 (효과 종료 후 행 재사용 대비)
	a.set_state(0.9, true, "pickup_range_x2")
	expect(a.tooltip_text.begins_with("날쌘 손"), "tooltip updates when effect changes")
	a.free()
	b.free()


func test_icon_passes_mouse_clicks_through() -> void:
	# 입력 방해 방지: 호버는 받되 STOP 으로 막지 않는다 (클릭은 아래 맵으로 간다)
	var icon := MagicIcon.new()
	expect(icon.mouse_filter == Control.MOUSE_FILTER_PASS, "mouse_filter PASS (got %d)" % icon.mouse_filter)
	icon.free()


func test_custom_tooltip_has_name_line_then_effect_line() -> void:
	var icon := MagicIcon.new()
	icon.set_state(1.0, true, "floor_clear")
	var tip = icon._make_custom_tooltip(icon.tooltip_text)
	var labels: Array = []
	for child in tip.get_child(0).get_children():
		labels.append(child.text)
	expect(labels == ["정리", "바닥 아이템을 선반에 정리한다"], "tooltip lines (got %s)" % str(labels))
	tip.free()
	icon.free()


func test_effect_data_unchanged_by_tooltip_work() -> void:
	# 효과 수치 · 지속시간 · 획득 조건은 바꾸지 않는다 (제한 사항)
	var speed := ScrollEffects.find("speed_x2")
	expect(float(speed["mul"]) == 2.0 and float(speed["seconds"]) == 30.0, "speed_x2 values unchanged")
	var pickup := ScrollEffects.find("pickup_range_x2")
	expect(float(pickup["mul"]) == 2.0 and float(pickup["seconds"]) == 20.0, "pickup_range_x2 values unchanged")
	expect(ScrollEffects.SCROLL_CHANCE == 0.015, "scroll chance unchanged")
