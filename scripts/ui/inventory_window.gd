# E 창 (보자기 창). 왼쪽에 보자기 (주운 아이템 아이콘), 오른쪽은 모드에 따라 맵 · 선반 · 전달구역 (INV-03 ~ 05)
# 2단계: 창 골격과 보자기 모드. 선반 모드의 오른쪽은 아직 옛 선반 패널을 함께 띄운다 (4단계에서 교체)
class_name InventoryWindow
extends Control

const PANEL_RECT := Rect2(16, 80, 400, 480)  # 화면 왼쪽 (설계 해상도 1280 x 720)
const ZONE_RECT := Rect2(864, 80, 400, 480)  # 전달 모드의 오른쪽 자리 (5단계에서 포탈로 채운다)
const SLOT_SIZE := Vector2(64, 64)
const COLUMNS := 5

var mode: InventoryMode.Mode = InventoryMode.Mode.BAG
var _title: Label
var _mode_label: Label
var _grid: GridContainer
var _zone_panel: PanelContainer
var _zone_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = "BagPanel"
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	panel.add_theme_stylebox_override("panel", _style(Color(0.16, 0.12, 0.10, 0.94)))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	box.add_child(_title)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	_mode_label = Label.new()
	_mode_label.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_mode_label)
	_zone_panel = PanelContainer.new()
	_zone_panel.name = "ZonePanel"
	_zone_panel.position = ZONE_RECT.position
	_zone_panel.size = ZONE_RECT.size
	_zone_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.10, 0.24, 0.94)))
	_zone_label = Label.new()
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zone_panel.add_child(_zone_label)
	_zone_panel.visible = false
	add_child(_zone_panel)
	visible = false


func _style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func set_mode(m: InventoryMode.Mode, zone_open := false) -> void:
	mode = m
	_zone_panel.visible = m == InventoryMode.Mode.ZONE
	_zone_label.text = "전달구역 포탈\n(%s)" % ("열림" if zone_open else "닫힘")
	match m:
		InventoryMode.Mode.BAG:
			_mode_label.text = "보자기 · E · ESC: 닫기"
		InventoryMode.Mode.SHELF:
			_mode_label.text = "선반 · E · ESC: 닫기"
		InventoryMode.Mode.ZONE:
			_mode_label.text = "전달구역 · E · ESC: 닫기"


## 보자기 칸: 손에 드는 개수만큼 칸을 그리고, 주운 순서대로 아이콘을 놓는다 (INV-04, 05)
func refresh(items: Array, capacity: int) -> void:
	if _grid == null:
		return
	_title.text = "보자기 (%d / %d)" % [items.size(), capacity]
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for i in maxi(capacity, items.size()):
		_grid.add_child(_make_slot(items[i] if i < items.size() else null, i))


func _make_slot(item: ItemInstance, index: int) -> Panel:
	var slot := Panel.new()
	slot.name = "BagSlot%d" % index
	slot.custom_minimum_size = SLOT_SIZE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.28, 0.22, 0.17)
	st.set_corner_radius_all(6)
	slot.add_theme_stylebox_override("panel", st)
	if item == null:
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 빈 칸은 툴팁 없음
		return slot
	slot.tooltip_text = item.data.display_name  # 아이템 위에 올리면 이름만 (INV-05)
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	slot.set_meta("item_id", item.instance_id)
	var icon := TextureRect.new()
	icon.texture = item.data.icon()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(8, 8)
	icon.size = SLOT_SIZE - Vector2(16, 16)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	return slot


## 보자기 칸에 보이는 아이템 id (주운 순서). 테스트와 이후 드래그 단계에서 쓴다
func shown_item_ids() -> Array:
	var out := []
	for c in _grid.get_children():
		if c.has_meta("item_id"):
			out.append(c.get_meta("item_id"))
	return out


func slot_count() -> int:
	return _grid.get_child_count()


func _exit_tree() -> void:
	KeyboardOnly.inventory_open = false  # 방이 사라지면 마우스 허용도 끈다
