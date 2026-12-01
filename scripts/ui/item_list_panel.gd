# 들고 있는 아이템 목록, 상시 표시 (FR-02). 마우스 없이 보기만 한다.
class_name ItemListPanel
extends PanelContainer

var _box := VBoxContainer.new()


func _ready() -> void:
	# 내용에 맞춰 줄어든다 (빈 목록일 때 큰 빈 상자가 보이지 않도록)
	custom_minimum_size = Vector2(200, 0)
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.12, 0.12, 0.16, 0.88)
	box_style.set_corner_radius_all(6)
	box_style.content_margin_left = 10
	box_style.content_margin_right = 10
	box_style.content_margin_top = 8
	box_style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", box_style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)


func refresh(items: Array, capacity: int) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var title := Label.new()
	title.text = "아이템 목록 (%d / %d)" % [items.size(), capacity]
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(title)
	if items.is_empty():
		var empty := Label.new()
		empty.text = "아이템 없음"
		empty.modulate = Color(1, 1, 1, 0.55)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(empty)
	for item in items:
		_box.add_child(make_entry(item))
	# 가방 확장은 상점(C)에서만 살 수 있다 (목록에는 버튼을 두지 않는다)


static func describe(items: Array) -> String:
	var lines := []
	for it: ItemInstance in items:
		lines.append("%s (무게 %d)" % [it.data.display_name, it.weight()])
	return "
".join(lines)


static func make_entry(item: ItemInstance) -> Button:
	var b := Button.new()
	b.name = "item-entry-%d" % item.instance_id
	b.text = "%s (무게 %d)" % [item.data.display_name, item.weight()]
	b.icon = item.data.icon()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	return b
