# E 창 (보자기 창). 왼쪽에 보자기 (주운 아이템 아이콘), 오른쪽은 모드에 따라 맵 · 선반 · 전달구역 (INV-03 ~ 05)
# 2단계: 창 골격과 보자기 모드. 선반 모드의 오른쪽은 아직 옛 선반 패널을 함께 띄운다 (4단계에서 교체)
# 3단계: 드래그 앤 드롭 공통. 칸 (ItemSlot) 과 넓은 자리 (DropArea) 는 판정을 이 창의 can_drop · drop 에 맡기고,
#        창은 방 (StorageRoom) 이 넣어 준 accept_check · drop_handler 로 실제 규칙을 부른다
class_name InventoryWindow
extends Control

const PANEL_RECT := Rect2(16, 80, 400, 480)  # 화면 왼쪽 (설계 해상도 1280 x 720)
const ZONE_RECT := Rect2(864, 80, 400, 480)  # 전달 모드의 오른쪽 자리 (5단계에서 포탈로 채운다)
const MAP_RECT := Rect2(432, 0, 848, 720)  # 보자기 모드에서 끌어 놓으면 발 아래에 버리는 오른쪽 맵 자리 (INV-23)
const SLOT_SIZE := Vector2(64, 64)
const COLUMNS := 5

var mode: InventoryMode.Mode = InventoryMode.Mode.BAG
var _title: Label
var _mode_label: Label
var _grid: GridContainer
var _zone_panel: PanelContainer
var _zone_label: Label
var _map_drop: DropArea
var _bag_drop: DropArea
## 고른 아이템 (Ctrl + 클릭, INV-24) 과 그 출처 ("bag" 등)
var _selected: Array = []
var _selected_from := ""
## 방이 넣어 준다. accept_check(target, data) -> bool, drop_handler(target, data) -> {"moved": int, "reason": String}
var accept_check: Callable
var drop_handler: Callable
## 놓지 못한 이유 문구를 띄운다 (방의 show_message)
var message_handler: Callable
## 마지막으로 놓은 결과 (테스트 확인용)
var last_drop: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_drop = DropArea.new()
	_map_drop.setup(self, "map")
	_map_drop.position = MAP_RECT.position
	_map_drop.size = MAP_RECT.size
	_map_drop.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_map_drop)
	var panel := PanelContainer.new()
	panel.name = "BagPanel"
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	panel.add_theme_stylebox_override("panel", _style(Color(0.16, 0.12, 0.10, 0.94)))
	add_child(panel)
	# 보자기 빈 곳: 다른 곳 (선반 · 포탈) 에서 끌어 온 아이템을 놓는 자리. 빈 곳 클릭은 고르기 해제
	_bag_drop = DropArea.new()
	_bag_drop.setup(self, "bag")
	_bag_drop.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(_bag_drop)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_title = Label.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", 20)
	box.add_child(_title)
	_grid = GridContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	_mode_label = Label.new()
	_mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_map_drop.visible = m == InventoryMode.Mode.BAG  # 맵에 버리기는 보자기 모드에서만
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
	var ids: Array = items.map(func(it: ItemInstance) -> int: return it.instance_id)
	if _selected_from == "bag":
		_selected = _selected.filter(func(id: int) -> bool: return id in ids)
	for i in maxi(capacity, items.size()):
		var slot := ItemSlot.new()
		_grid.add_child(slot)
		slot.setup(self, "bag", items[i] if i < items.size() else null, i)


## ---- 고르기 (Ctrl + 클릭, INV-24) ----

func is_selected(id: int) -> bool:
	return id in _selected


func selected_ids() -> Array:
	return _selected.duplicate()


## 다른 곳 (보자기 · 선반) 의 아이템을 고르면 먼저 고른 것은 해제한다
func toggle_select(id: int) -> void:
	var from := _source_of(id)
	if from != _selected_from:
		_selected.clear()
		_selected_from = from
	if id in _selected:
		_selected.erase(id)
	else:
		_selected.append(id)
	_update_slot_looks()


func clear_selection() -> void:
	_selected.clear()
	_selected_from = ""
	_update_slot_looks()


func _source_of(id: int) -> String:
	for slot in _all_slots():
		if slot.item_id == id:
			return slot.target.get_slice(":", 0)
	return ""


func _all_slots() -> Array:
	return find_children("*", "ItemSlot", true, false)


func _update_slot_looks(blocked_targets: Array = []) -> void:
	for slot: ItemSlot in _all_slots():
		slot.update_look(slot.target in blocked_targets)


## ---- 끌어 놓기 (INV-20 ~ 25) ----

func can_drop(target: String, data: Variant) -> bool:
	if not (data is Dictionary) or data.get("kind", "") != "items" or (data["ids"] as Array).is_empty():
		return false
	if str(data["from"]).get_slice(":", 0) == target.get_slice(":", 0) and target == "bag":
		return false  # 보자기 안 순서 바꾸기는 없다 (INV-04)
	return accept_check.is_valid() and accept_check.call(target, data)


## 놓기: 방의 규칙으로 들어갈 수 있는 만큼만 옮기고, 못 옮긴 것이 있으면 이유를 띄운다 (INV-25)
func drop(target: String, data: Variant) -> void:
	if not can_drop(target, data):
		return
	last_drop = drop_handler.call(target, data) if drop_handler.is_valid() else {"moved": 0, "reason": ""}
	var reason: String = last_drop.get("reason", "")
	if reason != "" and message_handler.is_valid():
		message_handler.call(reason)
	clear_selection()


func make_drag_preview(ids: Array) -> Control:
	var box := Control.new()
	var tex: Texture2D = null
	if ids.size() > 0 and ItemManager.items.has(ids[0]):
		tex = ItemManager.items[ids[0]].data.icon()
	var icon := TextureRect.new()
	icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(48, 48)
	icon.position = Vector2(-24, -24)
	icon.modulate = Color(1, 1, 1, 0.85)
	box.add_child(icon)
	if ids.size() > 1:
		var n := Label.new()
		n.text = "x%d" % ids.size()
		n.position = Vector2(14, 10)
		n.add_theme_font_size_override("font_size", 18)
		box.add_child(n)
	return box


## 끄는 동안 놓을 수 없는 칸은 빨갛게 (INV-25). 출발한 곳의 칸은 칠하지 않는다
func begin_drag_highlight(data: Variant) -> void:
	if not (data is Dictionary):
		return
	var from := str(data.get("from", "")).get_slice(":", 0)
	var blocked: Array = []
	for slot: ItemSlot in _all_slots():
		if slot.target.get_slice(":", 0) != from and not can_drop(slot.target, data) and not (slot.target in blocked):
			blocked.append(slot.target)
	_update_slot_looks(blocked)


func end_drag_highlight() -> void:
	_update_slot_looks()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and visible:
		begin_drag_highlight(get_viewport().gui_get_drag_data())
	elif what == NOTIFICATION_DRAG_END:
		end_drag_highlight()


func bag_slot(index: int) -> ItemSlot:
	return _grid.get_child(index) if index < _grid.get_child_count() else null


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
